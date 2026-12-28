# -*- coding: utf-8 -*-
"""Independent-ish self-check for the [认知] E-PDDL blocks (t3)."""
import io
import re
import sys
from pathlib import Path

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8")
ROOT = Path(r"D:\Codes\XuanCe\测试项目_孤注一掷\WDSMP_Napolean_Last_Gamble_V1.0.0")
SRC = ROOT / "domain" / "chapter"
sys.path.insert(0, str(ROOT))
import tools.rule_source as rs  # noqa: E402

BUILTIN = {"looking", "diff"}
FORM_FORBIDDEN = [
    ":requirements", ":types", ":constants", ":functions", ":predicates", ":derived",
    ":constraints", ":event", ":process", ":durative-action", ":tasks", ":method",
    ":agents", ":agent", "probabilistic", ":preferences",
]
problems = []
summary = []
for p in rs.chapter_files(SRC):
    text = p.read_text(encoding="utf-8")
    blocks = rs.split_blocks(text)
    cog = [b for b in blocks if "[认知]" in rs.dialects_in(b["dialect"])]
    if len(cog) != 1:
        problems.append(f"{p.name}: expected 1 [认知] block, got {len(cog)}")
        continue
    b = cog[0]
    tags = rs.dialects_in(b["dialect"])
    if tags != ["[认知]"]:
        problems.append(f"{p.name}: dialect line must be only [认知], got {tags}")
    code = b["code"]
    # strip comments (PDDL ; comments) for structure checks
    bare = re.sub(r";[^\n]*", "", code)
    # 1) forbidden constructs
    for tok in FORM_FORBIDDEN:
        if re.search(re.escape(tok) + r"(?![A-Za-z0-9_\-])", bare):
            problems.append(f"{p.name}: forbidden token {tok} in bare code")
    if re.search(r"(?<![A-Za-z0-9_\-])(>=|<=|>|<|\+=|-=)(?![A-Za-z0-9_\-])", bare):
        problems.append(f"{p.name}: numeric comparison in pure [认知] block")
    if re.search(r"\b(assign|increase|decrease|scale-up|scale-down)\b", bare):
        problems.append(f"{p.name}: numeric effect in pure [认知] block")
    # 2) top-level forms and action checks
    forms = [m.start() for m in re.finditer(r"\(:action\b", bare)]
    n_close = bare.count("(:action")
    if n_close == 0:
        problems.append(f"{p.name}: no :action")
    # split actions by (:action
    chunks = re.split(r"(?=\(:action\b)", bare)
    actions = [c for c in chunks if c.lstrip().startswith("(:action")]
    for a in actions:
        name = re.match(r"\(:action\s+([^\s()]+)", a).group(1)
        m = re.search(r":act_type\s+([^\s()]+)", a)
        if not m or m.group(1) not in ("ontic", "sensing", "announcement"):
            problems.append(f"{p.name}/{name}: missing/invalid :act_type")
        if ":observers" not in a:
            problems.append(f"{p.name}/{name}: missing :observers")
        if ":precondition" not in a or ":effect" not in a or ":parameters" not in a:
            problems.append(f"{p.name}/{name}: missing precondition/effect/parameters")
        if not re.search(r"\[\?[a-z][A-Za-z0-9_\-]*\]", a):
            problems.append(f"{p.name}/{name}: no epistemic modal [?i]")
        # sensing/announcement effect must be a single fluent (no top-level 'and' in :effect)
        if m and m.group(1) in ("sensing", "announcement"):
            em = re.search(r":effect\s+(\([^()]*\)|\(and\b.*)", a, re.S)
            eff = re.search(r":effect\s+\(([^()]*)\)", a, re.S)
            if not eff or " and " in " " + eff.group(1) + " ":
                problems.append(f"{p.name}/{name}: {m.group(1)} effect is not a single fluent: {eff.group(0) if eff else '?'}")
        if m and m.group(1) == "ontic" and ":observers" in a and "(and" not in a.split(":effect")[1][:20]:
            pass
    # 3) predicate usage vs declared predicates of the chapter
    declared = set()
    derived = set()
    for bb in blocks:
        c = bb["code"]
        for pm in re.finditer(r"\(:predicates\b(.*?)\)\s*(?=\n\s*\(:\w|\Z)", c, re.S):
            pass
    # robust: parse all predicate declarations (works for our simple one-per-line / parenthesised lists)
    for bb in blocks:
        c = bb["code"]
        for m in re.finditer(r"\(:predicates\b", c):
            i = m.end(); depth = 1; j = i
            while j < len(c) and depth > 0:
                if c[j] == "(":
                    depth += 1
                elif c[j] == ")":
                    depth -= 1
                j += 1
            body = c[i:j - 1]
            # top-level predicate names = tokens right after a '(' at depth 1
            d = 0; k = 0
            while k < len(body):
                ch = body[k]
                if ch == "(":
                    d += 1
                    if d == 1:
                        nm = re.match(r"([A-Za-z][A-Za-z0-9_\-]*)", body[k + 1:])
                        if nm:
                            declared.add(nm.group(1))
                elif ch == ")":
                    d -= 1
                k += 1
        for m in re.finditer(r":derived\s+\(([A-Za-z][A-Za-z0-9_\-]*)", c):
            derived.add(m.group(1))
    declared |= derived
    used = set()
    # predicate calls: '(' followed by name not starting with ':' and not a variable
    for m in re.finditer(r"\(\s*([a-z][A-Za-z0-9_\-]*)", bare):
        nm = m.group(1)
        if nm in ("and", "or", "not", "when", "forall", "exists", "imply", "true", "false"):
            continue
        used.add(nm)
    # also fluents/literals occur as '(' name ...)
    unknown = sorted(u for u in used if u not in declared and u not in BUILTIN)
    # 'diff' and 'looking' are E-PDDL builtin/prelude; 'agent' is a type
    summary.append((p.name, len(actions), len([x for x in rs.chapter_markers(text) if x["dialect"] == "[认知]"]), unknown))
    if unknown:
        problems.append(f"{p.name}: predicates not declared in chapter: {unknown}")
    # 4) entity-name collision with existing top-level entities in other blocks
    existing = set()
    for bb in blocks:
        if bb is b:
            continue
        for m in re.finditer(r":(?:action|derived)\s+([^\s()]+)", bb["code"]):
            existing.add(m.group(1))
    mine = set(re.findall(r"\(:action\s+([^\s()]+)", bare))
    coll = sorted(mine & existing)
    if coll:
        problems.append(f"{p.name}: action name collision with existing blocks: {coll}")

for name, n_act, n_mk, unknown in summary:
    print(f"{name:32s} actions={n_act} markers={n_mk} undeclared={unknown}")
print("TOTAL blocks", len(summary))
if problems:
    print("PROBLEMS:")
    for x in problems:
        print(" -", x)
    raise SystemExit(1)
print("EPDDL self-check OK")
