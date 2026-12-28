#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Generate the per-track dialect files from the rule-source chapters.

The rule source is ``domain/chapter/*.rules.md``.  One output file is
written per chapter and per track under ``domain/track/<track>/``.
The output extension is track-specific; see ``TRACKS`` below.

This generator intentionally performs only structural composition.  Semantic
validation of each dialect profile belongs to a separate validator.
"""
from __future__ import annotations

import argparse
import hashlib
import re
import sys
from collections import OrderedDict
from pathlib import Path
from typing import Any, Iterable

ROOT = Path(__file__).resolve().parents[1]
TOOLS = Path(__file__).resolve().parent
sys.path.insert(0, str(TOOLS))
import rule_source as rs  # noqa: E402

C = "[经典]"
N = "[数值]"
DER = "[派生]"
CON = "[约束]"
HDDL = "[HDDL]"
PPDDL = "[随机] PPDDL"
RDDL = "[随机] RDDL"
MA = "[多智]"
EP = "[认知]"
PLUS = "[连续]"

SOURCE_DIR = ROOT / "domain" / "chapter"
OUT_DIR = ROOT / "domain" / "track"

# The extension of every track is deliberately distinct (contract §5.1).
# `.pddl21` / `.pddl22` / `.pddl3` are the PDDL language levels; `.pddl+` is
# the PDDL+ notation; the other suffixes are the language/extension names.
TRACKS: tuple[dict[str, Any], ...] = (
    {
        "name": "classical",
        "allow": {C},
        "ext": ".pddl",
        "mode": "merged",
        "req": ":adl",
    },
    {
        "name": "numeric",
        "allow": {C, N},
        "ext": ".pddl21",
        "mode": "merged",
        "req": ":adl :numeric-fluents",
    },
    {
        "name": "derived",
        "allow": {C, N, DER},
        "ext": ".pddl22",
        "mode": "merged",
        "req": ":adl :numeric-fluents :derived-predicates",
    },
    {
        "name": "constraints",
        "allow": {C, N, DER, CON},
        "ext": ".pddl3",
        "mode": "merged",
        "req": ":adl :numeric-fluents :derived-predicates :constraints",
    },
    {
        "name": "ppddl",
        "allow": {C, N, PPDDL},
        "ext": ".ppddl",
        "mode": "merged",
        "req": ":adl :numeric-fluents :probabilistic-effects",
    },
    {
        "name": "rddl",
        "allow": {RDDL},
        "ext": ".rddl",
        "mode": "self",
        "req": None,
    },
    {
        "name": "hddl",
        "allow": {HDDL},
        "ext": ".hddl",
        "mode": "self",
        "req": None,
    },
    {
        "name": "ma-pddl",
        "allow": {C, N, DER, MA},
        "ext": ".ma-pddl",
        "mode": "merged",
        "req": ":multi-agent :adl :numeric-fluents :derived-predicates",
    },
    {
        "name": "epddl",
        "allow": {C, N, DER, EP},
        "ext": ".epddl",
        "mode": "merged",
        "req": ":adl :numeric-fluents :derived-predicates :mep",
    },
    {
        "name": "pddl-plus",
        "allow": {C, N, DER, PLUS},
        "ext": ".pddl+",
        "mode": "merged",
        "req": (
            ":adl :numeric-fluents :derived-predicates "
            ":durative-actions :continuous-effects :duration-inequalities"
        ),
    },
)

DECL_KINDS = {"types", "constants", "predicates", "functions"}
NAMED_RULE_KINDS = {"action", "derived", "event", "durative-action", "process", "method", "task"}
_TOK_RE = re.compile(r"\(|\)|[^\s()]+")


def sha256_file(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def strip_marker_lines(code: str) -> str:
    """Remove [不可落域] marker lines (both ; and // forms)."""
    return re.sub(
        r"(?m)^[ \t]*(?:;+|//+)[ \t]*【不可落域】[^\n]*(?:\n|$)",
        "",
        code,
    )


def strip_leading_comments(code: str, rddl: bool) -> str:
    """Drop a leading comment/blank block so generated files start with code."""
    lines = code.splitlines()
    i = 0
    in_block = False
    while i < len(lines):
        s = lines[i].strip()
        if not s:
            i += 1
            continue
        if rddl:
            if in_block:
                if "*/" in s:
                    in_block = False
                i += 1
                continue
            if s.startswith("//"):
                i += 1
                continue
            if s.startswith("/*"):
                if "*/" not in s:
                    in_block = True
                i += 1
                continue
            if s.startswith("*"):
                i += 1
                continue
            break
        if s.startswith(";"):
            i += 1
            continue
        break
    return "\n".join(lines[i:]).strip()


def strip_pddl_comments(text: str) -> str:
    """Remove ; comments outside double-quoted strings."""
    out: list[str] = []
    i = 0
    n = len(text)
    in_string = False
    while i < n:
        ch = text[i]
        if in_string:
            out.append(ch)
            if ch == '"':
                in_string = False
            i += 1
            continue
        if ch == '"':
            in_string = True
            out.append(ch)
            i += 1
            continue
        if ch == ";":
            while i < n and text[i] not in "\r\n":
                i += 1
            continue
        out.append(ch)
        i += 1
    return "".join(out)


def extract_top_forms(text: str) -> list[str]:
    """Extract balanced, top-level parenthesized forms from comment-free text."""
    forms: list[str] = []
    i = 0
    n = len(text)
    while i < n:
        if text[i].isspace():
            i += 1
            continue
        if text[i] != "(":
            snippet = text[i:i + 60].replace("\n", " ")
            raise ValueError(f"unexpected top-level token: {snippet!r}")
        start = i
        depth = 0
        in_string = False
        while i < n:
            ch = text[i]
            if in_string:
                if ch == '"':
                    in_string = False
                i += 1
                continue
            if ch == '"':
                in_string = True
                i += 1
                continue
            if ch == "(":
                depth += 1
            elif ch == ")":
                depth -= 1
                if depth == 0:
                    i += 1
                    break
            i += 1
        else:
            raise ValueError("unterminated top-level form")
        forms.append(text[start:i].strip())
    return forms


def form_kind(form: str) -> str:
    m = re.match(r"^\(\s*([^\s()]+)", form)
    if not m:
        raise ValueError(f"cannot determine form kind: {form[:80]!r}")
    head = m.group(1)
    return head[1:] if head.startswith(":") else head


def entity_name(form: str, kind: str) -> str | None:
    if kind in NAMED_RULE_KINDS:
        m = re.match(r"^\(\s*:" + re.escape(kind) + r"\s+([^\s()]+)", form)
        return m.group(1) if m else None
    if kind == "derived":
        m = re.match(r"^\(\s*:derived\s+\(\s*([^\s()]+)", form)
        return m.group(1) if m else None
    return None


def parse_sexpr(text: str) -> Any:
    """Parse one standard S-expression (used only for declaration forms)."""
    tokens = _TOK_RE.findall(text)
    pos = 0

    def parse() -> Any:
        nonlocal pos
        if pos >= len(tokens):
            raise ValueError("unexpected end of S-expression")
        token = tokens[pos]
        pos += 1
        if token == "(":
            values: list[Any] = []
            while True:
                if pos >= len(tokens):
                    raise ValueError("unterminated S-expression")
                if tokens[pos] == ")":
                    pos += 1
                    return values
                values.append(parse())
        if token == ")":
            raise ValueError("unexpected ')' in S-expression")
        return token

    value = parse()
    if pos != len(tokens):
        raise ValueError(f"trailing tokens after S-expression: {tokens[pos:]!r}")
    return value


def to_sexpr(value: Any) -> str:
    if isinstance(value, list):
        return "(" + " ".join(to_sexpr(item) for item in value) + ")"
    return str(value)


def typed_entries(items: Iterable[Any]) -> list[tuple[str, str]]:
    """Parse PDDL typed names: ``a b - type c - type2``.

    Untyped names default to ``object``.  Types are kept as serialized forms so
    ``(either ...)`` is preserved.
    """
    entries: list[tuple[str, str]] = []
    pending: list[str] = []
    items = list(items)
    i = 0
    while i < len(items):
        item = items[i]
        if item == "-":
            i += 1
            if i >= len(items):
                raise ValueError("dangling '-' in typed list")
            typ = to_sexpr(items[i])
            for name in pending:
                entries.append((name, typ))
            pending = []
        elif isinstance(item, list):
            raise ValueError(f"unexpected list in typed list: {to_sexpr(item)}")
        else:
            pending.append(str(item))
        i += 1
    for name in pending:
        entries.append((name, "object"))
    return entries


def parse_constants(form: str) -> list[tuple[str, str]]:
    parsed = parse_sexpr(form)
    if not isinstance(parsed, list) or parsed[0] != ":constants":
        raise ValueError("not a :constants form")
    return typed_entries(parsed[1:])


def parse_predicates(form: str) -> list[tuple[str, str]]:
    parsed = parse_sexpr(form)
    if not isinstance(parsed, list) or parsed[0] != ":predicates":
        raise ValueError("not a :predicates form")
    result: list[tuple[str, str]] = []
    for entry in parsed[1:]:
        if not isinstance(entry, list) or not entry:
            raise ValueError(f"invalid predicate declaration: {to_sexpr(entry)}")
        result.append((str(entry[0]), to_sexpr(entry)))
    return result


def parse_functions(form: str) -> list[tuple[str, str, str | None]]:
    parsed = parse_sexpr(form)
    if not isinstance(parsed, list) or parsed[0] != ":functions":
        raise ValueError("not a :functions form")
    result: list[tuple[str, str, str | None]] = []
    i = 1
    while i < len(parsed):
        entry = parsed[i]
        if not isinstance(entry, list) or not entry:
            raise ValueError(f"invalid function declaration: {to_sexpr(entry)}")
        i += 1
        ret: str | None = None
        if i + 1 < len(parsed) and parsed[i] == "-":
            ret = to_sexpr(parsed[i + 1])
            i += 2
        result.append((str(entry[0]), to_sexpr(entry), ret))
    return result


def prepare_blocks(blocks: list[dict[str, str]]) -> list[dict[str, Any]]:
    """Parse a chapter's (or _shared's) comment-free top-level forms."""
    out: list[dict[str, Any]] = []
    for b in blocks:
        tags = set(rs.dialects_in(b["dialect"]))
        # RDDL is not an S-expression language, and the HDDL blocks are
        # self-contained domains handled by the self-contained track. Neither
        # participates in a merged PDDL-family track, so do not S-parse them.
        if RDDL in tags or HDDL in tags:
            entries: list[tuple[str, str]] = []
        else:
            code = strip_pddl_comments(b["code"])
            forms = extract_top_forms(code)
            entries = [(form, form_kind(form)) for form in forms]
        out.append({
            "rule": b["rule"],
            "dialect": b["dialect"],
            "tags": tags,
            "code": b["code"],
            "forms": entries,
        })
    return out


def indent(text: str, prefix: str = "  ") -> str:
    return "\n".join(prefix + line for line in text.splitlines())


def format_constants(entries: list[tuple[str, str]]) -> str:
    groups: OrderedDict[str, list[str]] = OrderedDict()
    for name, typ in entries:
        groups.setdefault(typ, []).append(name)
    lines = ["(:constants"]
    for typ, names in groups.items():
        lines.append(f"  {' '.join(names)} - {typ}")
    lines.append(")")
    return "\n".join(lines)


def format_predicates(entries: list[tuple[str, str]]) -> str:
    lines = ["(:predicates"]
    for _name, signature in entries:
        lines.append(f"  {signature}")
    lines.append(")")
    return "\n".join(lines)


def format_functions(entries: list[tuple[str, str, str | None]]) -> str:
    lines = ["(:functions"]
    for _name, signature, ret in entries:
        lines.append(f"  {signature}" + (f" - {ret}" if ret is not None else ""))
    lines.append(")")
    return "\n".join(lines)


def collect_declarations(
    track: dict[str, Any],
    shared_blocks: list[dict[str, Any]],
    chapter_blocks: list[dict[str, Any]],
) -> tuple[list[str], list[tuple[str, str]], list[tuple[str, str]], list[tuple[str, str, str | None]]]:
    allow = track["allow"]
    types_forms: list[str] = []
    constants: OrderedDict[str, str] = OrderedDict()
    predicates: OrderedDict[str, str] = OrderedDict()
    functions: OrderedDict[str, tuple[str, str | None]] = OrderedDict()

    for blocks in (shared_blocks, chapter_blocks):
        for block in blocks:
            tags = block["tags"]
            for form, kind in block["forms"]:
                if kind == "types" and C in tags and C in allow:
                    parsed = parse_sexpr(form)
                    if isinstance(parsed, list) and len(parsed) > 1:
                        types_forms.append(form)
                elif kind == "constants" and C in tags and C in allow:
                    for name, typ in parse_constants(form):
                        previous = constants.get(name)
                        if previous is None:
                            constants[name] = typ
                        elif previous != typ:
                            raise ValueError(
                                f"constant {name} declared with two types: {previous} / {typ}"
                            )
                elif kind == "predicates" and C in tags and C in allow:
                    for name, signature in parse_predicates(form):
                        previous = predicates.get(name)
                        if previous is None:
                            predicates[name] = signature
                        elif previous != signature:
                            raise ValueError(
                                f"predicate {name} declared with two signatures: "
                                f"{previous} / {signature}"
                            )
                elif kind == "functions" and N in tags and N in allow:
                    for name, signature, ret in parse_functions(form):
                        previous = functions.get(name)
                        if previous is None:
                            functions[name] = (signature, ret)
                        elif previous != (signature, ret):
                            raise ValueError(
                                f"function {name} declared with two signatures: "
                                f"{previous} / {(signature, ret)}"
                            )
    if track["name"] == "epddl":
        looking = "(looking ?i - agent)"
        previous = predicates.get("looking")
        if previous is None:
            predicates["looking"] = looking
        elif previous != looking:
            raise ValueError(f"predicate looking has an incompatible declaration: {previous}")

    return (
        types_forms,
        list(constants.items()),
        list(predicates.items()),
        [(name, signature, ret) for name, (signature, ret) in functions.items()],
    )


def build_merged(
    track: dict[str, Any],
    chapter: str,
    chapter_sha: str,
    shared_sha: str,
    shared_blocks: list[dict[str, Any]],
    chapter_blocks: list[dict[str, Any]],
) -> str:
    allow = track["allow"]
    types_forms, constants, predicates, functions = collect_declarations(
        track, shared_blocks, chapter_blocks
    )

    selected: list[dict[str, Any]] = [
        block for block in chapter_blocks if block["tags"] <= allow
    ]

    # `ppddl` track: a [随机] PPDDL action overrides a same-name [数值] action.
    # This is the explicit alternative exception in contract §5.3 (1a).
    pp_names: set[str] = set()
    if track["name"] == "ppddl":
        for block in selected:
            if PPDDL not in block["tags"]:
                continue
            for form, kind in block["forms"]:
                if kind in NAMED_RULE_KINDS:
                    name = entity_name(form, kind)
                    if name is not None:
                        pp_names.add(name)

    agents_forms: list[str] = []
    rule_groups: list[tuple[dict[str, Any], list[str]]] = []
    seen_rule_names: dict[str, tuple[str, str]] = {}

    for block in selected:
        forms_for_block: list[str] = []
        for form, kind in block["forms"]:
            if kind in DECL_KINDS or kind == "requirements":
                continue
            if kind == "agents":
                if form not in agents_forms:
                    agents_forms.append(form)
                continue
            name = entity_name(form, kind) if kind in NAMED_RULE_KINDS else None
            if (
                track["name"] == "ppddl"
                and name is not None
                and name in pp_names
                and PPDDL not in block["tags"]
            ):
                continue
            if name is not None:
                previous = seen_rule_names.get(name)
                if previous is not None:
                    raise ValueError(
                        f"{track['name']}/{chapter}: duplicate rule entity {name} "
                        f"({previous[0]} and {kind})"
                    )
                seen_rule_names[name] = (kind, block["rule"])
            forms_for_block.append(form)
        if forms_for_block:
            rule_groups.append((block, forms_for_block))

    if track["name"] == "ma-pddl" and not agents_forms:
        raise ValueError(f"ma-pddl/{chapter}: missing (:agents ...) form")

    lines: list[str] = [
        f"(define (domain napoleon-{chapter}-{track['name']})",
        f"  (:requirements {track['req']})",
    ]
    for form in types_forms:
        lines.append(indent(form))
    if constants:
        lines.append(indent(format_constants(constants)))
    if predicates:
        lines.append(indent(format_predicates(predicates)))
    if functions:
        lines.append(indent(format_functions(functions)))
    for form in agents_forms:
        lines.append(indent(form))
    for block, forms in rule_groups:
        lines.append(f"  ;; 规则：{block['rule']}")
        for form in forms:
            lines.append(indent(form))
    lines.append(")")
    return "\n".join(lines) + "\n"


def build_self(
    track: dict[str, Any],
    chapter: str,
    chapter_sha: str,
    chapter_blocks: list[dict[str, Any]],
) -> str:
    allow = track["allow"]
    selected = [block for block in chapter_blocks if block["tags"] <= allow]
    if len(selected) != 1:
        raise ValueError(
            f"{track['name']}/{chapter}: expected exactly one self-contained block, "
            f"got {len(selected)}"
        )
    block = selected[0]
    code = strip_marker_lines(block["code"]).strip()
    code = strip_leading_comments(code, track["name"] == "rddl")
    if track["name"] == "hddl":
        if not re.search(r"\(\s*define\s+\(\s*domain\b", code):
            raise ValueError(f"hddl/{chapter}: block is not a self-contained domain")
    elif track["name"] == "rddl":
        if not re.search(r"\bdomain\s+\S+\s*\{", code) or not re.search(r"\binstance\s+\S+\s*\{", code):
            raise ValueError(f"rddl/{chapter}: block lacks domain or instance")
    else:
        raise ValueError(f"unsupported self-contained track {track['name']}")
    return code + "\n"


def build_outputs() -> dict[Path, str]:
    chapter_paths = rs.chapter_files(SOURCE_DIR)
    shared_path = SOURCE_DIR / "_shared.rules.md"
    shared_sha = sha256_file(shared_path)
    shared_raw = rs.split_blocks(shared_path.read_text(encoding="utf-8"))
    shared_blocks = prepare_blocks(shared_raw)

    outputs: dict[Path, str] = {}
    for chapter_path in chapter_paths:
        chapter = chapter_path.name[: -len(".rules.md")]
        chapter_sha = sha256_file(chapter_path)
        raw_blocks = rs.split_blocks(chapter_path.read_text(encoding="utf-8"))
        chapter_blocks = prepare_blocks(raw_blocks)
        for track in TRACKS:
            if track["mode"] == "merged":
                content = build_merged(
                    track, chapter, chapter_sha, shared_sha, shared_blocks, chapter_blocks
                )
            else:
                content = build_self(track, chapter, chapter_sha, chapter_blocks)
            outputs[OUT_DIR / track["name"] / (chapter + track["ext"])] = content
    return outputs


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--check", action="store_true", help="verify existing files instead of writing")
    args = ap.parse_args(argv)

    outputs = build_outputs()
    if args.check:
        problems: list[str] = []
        for path, content in outputs.items():
            if not path.exists():
                problems.append(f"missing: {path.relative_to(ROOT)}")
            elif path.read_bytes() != content.encode("utf-8"):
                problems.append(f"stale: {path.relative_to(ROOT)}")
        if problems:
            print("\n".join(problems))
            print(f"FAIL: {len(problems)} of {len(outputs)} track files missing or stale")
            return 1
        print(f"OK: {len(outputs)} track files match generated content")
        return 0

    for path, content in outputs.items():
        path.parent.mkdir(parents=True, exist_ok=True)
        with path.open("w", encoding="utf-8", newline="\n") as fh:
            fh.write(content)

    by_track: dict[str, int] = {}
    for track in TRACKS:
        by_track[track["name"]] = len(list((OUT_DIR / track["name"]).glob(f"*{track['ext']}")))
    print(f"wrote {len(outputs)} track files under {OUT_DIR.relative_to(ROOT)}")
    for track in TRACKS:
        print(f"  {track['name']}: {by_track[track['name']]} files ({track['ext']})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
