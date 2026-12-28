#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Check the 10-combat RDDL 2.0 pilot.

Source-level checks (always):
  * the block grammar / bracket balance / marker discipline via tools/rule_source.py
  * exactly one [随机] RDDL block in domain/chapter/10-combat.rules.md
  * the 10-combat triage row now has [随机] RDDL in required_present
  * every [不可落域] marker in the RDDL block cites an existing NOTICE section 2.x
  * the extracted RDDL text is written out for the planner toolchain

Toolchain checks (when --rddlsim-home is given, or RDDLSIM_HOME is set):
  * rddl.validate.DynamicValidator (official Java RDDLSim): parse + instantiate
    + initialise intermediates + evaluate CPFs/reward for two NOOP steps
  * tools/rddl_pilot/CombatPilotCheck.java: action-level semantics
    (legality of every rule action, CPF transitions, 16.26 obligation,
     D6 Discrete sampling, reward)

The Java RDDLSim sources are not vendored.  See tools/rddl_pilot/README.md for
how to fetch and compile them.
"""
from __future__ import annotations

import argparse
import importlib.util
import os
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
DEFAULT_RULES = ROOT / "domain" / "chapter" / "10-combat.rules.md"
DEFAULT_SAMPLES = 1200


def load_rule_source():
    spec = importlib.util.spec_from_file_location("rule_source", ROOT / "tools" / "rule_source.py")
    mod = importlib.util.module_from_spec(spec)
    assert spec.loader is not None
    spec.loader.exec_module(mod)
    return mod


def fail(msg: str) -> None:
    print("FAIL: " + msg)
    raise SystemExit(1)


def ok(msg: str) -> None:
    print("PASS: " + msg)


def source_checks(rs, rules: Path, out_dir: Path) -> Path:
    report = rs.validate(rules)
    if not report["header_ok"]:
        fail("header_ok is false for " + rules.name)
    if report["invalid_blocks"]:
        fail("invalid blocks %s in %s" % (report["invalid_blocks"], rules.name))
    ok("%s: rule_source.validate passes (%d blocks, no invalid blocks)" % (rules.name, report["blocks"]))

    text = rules.read_text(encoding="utf-8")
    blocks = rs.split_blocks(text)
    rddl_blocks = [b for b in blocks if rs.dialects_in(b["dialect"]) == ["[随机] RDDL"]]
    if len(rddl_blocks) != 1:
        fail("expected exactly 1 [随机] RDDL block in %s, found %d" % (rules.name, len(rddl_blocks)))
    block = rddl_blocks[0]
    code = block["code"]
    stripped = rs.strip_code(code, True)
    if stripped.count("(") != stripped.count(")") or stripped.count("{") != stripped.count("}"):
        fail("extracted RDDL block has unbalanced parentheses/braces")
    ok("extracted RDDL block: %d chars, parentheses and braces balanced" % len(code))

    markers = []
    for body in rs.marker_lines(code):
        pm = rs.parse_marker(body)
        if not pm:
            fail("malformed [不可落域] marker in RDDL block: " + body)
        markers.append(pm)
    sections = rs._notice_sections(rules)
    for pm in markers:
        if not rs.NOTICE_CEILING_RE.match(pm["notice"]) or pm["notice"] not in sections:
            fail("RDDL marker cites a non-existing or non-2.x NOTICE section: %s" % pm)
    ok("RDDL [不可落域] markers valid and backed by NOTICE §2: %s" % (", ".join(m["notice"] for m in markers) or "(none)"))

    rows = rs.triage(rules.parent)
    row = next((r for r in rows if r["chapter"] == "10-combat"), None)
    if row is None:
        fail("10-combat row not found in triage output")
    if "[随机] RDDL" not in row["required_present"]:
        fail("10-combat triage row does not list [随机] RDDL as present")
    if "[随机] RDDL" in row["required_missing"]:
        fail("10-combat still missing [随机] RDDL")
    ok("10-combat triage row: required_missing == [] (%d unlandable markers across all dialects)"
       % len(row["unlandable"]))

    out_dir.mkdir(parents=True, exist_ok=True)
    rddl_path = out_dir / "10-combat.rddl"
    rddl_path.write_text(code.rstrip("\n") + "\n", encoding="utf-8", newline="\n")
    ok("wrote extracted RDDL to %s" % rddl_path)
    return rddl_path


def java_checks(rddlsim_home: Path, rddl_path: Path, out_dir: Path, samples: int) -> None:
    java_home = os.environ.get("JAVA_HOME")
    javac = Path(java_home) / "bin" / ("javac.exe" if os.name == "nt" else "javac") if java_home else Path("javac")
    java = Path(java_home) / "bin" / ("java.exe" if os.name == "nt" else "java") if java_home else Path("java")
    rddlsim_bin = rddlsim_home / "bin"
    jars = sorted((rddlsim_home / "lib").glob("*.jar"))
    if not rddlsim_bin.is_dir() or not jars:
        fail("rddlsim home must contain bin/ (compiled classes) and lib/*.jar: %s" % rddlsim_home)

    cp_parts = [str(rddlsim_bin)] + [str(j) for j in jars]
    rddlsim_cp = os.pathsep.join(cp_parts)
    classes = out_dir / "classes"
    classes.mkdir(parents=True, exist_ok=True)
    harness = HERE / "CombatPilotCheck.java"

    cmd = [str(javac), "-encoding", "UTF-8", "-nowarn", "-classpath", rddlsim_cp, "-d", str(classes), str(harness)]
    print("+ " + " ".join(cmd))
    r = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
    if r.returncode != 0:
        print(r.stdout)
        print(r.stderr)
        fail("javac failed for CombatPilotCheck.java")
    ok("compiled CombatPilotCheck.java")

    run_cp = os.pathsep.join([str(classes), rddlsim_cp])
    cmd = [str(java), "-classpath", run_cp, "rddl.validate.DynamicValidator", str(rddl_path)]
    print("+ " + " ".join(cmd))
    r = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
    if r.returncode != 0 or "ROUND END" not in r.stdout:
        print(r.stdout[-4000:])
        print(r.stderr[-4000:])
        fail("rddl.validate.DynamicValidator failed")
    ok("rddlsim DynamicValidator: parsed, instantiated, 2 NOOP steps evaluated (exit 0)")

    cmd = [str(java), "-classpath", run_cp, "CombatPilotCheck", str(rddl_path), str(samples)]
    print("+ " + " ".join(cmd))
    r = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
    tail = [ln for ln in r.stdout.splitlines() if ln.startswith(("PASS", "FAIL", "die-roll counts", "SUMMARY"))]
    print("\n".join(tail[-8:]))
    if r.returncode != 0:
        print(r.stdout)
        print(r.stderr)
        fail("CombatPilotCheck reported failures")
    ok("CombatPilotCheck: action-level semantics passed (%d die samples)" % samples)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--rules", type=Path, default=DEFAULT_RULES)
    ap.add_argument("--out-dir", type=Path, default=None)
    ap.add_argument("--rddlsim-home", type=Path, default=os.environ.get("RDDLSIM_HOME") and Path(os.environ["RDDLSIM_HOME"]))
    ap.add_argument("--samples", type=int, default=DEFAULT_SAMPLES)
    args = ap.parse_args()

    out_dir = args.out_dir or Path(tempfile.mkdtemp(prefix="rddl-pilot-"))
    rs = load_rule_source()
    rddl_path = source_checks(rs, args.rules, out_dir)
    if args.rddlsim_home:
        java_checks(args.rddlsim_home, rddl_path, out_dir, args.samples)
    else:
        print("SKIP: Java semantic checks (set RDDLSIM_HOME or pass --rddlsim-home; see tools/rddl_pilot/README.md)")
    print("SUMMARY: source checks passed" + ("; rddlsim semantic checks passed" if args.rddlsim_home else ""))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
