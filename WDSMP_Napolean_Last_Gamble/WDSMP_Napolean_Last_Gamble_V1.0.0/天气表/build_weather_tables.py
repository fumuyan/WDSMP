# -*- coding: utf-8 -*-
"""《拿破仑的孤注一掷》第 49 页天气表：生成 + 校验 PDDL 数据。

三张表：
  天气判定（4 个日期 × 4 种天气的闭区间 + 回合修正 + 0=良好）
  历史天气（4 个日期 × 6 个回合）
  天气影响（下雨/雷暴/泥泞/夜晚/炎热）

用法：
  python build_weather_tables.py          生成 .pddl / .md / .png
  python build_weather_tables.py --check  只校验已生成的 .pddl
"""
from __future__ import annotations

import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
DOMAIN = os.path.join(HERE, "domain_napoleon_weather_tables.pddl")
PROBLEM = os.path.join(HERE, "problem_napoleon_weather_tables.p49.pddl")
MARKDOWN = os.path.join(HERE, "weather_tables_reconstructed.md")
PNG = os.path.join(HERE, "weather_tables_reconstructed.png")

# ---------------------------------------------------------------- 表数据
DATES = [("jun15", "6月15日"), ("jun16", "6月16日"),
         ("jun17", "6月17日"), ("jun18", "6月18日")]

# 回合、显示名、修正的上调量/下调量（p.49 修正栏：-1 / 0 / +1 / +2）
TIMES = [
    ("t3am", "3AM", 0, 1), ("t6am", "6AM", 0, 1),
    ("t9am", "9AM", 0, 0), ("tnoon", "中午 Noon", 0, 0),
    ("t3pm", "3PM", 1, 0), ("t6pm", "6PM", 2, 0),
    ("t9pm", "9PM/午夜", 2, 0),
]

DICE = [("d1", 1), ("d2", 2), ("d3", 3), ("d4", 4), ("d5", 5), ("d6", 6)]

# 掷骰判定：日期 × 天气 -> 修正后点数的闭区间
ROLL = {
    "jun15": {"good": (1, 3), "hot": (4, 5), "rain": (6, 6), "thunderstorm": (7, 8)},
    "jun16": {"good": (1, 3), "hot": (4, 5), "rain": (6, 6), "thunderstorm": (7, 8)},
    "jun17": {"good": (1, 3), "hot": (4, 5), "rain": (6, 6), "thunderstorm": (7, 8)},
    "jun18": {"good": (1, 4), "hot": (5, 6), "rain": (7, 7), "thunderstorm": (8, 8)},
}
ROLLED_WEATHERS = ["good", "hot", "rain", "thunderstorm"]

# 历史天气：日期 × 回合 -> 天气
HISTORY = {
    "jun15": ["good", "good", "hot", "hot", "rain", "thunderstorm"],
    "jun16": ["good", "good", "hot", "hot", "rain", "thunderstorm"],
    "jun17": ["good", "good", "hot", "thunderstorm", "rain", "mud"],
    "jun18": ["mud", "mud", "good", "good", "good", "good"],
}
HISTORY_TIMES = ["t6am", "t9am", "tnoon", "t3pm", "t6pm", "t9pm"]

# 天气影响表：布尔效果
EFFECTS = {
    "good": [],
    "hot": ["charge-plus-1"],
    "rain": ["los-adj", "bombard-forbidden"],
    "thunderstorm": ["los-adj", "bombard-forbidden",
                     "charge-plus-1", "arstar-to-melee"],
    "mud": ["charge-forbidden"],
    "night": ["los-adj", "bombard-forbidden", "charge-forbidden"],
}
CONDITIONS = ["rain", "thunderstorm", "mud", "night", "hot"]

# 数值修正：bombard-penalty（正数幅度）, artillery-factor, infantry-factor, move-factor
MODS = {
    "good": (0, 1, 1, 1),
    "hot": (1, 0.75, 1, 1),
    "rain": (0, 0.75, 1, 1),
    "thunderstorm": (0, 0.75, 0.5, 2),
    "mud": (2, 0.5, 1, 2),
    "night": (0, 1, 1, 1),
}

W_LABEL = {"good": "良好", "hot": "炎热", "rain": "下雨",
           "thunderstorm": "雷暴", "mud": "泥泞", "night": "夜晚"}
EFFECT_COLS = ["视线", "炮击", "架设浮桥", "构筑工事化阵地", "冲锋掷骰",
               "河流湖泊", "战斗力下降", "移动消耗", "Ar*/Dr*结果"]


# ---------------------------------------------------------------- 生成
def _fact(name, *args):
    return "    (" + " ".join((name,) + args) + ")"


def emit_problem() -> str:
    out = [
        "; ============================================================",
        "; 《拿破仑的孤注一掷》第 49 页天气表 —— 数据 + 演示问题",
        "; 由 build_weather_tables.py 生成（python build_weather_tables.py）。",
        ";",
        "; 演示：jun15 的 6PM 掷 d5：5 + (+2) = 7 -> 雷暴。",
        ";   调用（1 步）：determine-weather jun15 d5 t6pm good thunderstorm thunderstorm",
        ";   目标天气 = 雷暴，于是 los-adjacent / bombard-forbidden /",
        ";   charge-plus-1 / arstar-to-melee 都成立。",
        ";",
        "; 持续性示例（不在本目标里）：若当前天气是泥泞，jun15 的 3PM 掷 d4，",
        ";   4 + (+1) = 5 -> 炎热；因为上一次是泥泞，持续性把炎热改为良好。",
        ";",
        "; 天气判定是 1D6 + 回合修正：表里的 7–8 只可能由 +1/+2 得到，",
        "; 修正后点数范围 0（良好）到 8（雷暴）。",
        "; ============================================================",
        "(define (problem napoleon-weather-tables-p49)",
        "  (:domain napoleon-weather-tables)",
        "  (:objects",
        "    jun15 jun16 jun17 jun18 - date",
        "    t3am t6am t9am tnoon t3pm t6pm t9pm - time-of-day",
        "    d1 d2 d3 d4 d5 d6 - die-face",
        "  )",
        "  (:init",
    ]

    out.append("    ; ---- 骰面与回合修正（up/down 两项，避免负数） ----")
    for dname, value in DICE:
        out.append(f"    (= (die-value {dname}) {value})")
    for tname, _lab, up, down in TIMES:
        out.append(f"    (= (time-mod-up {tname}) {up})")
        out.append(f"    (= (time-mod-down {tname}) {down})")
    out.append("")

    out.append("    ; ---- 天气判定表（4 日期 × 4 天气的闭区间） ----")
    for dname, dlab in DATES:
        out.append(f"    ; {dlab}")
        for wname in ROLLED_WEATHERS:
            lo, hi = ROLL[dname][wname]
            out.append(f"    (= (weather-roll-min {dname} {wname}) {lo})")
            out.append(f"    (= (weather-roll-max {dname} {wname}) {hi})")
    out.append("")

    out.append("    ; ---- 历史天气表（4 日期 × 6 回合） ----")
    for dname, dlab in DATES:
        out.append(f"    ; {dlab}")
        for i, tname in enumerate(HISTORY_TIMES):
            out.append(_fact("historical-weather", dname, tname, HISTORY[dname][i]))
    out.append("")

    out.append("    ; ---- 天气影响表：布尔效果 ----")
    for wname in ["good"] + CONDITIONS:
        for e in EFFECTS[wname]:
            out.append(_fact("weather-effect", wname, e))
    out.append("")

    out.append("    ; ---- 天气影响表：数值修正 ----")
    for wname in ["good"] + CONDITIONS:
        b, a, inf, mv = MODS[wname]
        out.append(f"    (= (bombard-penalty {wname}) {b})")
        out.append(f"    (= (artillery-factor {wname}) {a})")
        out.append(f"    (= (infantry-factor {wname}) {inf})")
        out.append(f"    (= (move-factor {wname}) {mv})")
    out.append("")

    out.append("    ; ---- 演示起点：前一天良好 ----")
    out.append(_fact("weather", "good"))
    out.append("  )")
    out.append("  (:goal (and")
    out.append("    (weather thunderstorm)")
    out.append("    (rolled-mode)")
    out.append("    (los-adjacent)")
    out.append("    (bombard-forbidden)")
    out.append("    (charge-plus-1)")
    out.append("    (arstar-to-melee)")
    out.append("  ))")
    out.append(")")
    return "\n".join(out) + "\n"


# ---------------------------------------------------------------- 通用解析
KEYWORDS = {
    "and", "or", "not", "when", "forall", "exists", "imply",
    "=", "<", ">", "<=", ">=", "+", "-", "*", "/",
    "assign", "increase", "decrease", "probabilistic",
}


def parse_sexpr(text: str):
    text = re.sub(r";[^\n]*", "", text)
    tokens = re.findall(r"\(|\)|[^\s()]+", text)
    pos = 0

    def parse():
        nonlocal pos
        assert tokens[pos] == "(", f"expected ( at {pos}"
        pos += 1
        out = []
        while tokens[pos] != ")":
            if tokens[pos] == "(":
                out.append(parse())
            else:
                out.append(tokens[pos])
                pos += 1
        pos += 1
        return out

    tree = parse()
    assert pos == len(tokens), f"trailing tokens: {tokens[pos:pos + 5]}"
    return tree


def _typed_list(items):
    out, pending = [], []
    i = 0
    while i < len(items):
        tok = items[i]
        if tok == "-":
            typ = items[i + 1]
            for name in pending:
                out.append((name, typ))
            pending = []
            i += 2
        else:
            pending.append(tok)
            i += 1
    for name in pending:
        out.append((name, "object"))
    return out


def _ordered_names(typed_items):
    out, pending = [], []
    i = 0
    while i < len(typed_items):
        tok = typed_items[i]
        if tok == "-":
            out.extend(pending)
            pending = []
            i += 2
        else:
            pending.append(tok)
            i += 1
    out.extend(pending)
    return out


class Domain:
    def __init__(self, path):
        tree = parse_sexpr(open(path, encoding="utf-8").read())
        self.name = tree[1][1]
        self.types = {}
        self.constants = []
        self.preds = {}
        self.funcs = {}
        self.actions = []
        self.derived = []
        for sec in tree[2:]:
            if not isinstance(sec, list) or not sec:
                continue
            head = sec[0]
            if head == ":types":
                for name, typ in _typed_list(sec[1:]):
                    self.types[name] = typ
            elif head == ":constants":
                self.constants.extend(_typed_list(sec[1:]))
            elif head == ":predicates":
                for p in sec[1:]:
                    self.preds[p[0]] = [t for _n, t in _typed_list(p[1:])]
            elif head == ":functions":
                for f in sec[1:]:
                    self.funcs[f[0]] = [t for _n, t in _typed_list(f[1:])]
            elif head == ":derived":
                pred = sec[1]
                params = {n: t for n, t in _typed_list(pred[1:])}
                self.derived.append((pred[0],
                                     [params[n] for n in _ordered_names(pred[1:])],
                                     sec[2], params))
            elif head == ":action":
                name = sec[1]
                params, order, pre, eff = {}, [], None, None
                i = 2
                while i < len(sec):
                    key = sec[i]
                    val = sec[i + 1] if i + 1 < len(sec) else None
                    if key == ":parameters":
                        for n, t in _typed_list(val):
                            params[n] = t
                            order.append(n)
                    elif key == ":precondition":
                        pre = val
                    elif key == ":effect":
                        eff = val
                    i += 2
                self.actions.append((name, params, pre, eff, order))
        self.derived_preds = {d[0]: d[1] for d in self.derived}
        self.all_preds = dict(self.preds)
        self.all_preds.update(self.derived_preds)

    def is_subtype(self, typ, expected):
        while typ is not None:
            if typ == expected:
                return True
            typ = self.types.get(typ)
        return False


class Problem:
    def __init__(self, path):
        tree = parse_sexpr(open(path, encoding="utf-8").read())
        self.name = tree[1][1]
        self.objects = []
        self.init = []
        self.numeric = []
        self.goal = None
        for sec in tree[2:]:
            if not isinstance(sec, list) or not sec:
                continue
            if sec[0] == ":objects":
                self.objects = _typed_list(sec[1:])
            elif sec[0] == ":init":
                for atom in sec[1:]:
                    if isinstance(atom, list) and atom and atom[0] == "=" \
                            and isinstance(atom[1], list):
                        self.numeric.append(atom)
                    else:
                        self.init.append(atom)
            elif sec[0] == ":goal":
                self.goal = sec[1]


def _walk_atoms(node, on_atom, scope):
    if not isinstance(node, list) or not node:
        return
    head = node[0]
    if head in ("and", "or"):
        for x in node[1:]:
            _walk_atoms(x, on_atom, scope)
    elif head == "not":
        _walk_atoms(node[1], on_atom, scope)
    elif head == "when":
        _walk_atoms(node[1], on_atom, scope)
        _walk_atoms(node[2], on_atom, scope)
    elif head in ("forall", "exists"):
        inner = dict(scope)
        for n, t in _typed_list(node[1]):
            inner[n] = t
        _walk_atoms(node[2], on_atom, inner)
    elif head == "imply":
        _walk_atoms(node[1], on_atom, scope)
        _walk_atoms(node[2], on_atom, scope)
    elif head in ("assign", "increase", "decrease"):
        on_atom(node, scope)
    else:
        on_atom(node, scope)


def check_domain(dom: Domain):
    problems = []
    consts = dict(dom.constants)

    def check_atom(atom, scope, where=""):
        if not isinstance(atom, list) or not atom:
            return
        head = atom[0]
        if head in KEYWORDS or head.startswith("?"):
            for x in atom[1:]:
                if isinstance(x, list):
                    check_term(x, scope, where)
            return
        if head in dom.funcs:
            check_term(atom, scope, where)
            return
        if head not in dom.all_preds:
            problems.append(f"{where}: 未声明的谓词/函数 {head}")
            return
        expected = dom.all_preds[head]
        if len(atom) - 1 != len(expected):
            problems.append(f"{where}: {head} 参数 {len(atom) - 1} 个，声明 {len(expected)} 个")
            return
        for i, (arg, exp_t) in enumerate(zip(atom[1:], expected)):
            if isinstance(arg, list):
                check_term(arg, scope, where)
                continue
            if arg.startswith("?"):
                if arg not in scope:
                    problems.append(f"{where}: {head} 的变量 {arg} 没在参数里声明")
                    continue
                got = scope[arg]
            elif arg in consts:
                got = consts[arg]
            else:
                problems.append(f"{where}: {head} 的对象 {arg} 未声明")
                continue
            if not dom.is_subtype(got, exp_t):
                problems.append(f"{where}: {head} 第 {i + 1} 个参数 {arg}:{got} 不是 {exp_t}")

    def check_term(term, scope, where):
        if not isinstance(term, list) or not term:
            return
        head = term[0]
        if head in dom.funcs:
            expected = dom.funcs[head]
            if len(term) - 1 != len(expected):
                problems.append(f"{where}: 函数 {head} 参数个数不对")
            for arg in term[1:]:
                if isinstance(arg, list):
                    check_term(arg, scope, where)
                elif arg.startswith("?") and arg not in scope:
                    problems.append(f"{where}: 函数 {head} 的变量 {arg} 未声明")
        elif head in ("+", "-", "*", "/"):
            for arg in term[1:]:
                if isinstance(arg, list):
                    check_term(arg, scope, where)
        else:
            check_atom(term, scope, where)

    for name, params, pre, eff, _order in dom.actions:
        scope = dict(params)
        if pre is None or eff is None:
            problems.append(f"动作 {name}: 缺 precondition/effect")
            continue
        _walk_atoms(pre, lambda a, s: check_atom(a, s, where=f"动作 {name} 前提"), scope)
        _walk_atoms(eff, lambda a, s: check_atom(a, s, where=f"动作 {name} 效果"), scope)

    for name, _ptypes, body, params in dom.derived:
        scope = dict(params)
        _walk_atoms(body, lambda a, s: check_atom(a, s, where=f"派生 {name}"), scope)
    return problems


def check_problem(dom: Domain, prb: Problem):
    problems = []
    objects = dict(prb.objects)
    consts = dict(dom.constants)

    for name, typ in prb.objects:
        if typ != "object" and typ not in dom.types:
            problems.append(f":objects {name} 的类型 {typ} 未在域中声明")

    for item in DATES + TIMES + DICE:
        if item[0] not in objects:
            problems.append(f":objects 缺少 {item[0]}")

    nums = {}
    for atom in prb.numeric:
        fn = atom[1]
        key = (fn[0],) + tuple(fn[1:])
        if fn[0] not in dom.funcs:
            problems.append(f"init: 未声明函数 {fn[0]}")
            continue
        nums[key] = atom[2]
        for arg in fn[1:]:
            if arg not in objects and arg not in consts:
                problems.append(f"init: {fn[0]} 对象/常量 {arg} 未声明")

    # 骰面、回合修正
    for dname, value in DICE:
        if nums.get(("die-value", dname)) != str(value):
            problems.append(f"die-value {dname} 应为 {value}")
    for tname, _lab, up, down in TIMES:
        if nums.get(("time-mod-up", tname)) != str(up):
            problems.append(f"time-mod-up {tname} 应为 {up}")
        if nums.get(("time-mod-down", tname)) != str(down):
            problems.append(f"time-mod-down {tname} 应为 {down}")

    # 判定表：每个日期 1..8 被四个天气区间恰好覆盖一次
    for dname, _dlab in DATES:
        cover = {}
        for wname in ROLLED_WEATHERS:
            lo = nums.get(("weather-roll-min", dname, wname))
            hi = nums.get(("weather-roll-max", dname, wname))
            if lo is None or hi is None:
                problems.append(f"缺 {dname}/{wname} 的区间")
                continue
            lo, hi = int(lo), int(hi)
            if lo > hi:
                problems.append(f"{dname}/{wname} 区间倒置")
            for n in range(lo, hi + 1):
                cover.setdefault(n, []).append(wname)
        for n in range(1, 9):
            if len(cover.get(n, [])) != 1:
                problems.append(f"{dname} 的 {n} 点覆盖 {cover.get(n)}")
        if set(cover) != set(range(1, 9)):
            problems.append(f"{dname} 的区间不足 1..8")

    # 历史天气：4 日期 × 6 回合，值与数据一致
    hist = {}
    for atom in prb.init:
        if atom and atom[0] == "historical-weather":
            if len(atom) != 4:
                problems.append("historical-weather 参数个数不对")
                continue
            hist[(atom[1], atom[2])] = atom[3]
            for arg in atom[1:]:
                if arg not in objects and arg not in consts:
                    problems.append(f"historical-weather 未声明 {arg}")
    for dname, _dlab in DATES:
        for i, tname in enumerate(HISTORY_TIMES):
            got = hist.get((dname, tname))
            want = HISTORY[dname][i]
            if got != want:
                problems.append(f"历史天气 {dname}/{tname}: {got} != {want}")

    # 布尔效果：每个天气恰好等于数据
    eff = {w: set() for w in ["good"] + CONDITIONS}
    for atom in prb.init:
        if atom and atom[0] == "weather-effect":
            if len(atom) != 3:
                problems.append("weather-effect 参数个数不对")
                continue
            eff.setdefault(atom[1], set()).add(atom[2])
    for w in ["good"] + CONDITIONS:
        want = set(EFFECTS[w])
        if eff.get(w, set()) != want:
            problems.append(f"效果 {w}: {sorted(eff.get(w, set()))} != {sorted(want)}")

    # 数值修正
    for w in ["good"] + CONDITIONS:
        b, a, inf, mv = MODS[w]
        for fn, want in (("bombard-penalty", b), ("artillery-factor", a),
                         ("infantry-factor", inf), ("move-factor", mv)):
            got = nums.get((fn, w))
            if got is None or abs(float(got) - want) > 1e-9:
                problems.append(f"{fn} {w}: {got} != {want}")

    # 用 1D6 + 回合修正，把每个日期/回合/骰面的结果算一遍：
    # 必须恰好落到一个天气（0 点算良好）。
    for dname, _dlab in DATES:
        for tname, _tlab, up, down in TIMES:
            for _dname, die in DICE:
                total = die + up - down
                if total == 0:
                    got = "good"
                else:
                    hits = [w for w in ROLLED_WEATHERS
                            if ROLL[dname][w][0] <= total <= ROLL[dname][w][1]]
                    if len(hits) != 1:
                        problems.append(f"{dname}/{tname}/{die}+{up}-{down}={total} 命中 {hits}")
                        continue
                    got = hits[0]
                if got not in W_LABEL:
                    problems.append(f"{dname}/{tname} 结果 {got} 不在天气里")

    # 其余 init 原子：谓词声明/参数个数/对象
    for atom in prb.init:
        if not atom or atom[0] in ("weather-effect", "historical-weather"):
            continue
        head = atom[0]
        if head not in dom.all_preds:
            problems.append(f"init: 未声明谓词 {head}")
            continue
        if len(atom) - 1 != len(dom.all_preds[head]):
            problems.append(f"init: {head} 参数个数不对")
            continue
        for arg in atom[1:]:
            if arg not in objects and arg not in consts:
                problems.append(f"init: {head} 未声明 {arg}")

    # goal
    def check_goal(atom):
        if not isinstance(atom, list) or not atom:
            return
        head = atom[0]
        if head in KEYWORDS:
            for x in atom[1:]:
                if isinstance(x, list):
                    check_goal(x)
            return
        if head not in dom.all_preds:
            problems.append(f"goal: 未声明谓词 {head}")
            return
        if len(atom) - 1 != len(dom.all_preds[head]):
            problems.append(f"goal: {head} 参数个数不对")

    if prb.goal:
        check_goal(prb.goal)
    return problems


# ---------------------------------------------------------------- 还原表
def _md_table(headers, rows):
    out = ["| " + " | ".join(headers) + " |",
           "|" + "|".join(["---"] * len(headers)) + "|"]
    for row in rows:
        out.append("| " + " | ".join(row) + " |")
    return out


def _range_text(lo, hi):
    return f"{lo}" if lo == hi else f"{lo}-{hi}"


def _effect_cell(w, col):
    eff = set(EFFECTS[w])
    b, a, inf, mv = MODS[w]
    if col == "视线":
        return "相邻" if "los-adj" in eff else ""
    if col == "炮击":
        if "bombard-forbidden" in eff:
            return "禁止"
        return f"-{b} 掷骰点数修正" if b else ""
    if col == "架设浮桥":
        return "不能" if "pontoon-forbidden" in eff else ""
    if col == "构筑工事化阵地":
        return "不能" if "fortification-forbidden" in eff else ""
    if col == "冲锋掷骰":
        if "charge-forbidden" in eff:
            return "禁止"
        return "+1 掷骰点数修正" if "charge-plus-1" in eff else ""
    if col == "河流湖泊":
        return "冻结" if "river-frozen" in eff else ""
    if col == "战斗力下降":
        parts = []
        if a < 1:
            suffix = " 相邻" if w == "mud" else ""
            parts.append(f"炮兵 x{a:g}{suffix}")
        if inf < 1:
            parts.append(f"步兵 x{inf:g}")
        return "；".join(parts)
    if col == "移动消耗":
        return f"车辆和炮兵 x{mv:g}" if mv > 1 else ""
    if col == "Ar*/Dr*结果":
        return "近战" if "arstar-to-melee" in eff else ""
    return ""


def render_markdown() -> str:
    out = ["# 第 49 页天气表（从 PDDL 数据还原）", "",
           "> 由 `build_weather_tables.py` 从 `problem_napoleon_weather_tables.p49.pddl`",
           "> 读出，用来和规则书第 49 页逐格对照。", ""]

    out.append("## 天气判定表（掷骰点数）")
    rows = []
    for w in ROLLED_WEATHERS:
        rows.append([W_LABEL[w]] + [_range_text(*ROLL[d][w]) for d, _ in DATES])
    out += _md_table(["天气状况"] + [lab for _d, lab in DATES], rows)
    out.append("")
    out.append("回合修正：")
    out.append("")
    out += _md_table(["回合", "修正"],
                     [[lab, f"{up - down:+d}"] for _t, lab, up, down in TIMES])
    out.append("")
    out.append("修正后的结果为 0 = 良好。")
    out.append("")

    out.append("## 历史天气状况")
    rows = []
    for i, tname in enumerate(HISTORY_TIMES):
        tlab = next(lab for t, lab, _u, _d in TIMES if t == tname)
        rows.append([tlab] + [W_LABEL[HISTORY[d][i]] for d, _ in DATES])
    out += _md_table(["游戏回合"] + [lab for _d, lab in DATES], rows)
    out.append("")

    out.append("## 天气影响")
    rows = []
    for w in CONDITIONS:
        rows.append([W_LABEL[w]] + [_effect_cell(w, c) for c in EFFECT_COLS])
    out += _md_table(["天气状况"] + EFFECT_COLS, rows)
    out.append("")
    out.append("空格 = 无影响。")
    return "\n".join(out) + "\n"


def render_png():
    try:
        from PIL import Image, ImageDraw, ImageFont
    except Exception as exc:  # noqa: BLE001
        print(f"跳过 PNG：{exc}")
        return None
    font_path = None
    for cand in (r"C:\Windows\Fonts\msyh.ttc", r"C:\Windows\Fonts\simhei.ttf",
                 r"C:\Windows\Fonts\simsun.ttc"):
        if os.path.exists(cand):
            font_path = cand
            break
    if not font_path:
        print("跳过 PNG：找不到中文字体")
        return None
    font = ImageFont.truetype(font_path, 16)
    small = ImageFont.truetype(font_path, 13)
    tiny = ImageFont.truetype(font_path, 11)

    tables = []

    def add(title, headers, rows, widths, cell_h=30):
        tables.append((title, headers, rows, widths, cell_h))

    add("天气判定表（掷骰点数）", ["天气状况"] + [lab for _d, lab in DATES],
        [[W_LABEL[w]] + [_range_text(*ROLL[d][w]) for d, _ in DATES]
         for w in ROLLED_WEATHERS], [110, 105, 105, 105, 105])
    add("回合修正", ["回合", "修正"],
        [[lab, f"{up - down:+d}"] for _t, lab, up, down in TIMES], [120, 80])
    add("历史天气状况", ["游戏回合"] + [lab for _d, lab in DATES],
        [[next(lab for t, lab, _u, _d in TIMES if t == tname)] +
         [W_LABEL[HISTORY[d][i]] for d, _ in DATES]
         for i, tname in enumerate(HISTORY_TIMES)], [110, 105, 105, 105, 105])
    add("天气影响", ["天气状况"] + EFFECT_COLS,
        [[W_LABEL[w]] + [_effect_cell(w, c) for c in EFFECT_COLS] for w in CONDITIONS],
        [80, 60, 110, 85, 130, 110, 85, 200, 120, 100], 30)

    pad, gap = 26, 38
    table_h = [34 + (len(rows) + 1) * ch for _t, _h, rows, _w, ch in tables]
    widths = [sum(w) for _t, _h, _r, w, _c in tables]
    height = pad * 2 + sum(table_h) + gap * (len(tables) - 1)
    img = Image.new("RGB", (pad * 2 + max(widths), height), "white")
    draw = ImageDraw.Draw(img)
    y = pad
    for (title, headers, rows, ws, ch), th in zip(tables, table_h):
        draw.text((pad, y), title, font=font, fill=(150, 20, 20))
        y0 = y + 34
        for r in range(len(rows) + 1):
            x0 = pad
            for c, w in enumerate(ws):
                y1 = y0 + r * ch
                draw.rectangle([x0, y1, x0 + w, y1 + ch], outline=(90, 90, 90))
                text = headers[c] if r == 0 else rows[r - 1][c]
                if len(text) > 12 and c > 0:
                    f = tiny
                elif len(text) > 8 and c > 0:
                    f = small
                else:
                    f = font
                draw.text((x0 + 4, y1 + 6), text, font=f, fill=(0, 0, 0))
                x0 += w
        y += th + gap
    img.save(PNG)
    print(f"写出 {PNG}")
    return PNG


# ---------------------------------------------------------------- 主流程
def main():
    check_only = "--check" in sys.argv
    if not check_only:
        with open(PROBLEM, "w", encoding="utf-8", newline="\n") as f:
            f.write(emit_problem())
        print(f"写出 {PROBLEM}")

    dom = Domain(DOMAIN)
    prb = Problem(PROBLEM)
    problems = [f"domain: {p}" for p in check_domain(dom)]
    problems += [f"problem: {p}" for p in check_problem(dom, prb)]

    counts = {}
    for atom in prb.init:
        if atom:
            counts[atom[0]] = counts.get(atom[0], 0) + 1
    print("init 原子:", counts)

    if problems:
        print(f"\n发现 {len(problems)} 个问题：")
        for p in problems:
            print(" -", p)
        sys.exit(1)
    print("校验通过：域声明/参数/类型、判定表覆盖 1..8、历史天气、天气影响。")

    if not check_only:
        with open(MARKDOWN, "w", encoding="utf-8", newline="\n") as f:
            f.write(render_markdown())
        print(f"写出 {MARKDOWN}")
        render_png()


if __name__ == "__main__":
    main()
