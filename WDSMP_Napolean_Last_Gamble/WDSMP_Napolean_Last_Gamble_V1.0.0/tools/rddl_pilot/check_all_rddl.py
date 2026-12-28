#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Check every chapter's [随机] RDDL block (t4 + t5).

Source-level checks (always, no external tool):
  * tools/rule_source.py validate passes for all 23 chapters + _shared;
  * triage: every chapter has [随机] RDDL in required_present and
    required_missing == [] (all dialects, G2 closure at the time of the run);
  * every chapter has exactly one [随机] RDDL block; parens/braces balanced;
  * every [不可落域] marker inside an RDDL block cites an existing NOTICE §2.x.

Toolchain checks (with --rddlsim-home / RDDLSIM_HOME):
  * rddl.validate.DynamicValidator per chapter (parse + instantiate + CPFs + reward);
  * RddlSmokeSim per chapter and per smoke seed: random *legal* actions run through
    the reference simulator (ActionGenerator checks state-action-constraints, the
    CPFs/intermediates/reward are sampled).  10-combat is validated in t4 by
    CombatPilotCheck; its large pilot instance is excluded from the random smoke
    by default (--smoke-include-pilot to include it).

The generated dialect-triage.* files are deliberately NOT written by this script.
"""
from __future__ import annotations

import argparse
import importlib.util
import os
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
DEFAULT_DIR = ROOT / "domain" / "chapter"
PILOT = "10-combat"


def load_rule_source():
    spec = importlib.util.spec_from_file_location("rule_source", ROOT / "tools" / "rule_source.py")
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def fail(msg):
    print("FAIL: " + msg)
    raise SystemExit(1)


def ok(msg):
    print("PASS: " + msg)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--dir", type=Path, default=DEFAULT_DIR)
    ap.add_argument("--out-dir", type=Path, default=None)
    ap.add_argument("--rddlsim-home", type=Path, default=os.environ.get("RDDLSIM_HOME") and Path(os.environ["RDDLSIM_HOME"]))
    ap.add_argument("--smoke-seeds", default="12345,777")
    ap.add_argument("--smoke-no-pilot", action="store_true", default=True)
    ap.add_argument("--smoke-include-pilot", dest="smoke_no_pilot", action="store_false")
    ap.add_argument("--no-smoke", action="store_true")
    ap.add_argument("--chapters", default="")
    args = ap.parse_args()

    rs = load_rule_source()
    d = args.dir
    out_dir = args.out_dir or (d / "_rddl_extract")
    out_dir.mkdir(parents=True, exist_ok=True)

    # ---- source-level: validate all files ----
    bad = []
    for p in sorted(d.glob("*.rules.md")):
        r = rs.validate(p)
        if (not r["header_ok"]) or r["invalid_blocks"]:
            bad.append((p.name, r["header_ok"], r["invalid_blocks"]))
    if bad:
        fail("rule_source.validate failures: %s" % bad)
    ok("rule_source.validate: all %d rules files pass (no invalid blocks)" % len(list(d.glob("*.rules.md"))))

    # ---- source-level: triage closure + RDDL presence ----
    rows = rs.triage(d)
    missing = [(r["chapter"], r["required_missing"]) for r in rows if r["required_missing"]]
    if missing:
        fail("triage still missing cells: %s" % missing)
    no_rddl = [r["chapter"] for r in rows if "[随机] RDDL" not in r["required_present"]]
    if no_rddl:
        fail("chapters without [随机] RDDL: %s" % no_rddl)
    ok("triage: %d chapters, all required_missing == [], [随机] RDDL present in every chapter" % len(rows))

    # ---- source-level: exactly one RDDL block per chapter, balanced, markers valid ----
    notices = rs._notice_sections(next(d.glob("2-rules-chain.rules.md"))) if (d / "2-rules-chain.rules.md").exists() else set()
    extracted = {}
    for p in sorted(d.glob("*.rules.md")):
        if p.name.startswith("_"):
            continue
        blocks = rs.split_blocks(p.read_text(encoding="utf-8"))
        rddl_blocks = [b for b in blocks if rs.dialects_in(b["dialect"]) == ["[随机] RDDL"]]
        if len(rddl_blocks) != 1:
            fail("%s: expected exactly 1 [随机] RDDL block, found %d" % (p.name, len(rddl_blocks)))
        code = rddl_blocks[0]["code"]
        stripped = rs.strip_code(code, True)
        if stripped.count("(") != stripped.count(")") or stripped.count("{") != stripped.count("}"):
            fail("%s: unbalanced parentheses/braces in RDDL block" % p.name)
        for body in rs.marker_lines(code):
            pm = rs.parse_marker(body)
            if not pm or not rs.NOTICE_CEILING_RE.match(pm["notice"] or "") or (notices and pm["notice"] not in notices):
                fail("%s: bad RDDL marker: %s" % (p.name, body))
        chapter = p.name[: -len(".rules.md")]
        extracted[chapter] = code.rstrip("\n") + "\n"
        (out_dir / (chapter + ".rddl")).write_text(extracted[chapter], encoding="utf-8", newline="\n")
    ok("extracted %d [随机] RDDL blocks to %s (balanced, marker syntax valid)" % (len(extracted), out_dir))

    chapters = sorted(extracted, key=lambda c: int(c.split("-")[0]))
    if args.chapters:
        wanted = set(args.chapters.split(","))
        chapters = [c for c in chapters if c in wanted]

    # ---- toolchain checks ----
    if not args.rddlsim_home:
        print("SKIP: Java toolchain checks (set RDDLSIM_HOME or pass --rddlsim-home)")
    else:
        home = args.rddlsim_home
        jh = os.environ.get("JAVA_HOME")
        exe = ".exe" if os.name == "nt" else ""
        javac = (Path(jh) / "bin" / ("javac" + exe)) if jh else Path("javac")
        java = (Path(jh) / "bin" / ("java" + exe)) if jh else Path("java")
        jars = sorted((home / "lib").glob("*.jar"))
        if not (home / "bin").is_dir() or not jars:
            fail("rddlsim home must contain bin/ and lib/*.jar: %s" % home)
        rddl_cp = os.pathsep.join([str(home / "bin")] + [str(j) for j in jars])
        classes = out_dir / "classes"
        classes.mkdir(parents=True, exist_ok=True)

        # compile smoke harness
        cmd = [str(javac), "-encoding", "UTF-8", "-nowarn", "-classpath", rddl_cp, "-d", str(classes), str(HERE / "RddlSmokeSim.java")]
        r = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
        if r.returncode != 0:
            print(r.stdout[-2000:]); print(r.stderr[-2000:])
            fail("javac RddlSmokeSim failed")
        run_cp = os.pathsep.join([str(classes), rddl_cp])
        ok("compiled RddlSmokeSim.java")

        # DynamicValidator per chapter
        dv_failed = []
        for c in chapters:
            f = out_dir / (c + ".rddl")
            r = subprocess.run([str(java), "-classpath", run_cp, "rddl.validate.DynamicValidator", str(f)],
                               capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=180)
            if r.returncode != 0 or "ROUND END" not in r.stdout:
                dv_failed.append(c)
                print("---- DynamicValidator failure:", c)
                print(r.stdout[-1200:]); print(r.stderr[-1500:])
        if dv_failed:
            fail("DynamicValidator failed for: %s" % dv_failed)
        ok("rddl.validate.DynamicValidator: %d chapters parsed/instantiated/evaluated (NOOP 2 steps, reward)" % len(chapters))

        # Random-legal-action smoke per chapter / seed
        if args.no_smoke:
            print("SKIP: random smoke (--no-smoke)")
        else:
            seeds = [int(s) for s in args.smoke_seeds.split(",") if s.strip()]
            smoke = [c for c in chapters if not (args.smoke_no_pilot and c == PILOT)]
            failed = []
            for c in smoke:
                f = out_dir / (c + ".rddl")
                for seed in seeds:
                    try:
                        r = subprocess.run([str(java), "-classpath", run_cp, "RddlSmokeSim", str(f), "-", str(seed)],
                                           capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=120)
                    except subprocess.TimeoutExpired:
                        failed.append((c, seed, "timeout"))
                        continue
                    if r.returncode != 0 or "SMOKE OK" not in r.stdout:
                        failed.append((c, seed, "exit %s" % r.returncode))
                        print("---- smoke failure %s seed %s" % (c, seed))
                        print(r.stdout[-1000:]); print(r.stderr[-1500:])
            if failed:
                fail("random smoke failed: %s" % failed)
            ok("random-legal-action smoke: %d chapters x %d seeds = %d runs passed (pilot %s)"
               % (len(smoke), len(seeds), len(smoke) * len(seeds), "skipped" if PILOT in chapters and args.smoke_no_pilot else "included"))

    print("SUMMARY: all checks passed" + (" (source + rddlsim)" if args.rddlsim_home else " (source only)"))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
