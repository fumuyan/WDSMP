#!/usr/bin/env python3
"""Scan/convert the multi-dialect rule-source files.

The chapter source format is intentionally not a single PDDL domain.  A chapter
is a sequence of rule blocks, each carrying a dialect tag and one code fragment.
Track outputs are generated from these blocks later.

Frozen closure contract: DIALECT-CLOSURE-CONTRACT.md (dialect-closure-contract/1.1).
All 23 chapters x 10 dialects are required; there is no optional cell.
"""
from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path
from typing import Iterable

HEADER_LINES = [
    "每段规则：",
    "  【规则】<规则原文 / 章节号>",
    "  【方言】<所用方言>",
    "  【代码】<PDDL 代码>",
    "方言标签：",
    "  [经典] PDDL1.2/ADL        [数值] PDDL2.1/3.1        [派生] PDDL2.2",
    "  [约束] PDDL3              [HDDL] 层次任务            [随机] PPDDL/RDDL",
    "  [多智] MA-PDDL            [认知] EPDDL              [连续] PDDL+",
]
HEADER_MARKERS = [
    "[经典]", "[数值]", "[派生]", "[约束]", "[HDDL]",
    "[随机]", "[多智]", "[认知]", "[连续]",
]

TOP_RE = re.compile(
    r"^  \(:(?P<kind>action|derived|event|constraints|requirements|types|constants|predicates|functions)\b",
    re.M,
)


def form_end(text: str, start: int) -> int:
    """Return the index just after the form starting at start. Comments are ignored."""
    depth = 0
    i = start
    in_comment = False
    while i < len(text):
        ch = text[i]
        if in_comment:
            if ch == "\n":
                in_comment = False
            i += 1
            continue
        if ch == ";":
            in_comment = True
            i += 1
            continue
        if ch == "(":
            depth += 1
        elif ch == ")":
            depth -= 1
            if depth == 0:
                return i + 1
        i += 1
    raise ValueError("unterminated form")


def preceding_comment(text: str, start: int) -> str:
    """Best-effort one-line rule caption from the comment block before a form."""
    lines = text[:start].splitlines()
    found: list[str] = []
    for line in reversed(lines):
        s = line.strip()
        if not s:
            if found:
                break
            continue
        if not s.startswith(";"):
            break
        cleaned = s.lstrip(";").strip()
        if not cleaned or set(cleaned) <= {"="}:
            continue
        found.append(cleaned)
        if len(found) >= 2:
            break
    return " / ".join(reversed(found))


def top_forms(text: str) -> list[tuple[str, str, str, str]]:
    """Return (kind, name, source, preceding_comment) for top-level forms."""
    forms = []
    for m in TOP_RE.finditer(text):
        kind = m.group("kind")
        start = m.start() + 2  # skip the two-space indentation
        end = form_end(text, start)
        form = text[start:end]
        name = kind
        if kind in ("action", "event", "derived"):
            nm = re.match(r"\((?:action|event|derived)\s+([^\s]+)", form)
            if nm:
                name = nm.group(1)
        forms.append((kind, name, form, preceding_comment(text, start)))
    return forms


def has_numeric(form: str) -> bool:
    if re.search(r"\b(assign|increase|decrease)\b", form):
        return True
    if re.search(r"(?<![a-zA-Z])(>=|<=|>|<)(?![a-zA-Z])", form):
        return True
    # Numeric fluent names used across this project.
    return bool(re.search(
        r"\b(mp|cp|av|printed-av|strength|printed-mp|terrain-cost|casualty-marker|"
        r"morale-level|full-strength-count|path-length|entry-distance|"
        r"march-speed|side-inf-mp|side-cav-mp|turn|score|vp|hex-cost|entry-prior-cost|"
        r"entry-surcharge|return-turn|general-retreat-turn)\b",
        form,
    ))


def tags_for(form: str, kind: str) -> str:
    tags: list[str] = []
    if "probabilistic" in form:
        tags.append("[随机] PPDDL")
    if kind == "event":
        tags.append("[连续] PDDL+")
    if kind == "constraints":
        tags.append("[约束] PDDL3")
    if kind == "derived":
        tags.append("[派生] PDDL2.2")
    if has_numeric(form):
        tags.append("[数值] PDDL2.1")
    if not tags:
        tags.append("[经典] PDDL1.2/ADL")
    # Keep order stable and remove duplicates.
    out = []
    for tag in tags:
        if tag not in out:
            out.append(tag)
    return "；".join(out)


def block(rule: str, tags: str, code: str) -> str:
    code = code.rstrip()
    return f";; 【规则】{rule}\n;; 【方言】{tags}\n;; 【代码】\n{code}\n"


def header() -> str:
    return "<!--\n" + "\n".join(HEADER_LINES) + "\n-->\n"


def chapter_files(directory: Path) -> list[Path]:
    """Chapter sources; leading-underscore files are shared base declarations."""
    return [p for p in sorted(directory.glob("*.rules.md")) if not p.name.startswith("_")]


def convert(pddl: Path, chapter: str, out: Path | None = None) -> str:
    text = pddl.read_text(encoding="utf-8")
    forms = top_forms(text)
    if not forms:
        raise ValueError(f"no top-level forms in {pddl}")
    base_forms = []
    other_forms = []
    for kind, name, form, comment in forms:
        if kind == "requirements":
            # The domain requirements line is synthesized per track.
            continue
        if kind in ("types", "constants", "predicates", "functions"):
            base_forms.append((kind, name, form))
        else:
            other_forms.append((kind, name, form, comment))
    # Requirements/types/constants/predicates are ADL; functions are numeric.
    adl = [f for k, _, f in base_forms if k in ("requirements", "types", "constants", "predicates")]
    functions = [f for k, _, f in base_forms if k == "functions"]
    chunks = [header(), f"# {chapter} 多方言规则源\n\n"]
    if adl:
        chunks.append(block(f"{chapter} 领域声明", "[经典] PDDL1.2/ADL", "\n".join(adl)))
        chunks.append("\n")
    if functions:
        chunks.append(block(f"{chapter} 数值声明", "[数值] PDDL2.1", "\n".join(functions)))
        chunks.append("\n")
    for kind, name, form, comment in other_forms:
        if comment:
            rule = f"{chapter} {name} — {comment}"
        else:
            rule = f"{chapter} {name}" if name != kind else f"{chapter} {kind}"
        chunks.append(block(rule, tags_for(form, kind), form))
        chunks.append("\n")
    result = "".join(chunks).rstrip() + "\n"
    if out:
        out.write_text(result, encoding="utf-8")
    return result


def split_blocks(text: str) -> list[dict[str, str]]:
    lines = text.splitlines()
    blocks: list[list[str]] = []
    current: list[str] = []
    for line in lines:
        if line.startswith(";; 【规则】"):
            if current:
                blocks.append(current)
            current = [line]
        elif current:
            current.append(line)
    if current:
        blocks.append(current)
    parsed = []
    for b in blocks:
        if not b[0].startswith(";; 【规则】"):
            continue
        rule = b[0][len(";; 【规则】"):].strip()
        dialect = ""
        code_at = None
        for i, line in enumerate(b[1:], 1):
            if line.startswith(";; 【方言】"):
                dialect = line[len(";; 【方言】"):].strip()
            elif line.startswith(";; 【代码】"):
                code_at = i
                break
        code = "\n".join(b[code_at + 1:]).strip() if code_at is not None else ""
        parsed.append({"rule": rule, "dialect": dialect, "code": code})
    return parsed


TARGET_DIALECTS = [
    "[经典]",
    "[数值]",
    "[派生]",
    "[约束]",
    "[HDDL]",
    "[随机] PPDDL",
    "[随机] RDDL",
    "[多智]",
    "[认知]",
    "[连续]",
]

KNOWN_BRACKET_TAGS = {"[经典]", "[数值]", "[派生]", "[约束]", "[HDDL]", "[随机]", "[多智]", "[认知]", "[连续]"}
NOTICE_CEILING_RE = re.compile(r"^2(?:\.\d+)+$")
_DIALECT_ORDER = list(TARGET_DIALECTS)


def dialects_in(dialect_line: str) -> list[str]:
    """Parse one block's dialect line into canonical dialect ids."""
    found = set()
    if "[随机]" in dialect_line:
        if "PPDDL" in dialect_line:
            found.add("[随机] PPDDL")
        if "RDDL" in dialect_line:
            found.add("[随机] RDDL")
    for tag in ("[经典]", "[数值]", "[派生]", "[约束]", "[HDDL]", "[多智]", "[认知]", "[连续]"):
        if tag in dialect_line:
            found.add(tag)
    return [d for d in _DIALECT_ORDER if d in found]


def strip_code(code: str, rddl: bool) -> str:
    if rddl:
        s = re.sub(r"/\*.*?\*/", "", code, flags=re.S)
        s = re.sub(r"//[^\n]*", "", s)
        return re.sub(r'"[^"\n]*"', '""', s)
    return re.sub(r";[^\n]*", "", code)


def marker_lines(code: str) -> list[str]:
    """Return the body text after 【不可落域】 for every marker line in code."""
    return [m.group(1).strip() for m in re.finditer(r"^\s*(?:;+|//+)\s*【不可落域】(.*)$", code, re.M)]


def parse_marker(body: str) -> dict | None:
    """Parse `<rule-ref> :: <reason> :: NOTICE <section>`."""
    parts = body.split("::")
    if len(parts) != 3:
        return None
    rule, reason, tail = (p.strip() for p in parts)
    m = re.match(r"^NOTICE\s*§?\s*(.+)$", tail)
    notice = m.group(1).strip() if m else ""
    return {"rule": rule, "reason": reason, "notice": notice}


def _notice_sections(path: Path) -> set[str]:
    """Heading numbers in the project NOTICE.md (e.g. '2.1', '1.13')."""
    if len(path.parents) <= 2:
        return set()
    notice = path.parents[2] / "NOTICE.md"
    if not notice.exists():
        return set()
    text = notice.read_text(encoding="utf-8")
    return {m.group(1).strip() for m in re.finditer(r"^#{2,4}\s+(\d+(?:\.\d+)*)\b", text, re.M)}


def chapter_markers(text: str) -> list[dict]:
    """Extract all [不可落域] markers from a chapter, one entry per dialect tag."""
    out = []
    for b in split_blocks(text):
        tags = dialects_in(b["dialect"])
        for body in marker_lines(b["code"]):
            pm = parse_marker(body)
            if pm is None:
                pm = {"rule": body, "reason": "", "notice": ""}
            for d in tags:
                out.append({"dialect": d, **pm})
    return out


def validate(path: Path) -> dict:
    text = path.read_text(encoding="utf-8")
    header_ok = "每段规则：" in text and all(m in text for m in HEADER_MARKERS)
    blocks = split_blocks(text)
    invalid = []
    notice_sections = _notice_sections(path)
    for i, b in enumerate(blocks, 1):
        if not b["rule"] or not b["dialect"]:
            invalid.append(i)
        tags = dialects_in(b["dialect"])
        if not tags:
            invalid.append(i)
        for tok in re.findall(r"\[[^\]]+\]", b["dialect"]):
            if tok not in KNOWN_BRACKET_TAGS:
                invalid.append(i)
                break
        is_rddl = tags == ["[随机] RDDL"]
        code_no_comments = strip_code(b["code"], is_rddl)
        if code_no_comments.count("(") != code_no_comments.count(")"):
            invalid.append(i)
        if is_rddl and code_no_comments.count("{") != code_no_comments.count("}"):
            invalid.append(i)
        if not code_no_comments.strip() and not marker_lines(b["code"]):
            invalid.append(i)
        bad_marker = False
        for body in marker_lines(b["code"]):
            pm = parse_marker(body)
            if (
                pm is None
                or not pm["rule"]
                or not pm["reason"]
                or not pm["notice"]
                or not NOTICE_CEILING_RE.match(pm["notice"])
            ):
                bad_marker = True
                break
            if notice_sections and pm["notice"] not in notice_sections:
                bad_marker = True
                break
        if bad_marker:
            invalid.append(i)
    unresolved = [b for b in blocks if "【不可落域】" in b["code"]]
    tags: dict[str, int] = {}
    for b in blocks:
        for m in re.finditer(r"\[[^\]]+\]", b["dialect"]):
            tags[m.group(0)] = tags.get(m.group(0), 0) + 1
    return {
        "file": str(path),
        "header_ok": header_ok,
        "blocks": len(blocks),
        "invalid_blocks": invalid,
        "unresolved": len(unresolved),
        "dialect_tags": tags,
    }


def present_dialects(path: Path) -> set[str]:
    present: set[str] = set()
    for b in split_blocks(path.read_text(encoding="utf-8")):
        present.update(dialects_in(b["dialect"]))
    return present


def gap_report(directory: Path) -> list[dict]:
    rows = []
    for p in chapter_files(directory):
        report = validate(p)
        present = present_dialects(p)
        rows.append({
            "file": p.name,
            "blocks": report["blocks"],
            "unresolved": report["unresolved"],
            "present": [d for d in TARGET_DIALECTS if d in present],
            "missing": [d for d in TARGET_DIALECTS if d not in present],
        })
    return rows


def gap_markdown(rows: list[dict]) -> str:
    lines = [
        "# 方言差集清单",
        "",
        "目标 dialect（10 个标签：九个标签中 `[随机]` 拆成 PPDDL/RDDL）：",
        "",
        "`" + "`、`".join(TARGET_DIALECTS) + "`",
        "",
        "| 章节 | 规则块 | 已有 | 缺失 |",
        "|---|---:|---|---|",
    ]
    for r in rows:
        lines.append(
            f"| {r['file']} | {r['blocks']} | "
            + " ".join(r["present"])
            + " | "
            + " ".join(r["missing"])
            + " |"
        )
    lines += [
        "",
        "> 这是“机器可检出的方言差集”，不是逐条适用性判定。",
        " 冻结契约（DIALECT-CLOSURE-CONTRACT.md §2）规定全部 10 个方言 required；缺少的格子一律进 backlog，",
        " 补成有效代码块或带 NOTICE §2.x 依据的 `[不可落域]` 标记。",
    ]
    return "\n".join(lines) + "\n"


# Frozen by DIALECT-CLOSURE-CONTRACT.md §2/§10: 23 chapters x 10 dialects, all required.
OWNERS = {
    "[数值]": "ppddl",
    "[派生]": "ppddl",
    "[约束]": "ppddl",
    "[随机] PPDDL": "ppddl",
    "[连续]": "ppddl",
    "[随机] RDDL": "rddl",
    "[HDDL]": "hddl",
    "[多智]": "ma-pddl",
    "[认知]": "epddl",
}


def required_dialects(chapter: str) -> set[str]:
    return set(TARGET_DIALECTS)


def triage(directory: Path) -> list[dict]:
    rows = []
    for p in chapter_files(directory):
        chapter = p.name[:-len(".rules.md")]
        present = present_dialects(p)
        required = required_dialects(chapter)
        markers = chapter_markers(p.read_text(encoding="utf-8"))
        missing = [d for d in TARGET_DIALECTS if d in required and d not in present]
        rows.append({
            "file": p.name,
            "chapter": chapter,
            "required": [d for d in TARGET_DIALECTS if d in required],
            "optional": [d for d in TARGET_DIALECTS if d not in required],
            "required_present": [d for d in TARGET_DIALECTS if d in required and d in present],
            "required_missing": missing,
            "optional_missing": [d for d in TARGET_DIALECTS if d in required and d not in present],
            "unlandable": markers,
            "owner_missing": {d: OWNERS.get(d, "baseline") for d in missing},
        })
    return rows


def triage_markdown(rows: list[dict]) -> str:
    missing_total = sum(len(r["required_missing"]) for r in rows)
    present_total = sum(len(r["required_present"]) for r in rows)
    markers_total = sum(len(r["unlandable"]) for r in rows)
    lines = [
        "# 方言三态判定（契约 dialect-closure-contract/1.1 冻结版）",
        "",
        "冻结口径（见 `DIALECT-CLOSURE-CONTRACT.md` §2）：23 章 × 10 方言全部 `required`，`optional` 恒为空。",
        "每格闭合 = 有该方言标签的块（代码或 `[不可落域]` 标记）；`unlandable` 为源内标记抽取结果。",
        "",
        f"- 格子总数：{len(rows) * len(TARGET_DIALECTS)}；已有：{present_total}；缺失：{missing_total}；`[不可落域]` 标记：{markers_total}",
        "",
        "| 章节 | 缺失方言（全部 required） | 归属 |",
        "|---|---|---|",
    ]
    for r in rows:
        owners = ", ".join(f"{d}→{r['owner_missing'][d]}" for d in r["required_missing"]) or "—"
        lines.append(
            f"| {r['chapter']} | "
            + (" ".join(r["required_missing"]) or "—")
            + " | "
            + owners
            + " |"
        )
    lines += [
        "",
        "`required_missing` 为空表示全部 required 格已有该方言标签的块；`[不可落域]` 只允许引用 NOTICE §2.x 的 PDDL 天花板；",
        "自然语言规则问题（NOTICE §1）悬置、不阻塞、不得写成 `[不可落域]`。",
    ]
    return "\n".join(lines) + "\n"


OWNER_TITLES = {
    "ppddl": "ppddl — [随机] PPDDL / [约束] / [连续] / 剩余 [数值] [派生]（t2）",
    "rddl": "rddl — [随机] RDDL（t4 试点 → t5）",
    "hddl": "hddl — [HDDL]（t6）",
    "ma-pddl": "ma-pddl — [多智]（t7）",
    "epddl": "epddl — [认知]（t3）",
}


def backlog_markdown(rows: list[dict]) -> str:
    total_cells = len(rows) * len(TARGET_DIALECTS)
    present_total = sum(len(r["required_present"]) for r in rows)
    missing_total = sum(len(r["required_missing"]) for r in rows)
    markers_total = sum(len(r["unlandable"]) for r in rows)
    by_owner: dict[str, list[tuple[str, str]]] = {}
    for r in rows:
        for d in r["required_missing"]:
            by_owner.setdefault(OWNERS.get(d, "baseline"), []).append((r["chapter"], d))
    lines = [
        "# 全量方言待补清单",
        "",
        "生成依据：`dialect-triage.json`（23 个分章；`_shared.rules.md` 不计入分章）。",
        "契约：`DIALECT-CLOSURE-CONTRACT.md`（dialect-closure-contract/1.1）：23 章 × 10 方言 = 230 格全部 required，无 optional。",
        "",
        f"当前：格子 {total_cells}；已有 {present_total}；**缺失 {missing_total}**；`[不可落域]` 标记 {markers_total}。",
        "",
        "闭合口径：每个缺失格必须补成「有效代码块（过 G1/G4）」或「`[不可落域]` 标记 + NOTICE §2.x 依据（过 G3）」。",
        "自然语言规则问题（NOTICE §1）悬置、不阻塞、不得写成 `[不可落域]`。",
        "",
        "## 1. 按归属（执行清单）",
        "",
    ]
    for owner in ("ppddl", "epddl", "rddl", "hddl", "ma-pddl"):
        items = by_owner.get(owner, [])
        lines += [f"### {OWNER_TITLES.get(owner, owner)}（缺 {len(items)} 格）", ""]
        if not items:
            lines += ["—", ""]
            continue
        lines += ["| # | 章节 | 缺失方言 |", "|---:|---|---|"]
        for i, (chapter, d) in enumerate(items, 1):
            lines.append(f"| {i} | {chapter} | {d} |")
        lines.append("")
    lines += [
        "## 2. 按方言（缺多少章）",
        "",
        "| 方言 | 归属 | 缺失章数 | 缺失章节 |",
        "|---|---|---:|---|",
    ]
    for d in TARGET_DIALECTS:
        chapters = [r["chapter"] for r in rows if d in r["required_missing"]]
        lines.append(f"| {d} | {OWNERS.get(d, 'baseline')} | {len(chapters)} | {'、'.join(chapters) or '—'} |")
    lines += [
        "",
        "## 3. 本轮完成与后续工程",
        "",
        "### 3.1 本轮已完成",
        "",
        "- 规则源：23 章 × 10 方言 = 230 格闭合（缺失 0；192 条 `[不可落域]`）。",
        "- track 生成器：`tools/gen_tracks.py` 生成 10 轨 × 23 章 = 230 个文件到 `domain/track/<track>/<chapter>.<ext>`；扩展名按契约 §5.1（`.pddl` / `.pddl21` / `.pddl22` / `.pddl3` / `.ppddl` / `.rddl` / `.hddl` / `.ma-pddl` / `.epddl` / `.pddl+`）；`--check` 验证内容幂等、逐字节一致。",
        "- 旧 track 产物已归档到 `domain/track/_legacy_pre_rebuild/`。",
        "- RDDL：23 章自包含模型经官方 RDDLSim `DynamicValidator`；22 章 × 2 seeds 随机冒烟与 10-combat pilot 检查通过。",
        "",
        "### 3.2 仍需完成（不在本轮 track 生成范围）",
        "",
        "- 方言校验器：契约 G4 的 profile lint（`tools/validate_dialects.py` 待建）；HDDL/PPDDL/MA-PDDL/E-PDDL/PDDL+ 等独立 parser 检查仍待补。",
        "- 控制层：契约 §8 的阶段信号/查表/预计算/随机/隐藏信息接口与测试（G7）。",
        "- 独立验证：G1–G8、语义抽检（G6）、报告签字；验证者不得是实现者。",
        "- 跨方言派生依赖：`classical` / `numeric` / `ppddl` 轨按 §5.2 不含 `[派生]` 定义，但部分动作仍引用派生谓词（`next`、`must-pre-retreat`、`in-supply-normal` 等）；需 G6 确认由问题数据/控制层补值，或修订契约把 `[派生]` 纳入这些轨。",
        "- 最终文档收口：独立验证通过后同步 README / NOTICE / backlog / 契约状态（G8）。",
        "",
        "## 4. 生成器实现说明（已实现）",
        "",
        "- 声明层按 `_shared.rules.md` 在前、章节在后合并；共享常量按名去重，23-weather 的重复常量已处理。",
        "- 规则块按 `S(block) ⊆ F(track)` 选择；`ppddl` 轨对 14-charge 同名 `charge` 按契约 §5.3 1a 取 PPDDL 版。",
        "- RDDL、HDDL 采用自包含块；EPDDL 补 `(looking ?i - agent)`；MA-PDDL 的 `:agents` 每章去重一次。",
        "- `[不可落域]` 标记只作闭合证据，不写入轨道文件。",
        "",
        "## 5. 不是「待补」，但不能落域、需要逐条标记的项",
        "",
        "详见 `NOTICE.md`（§0 冻结口径）：",
        "- **自然语言规则问题（悬置，不阻塞域闭环）**：NOTICE §1.1–§1.13。不得写成 `[不可落域]`；代码用保守解释并在块注释注明 `NOTICE §1.x 悬置`。",
        "- **PDDL 天花板（保留说明，按方言落 `[不可落域]` 标记引 NOTICE §2.x）**：§2.1 隐藏信息/完全可观察性、§2.2 堆叠/集合、§2.3 取整/派生数值、§2.4 条件边代价、§2.5 递归路径/最近格、§2.6 classical 裁掉 PDDL3 约束、§2.7 自动触发/阶段时序、§2.8 随机/牌堆、§2.9 卡牌自然语言效果。",
        "- 问题数据与控制层（NOTICE §5）**不是**不可落域；由问题文件/控制层提供。",
    ]
    return "\n".join(lines) + "\n"


def main(argv: Iterable[str] | None = None) -> int:
    ap = argparse.ArgumentParser()
    sub = ap.add_subparsers(dest="cmd", required=True)
    c = sub.add_parser("convert")
    c.add_argument("module", type=Path)
    c.add_argument("--chapter", required=True)
    c.add_argument("--out", type=Path, required=True)
    v = sub.add_parser("validate")
    v.add_argument("dir", type=Path)
    g = sub.add_parser("gaps")
    g.add_argument("dir", type=Path)
    g.add_argument("--json-out", type=Path)
    g.add_argument("--md-out", type=Path)
    t = sub.add_parser("triage")
    t.add_argument("dir", type=Path)
    t.add_argument("--json-out", type=Path)
    t.add_argument("--md-out", type=Path)
    b = sub.add_parser("backlog")
    b.add_argument("dir", type=Path)
    b.add_argument("--md-out", type=Path)
    args = ap.parse_args(list(argv) if argv is not None else sys.argv[1:])

    if args.cmd == "convert":
        args.out.parent.mkdir(parents=True, exist_ok=True)
        args.out.write_text(convert(args.module, args.chapter), encoding="utf-8")
        print(f"wrote {args.out}")
        return 0

    if args.cmd == "gaps":
        rows = gap_report(args.dir)
        if args.json_out:
            args.json_out.write_text(json.dumps(rows, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        if args.md_out:
            args.md_out.write_text(gap_markdown(rows), encoding="utf-8")
        print(json.dumps(rows, ensure_ascii=False, indent=2))
        return 0

    if args.cmd == "triage":
        rows = triage(args.dir)
        if args.json_out:
            args.json_out.write_text(json.dumps(rows, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        if args.md_out:
            args.md_out.write_text(triage_markdown(rows), encoding="utf-8")
        print(json.dumps(rows, ensure_ascii=False, indent=2))
        return 0

    if args.cmd == "backlog":
        rows = triage(args.dir)
        md = backlog_markdown(rows)
        if args.md_out:
            args.md_out.write_text(md, encoding="utf-8")
        print(md)
        return 0

    reports = []
    for p in sorted(args.dir.glob("*.rules.md")):
        reports.append(validate(p))
    print(json.dumps(reports, ensure_ascii=False, indent=2))
    return 0 if all(r["header_ok"] and not r["invalid_blocks"] for r in reports) else 1


if __name__ == "__main__":
    raise SystemExit(main())
