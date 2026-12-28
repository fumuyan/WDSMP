# -*- coding: utf-8 -*-
"""《拿破仑的孤注一掷》第 32 页战斗表：生成 + 校验 PDDL 数据。

数据照抄规则书第 32 页的四张表：
  炮击表（7 列 × 8 行）、战斗结果表（12 列 × 6 行）、
  冲锋战斗表（4 列 × 6 行）、近战战斗表（7 × 7）。
第 31 页的说明在 domain_napoleon_combat_tables.pddl 里编码。

用法：
  python build_tables.py            生成 problem .pddl / tables_reconstructed.md / png
  python build_tables.py --check    只校验已生成的 .pddl（不写文件）
"""
from __future__ import annotations

import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
DOMAIN = os.path.join(HERE, "domain_napoleon_combat_tables.pddl")
PROBLEM = os.path.join(HERE, "problem_napoleon_combat_tables.p32.pddl")
MARKDOWN = os.path.join(HERE, "tables_reconstructed.md")
PNG = os.path.join(HERE, "tables_reconstructed.png")

# ---------------------------------------------------------------- 表数据
# 结果代号：照抄页面上的写法，落到 PDDL 时再换名（PDDL 名字不能带 *，也不能
# 用数字开头）。• 表示“无影响”。
RESULT_PDDL = {
    "•": "no-effect",
    "S": "S", "Dr": "Dr", "Dr2": "Dr2", "Dr3": "Dr3", "Dr4": "Dr4",
    "1R": "R1", "2R": "R2", "Ae": "Ae", "De": "De", "Ex": "Ex", "Sk": "Sk",
    "Ar": "Ar", "Ar2": "Ar2", "Ar3": "Ar3", "Ar*": "ArStar", "Dr*": "DrStar",
    "OR": "OR", "Pr": "Pr", "Pr1": "Pr1", "Pr2": "Pr2",
}
PDDL_RESULT = {v: k for k, v in RESULT_PDDL.items()}

# 炮击表：列 = 炮击战斗力，行 = 掷骰点数（-1,0 合并一行；7+ 一行）
GUN_COLS = [
    ("gun-10p", "10+"), ("gun-8-9", "8-9"), ("gun-6-7", "6-7"),
    ("gun-4-5", "4-5"), ("gun-2-3", "2-3"), ("gun-1", "1"),
    ("gun-lt1", "<1"),
]
GUN_ROWS = [
    ("grow-le0", "-1, 0"), ("grow-1", "1"), ("grow-2", "2"),
    ("grow-3", "3"), ("grow-4", "4"), ("grow-5", "5"),
    ("grow-6", "6"), ("grow-7p", "7+"),
]
# 炮击表列的两端（含）。10+ 的上限用 999 表示“无上限”；<1 取 0（取整后非负）。
GUN_RANGES = {
    "gun-10p": (10, 999), "gun-8-9": (8, 9), "gun-6-7": (6, 7),
    "gun-4-5": (4, 5), "gun-2-3": (2, 3), "gun-1": (1, 1), "gun-lt1": (0, 0),
}
BOMB = {
    "grow-le0": ["•", "•", "•", "•", "•", "•", "•"],
    "grow-1":   ["•", "•", "•", "•", "•", "•", "•"],
    "grow-2":   ["S", "S", "S", "•", "•", "•", "•"],
    "grow-3":   ["Dr", "Dr", "Dr", "S", "•", "•", "•"],
    "grow-4":   ["1R", "Dr", "Dr", "Dr", "S", "•", "•"],
    "grow-5":   ["1R", "1R", "Dr", "Dr", "Dr", "S", "•"],
    "grow-6":   ["2R", "1R", "1R", "1R", "Dr", "Dr", "•"],
    "grow-7p":  ["2R", "2R", "2R", "1R", "1R", "1R", "Dr"],
}

# 战斗结果表：列 = 战斗力比（进攻方:防御方），行 = 骰点
CRT_COLS = [
    ("col-1-5p", "1:5+"), ("col-1-4", "1:4"), ("col-1-3", "1:3"),
    ("col-1-2", "1:2"), ("col-1-1p5", "1:1.5"), ("col-1-1", "1:1"),
    ("col-1p5-1", "1.5:1"), ("col-2-1", "2:1"), ("col-3-1", "3:1"),
    ("col-4-1", "4:1"), ("col-5-1", "5:1"), ("col-6p-1", "6+:1"),
]
CRT = {
    "die1": ["Ar", "Ar", "Dr", "Dr", "Dr", "Dr2", "Dr2", "Dr2", "Dr3", "De", "De", "De"],
    "die2": ["Ar2", "Ar", "Ar", "Dr*", "Dr*", "Dr", "Dr", "Dr2", "Dr2", "Dr4", "De", "De"],
    "die3": ["Ae", "Ar2", "Ar", "Sk", "Sk", "Dr*", "Dr", "Dr", "Dr2", "Dr3", "Dr3", "De"],
    "die4": ["Ae", "Ar3", "Ar2", "Ar*", "Ar*", "Sk", "Dr*", "Dr", "Dr", "Dr2", "Dr2", "Dr2"],
    "die5": ["Ae", "Ae", "Ar3", "Ar2", "Ar", "Ar*", "Sk", "Sk", "Dr", "Dr", "Ex", "Ex"],
    "die6": ["Ae", "Ae", "Ae", "Ar3", "Ar2", "Ar2", "Ar*", "Ar*", "Sk", "Ex", "Ex", "Ex"],
}

# 冲锋战斗表：列 = 战斗力比（进攻方:防御方），行 = 骰点（6、7 合并）
CHARGE_COLS = [
    ("chg-1p1", "1+:1"), ("chg-1-2", "1:2"),
    ("chg-1-3", "1:3"), ("chg-1-4", "1:4"),
]
CHARGE_ROWS = [
    ("crow-1", "1"), ("crow-2", "2"), ("crow-3", "3"),
    ("crow-4", "4"), ("crow-5", "5"), ("crow-6p", "6, 7"),
]
CHARGE = {
    "crow-1": ["OR", "OR", "OR", "OR"],
    "crow-2": ["OR", "OR", "OR", "Pr1"],
    "crow-3": ["OR", "Pr", "Pr1", "Pr2"],
    "crow-4": ["Pr", "Pr1", "Pr2", "Ae"],
    "crow-5": ["Pr1", "Pr2", "Ae", "Ae"],
    "crow-6p": ["Pr2", "Ae", "Ae", "Ae"],
}

# 近战战斗表：行 = 防御方主动值，列 = 进攻方主动值，1..7
MELEE_ROWS = [
    ("av1", "1"), ("av2", "2"), ("av3", "3"), ("av4", "4"),
    ("av5", "5"), ("av6", "6"), ("av7", "7"),
]
MELEE = {
    "av1": ["1R", "Dr", "Dr", "Dr2", "Dr2", "Dr3", "Dr3"],
    "av2": ["Ar", "1R", "Dr", "Dr", "Dr2", "Dr2", "Dr3"],
    "av3": ["Ar", "Ar", "1R", "Dr", "Dr", "Dr2", "Dr2"],
    "av4": ["Ar2", "Ar", "Ar", "1R", "Dr", "Dr", "Dr2"],
    "av5": ["Ar2", "Ar2", "Ar", "Ar", "1R", "Dr", "Dr"],
    "av6": ["Ar3", "Ar2", "Ar2", "Ar", "Ar", "1R", "Dr"],
    "av7": ["Ar3", "Ar3", "Ar2", "Ar2", "Ar", "Ar", "1R"],
}

COL_LABEL = {c: lab for c, lab in CRT_COLS + GUN_COLS + CHARGE_COLS}


# ---------------------------------------------------------------- 生成 PDDL
def _emit_objects() -> list[str]:
    out = ["  (:objects", "    french allies - side", "    h0 h1 h2 - hex",
           "    inf1 art1 def1 def2 - unit", ""]

    out.append("    ; 战斗结果表 12 列（战斗力比 = 进攻方:防御方，从左到右）")
    out.append("    ;   1:5+ 1:4 1:3 1:2 1:1.5 1:1 1.5:1 2:1 3:1 4:1 5:1 6+:1")
    out.append("    col-1-5p col-1-4 col-1-3 col-1-2 col-1-1p5 col-1-1")
    out.append("    col-1p5-1 col-2-1 col-3-1 col-4-1 col-5-1 col-6p-1 - ratio-column")
    out.append("")

    out.append("    ; 战斗结果表的骰点")
    out.append("    die1 die2 die3 die4 die5 die6 - die-roll")
    out.append("")

    out.append("    ; 炮击表 7 列（炮击战斗力）：10+ 8-9 6-7 4-5 2-3 1 <1")
    out.append("    gun-10p gun-8-9 gun-6-7 gun-4-5 gun-2-3 gun-1 gun-lt1 - gun-column")
    out.append("")

    out.append("    ; 炮击表 8 行（掷骰点数；-1,0 与 7+ 各占一行）")
    out.append("    grow-le0 grow-1 grow-2 grow-3 grow-4 grow-5 grow-6 grow-7p - gun-row")
    out.append("")

    out.append("    ; 冲锋战斗表 4 列（战斗力比）：1+:1 1:2 1:3 1:4")
    out.append("    chg-1p1 chg-1-2 chg-1-3 chg-1-4 - charge-column")
    out.append("")

    out.append("    ; 冲锋战斗表 6 行（掷骰点数；6,7 合并一行）")
    out.append("    crow-1 crow-2 crow-3 crow-4 crow-5 crow-6p - charge-row")
    out.append("")

    out.append("    ; 近战战斗表 7 × 7 的主动值（1..7）")
    out.append("    av1 av2 av3 av4 av5 av6 av7 - av")
    out.append("  )")
    return out


def _fact(pred: str, *args: str) -> str:
    return f"    ({pred} {' '.join(args)})"


def _emit_init() -> list[str]:
    out = ["  (:init"]

    # ---- 列的顺序 ----
    out.append("    ; ---- 战斗力比的列顺序：列移 = 在列上走格 ----")
    for i in range(len(CRT_COLS) - 1):
        out.append(_fact("right-of", CRT_COLS[i][0], CRT_COLS[i + 1][0]))
    for i in range(1, len(CRT_COLS)):
        out.append(_fact("left-of", CRT_COLS[i][0], CRT_COLS[i - 1][0]))
    out.append("    ; 3:1 列：近战查表时进攻方 +1（p.31 近战“修正”）")
    out.append(_fact("is-three-to-one-column", "col-3-1"))
    out.append("")

    # ---- 炮击表列的两端 ----
    out.append("    ; ---- 炮击表列的两端（含；10+ 的上限 999 = 无上限） ----")
    for cname, _clab in GUN_COLS:
        lo, hi = GUN_RANGES[cname]
        out.append(f"    (= (gun-column-min {cname}) {lo})")
        out.append(f"    (= (gun-column-max {cname}) {hi})")
    out.append("")

    # ---- av 数值 ----
    out.append("    ; ---- 近战表的主动值对象 → 数值 ----")
    for i, (name, _lab) in enumerate(MELEE_ROWS, start=1):
        out.append(f"    (= (av-value {name}) {i})")
    out.append("")

    # ---- 战斗结果表 ----
    out.append("    ; ---- 战斗结果表（12 列 × 6 行 = 72 格） ----")
    die_rows = [("die1", "1"), ("die2", "2"), ("die3", "3"),
                ("die4", "4"), ("die5", "5"), ("die6", "6")]
    for ci, (cname, clab) in enumerate(CRT_COLS):
        out.append(f"    ; 列 {clab}")
        for rname, _rlab in die_rows:
            out.append(_fact("crt", cname, rname, RESULT_PDDL[CRT[rname][ci]]))
    out.append("")

    # ---- 炮击表 ----
    out.append("    ; ---- 炮击表（7 列 × 8 行 = 56 格） ----")
    for rname, rlab in GUN_ROWS:
        out.append(f"    ; 行 {rlab}")
        for i, (cname, _clab) in enumerate(GUN_COLS):
            out.append(_fact("bomb-table", cname, rname, RESULT_PDDL[BOMB[rname][i]]))
    out.append("")

    # ---- 冲锋表 ----
    out.append("    ; ---- 冲锋战斗表（4 列 × 6 行 = 24 格） ----")
    for rname, rlab in CHARGE_ROWS:
        out.append(f"    ; 行 {rlab}")
        for i, (cname, _clab) in enumerate(CHARGE_COLS):
            out.append(_fact("charge-table", cname, rname, RESULT_PDDL[CHARGE[rname][i]]))
    out.append("")

    # ---- 近战表 ----
    out.append("    ; ---- 近战战斗表（7 × 7 = 49 格） ----")
    for rname, rlab in MELEE_ROWS:
        out.append(f"    ; 防御方主动值 {rlab}")
        for i, (aname, _alab) in enumerate(MELEE_ROWS):
            out.append(_fact("melee", aname, rname, RESULT_PDDL[MELEE[rname][i]]))
    out.append("")

    # ---- 演示局面 ----
    out.extend([
        "    ; ---- 演示局面（见文件头注释） ----",
        "    (side-of inf1 french) (side-of art1 french)",
        "    (side-of def1 allies) (side-of def2 allies)",
        "    (at inf1 h0) (at art1 h0) (at def1 h1) (at def2 h2)",
        "    (enemy french allies) (enemy allies french)",
        "    (enemy-occupied h1) (enemy-occupied h2)",
        "    (adjacent h0 h1) (adjacent h1 h0)",
        "    (adjacent h1 h2) (adjacent h2 h1)",
        "    (infantry inf1) (artillery art1)",
        "    (infantry def1) (artillery def2)",
        "",
        "    ; 第一场：inf1 攻 def1，2:1 列，骰 1 -> Dr2",
        "    (engaged inf1 def1)",
        "    (attack-column inf1 def1 col-2-1)",
        "    (leading inf1 inf1) (leading def1 def1)",
        "    (= (strength inf1) 4) (= (strength def1) 2)",
        "    (= (active-value inf1) 4) (= (active-value def1) 2)",
        "    (= (melee-av inf1) 4) (= (melee-av def1) 2)",
        "",
        "    ; 第二场：art1 炮击 def2，炮击战斗力 10 -> 10+ 列，行 4 -> 1R",
        "    (= (gun-strength art1) 10)",
        "    (= (losses def2) 0)",
        "  )",
    ])
    return out


def emit_problem() -> str:
    header = [
        "; ============================================================",
        "; 《拿破仑的孤注一掷》第 32 页战斗表 —— 数据 + 演示问题",
        "; 由 build_tables.py 生成（python build_tables.py），不要手改。",
        ";",
        "; 四张表：战斗结果表 12×6、炮击表 7×8、冲锋战斗表 4×6、",
        "; 近战战斗表 7×7，共 201 格；每格一条静态谓词，详见 README.md。",
        ";",
        "; 演示：",
        ";   inf1 在 h0 进攻 h1 的 def1：2:1 列、骰 1 -> Dr2（防御方退 2 格）；",
        ";   art1 在 h0 炮击 h2 的 def2：炮击战斗力 10 -> 10+ 列、行 4 -> 1R",
        ";   （目标减损 1 级）。",
        ";",
        "; 一条 4 步解（人工核对用）：",
        ";   resolve-crt(inf1 def1 col-2-1 die1 Dr2)",
        ";   apply-result(inf1 def1 Dr2)",
        ";   select-gun-column(art1 gun-10p)",
        ";   resolve-bombard(art1 h0 def2 h2 gun-10p grow-4 R1)",
        "; ============================================================",
        "(define (problem napoleon-combat-tables-demo)",
        "  (:domain napoleon-combat-tables)",
    ]
    goal = [
        "  (:goal (and",
        "    (combat-result inf1 def1 Dr2)",
        "    (retreat-pending def1)",
        "    (= (retreat-distance def1) 2)",
        "    (= (losses def2) 1)",
        "  ))",
        ")",
    ]
    return "\n".join(header + _emit_objects() + _emit_init() + goal) + "\n"


# ---------------------------------------------------------------- 解析 & 校验
KEYWORDS = {
    "and", "or", "not", "when", "forall", "exists", "imply",
    "=", "<", ">", "<=", ">=", "+", "-", "*", "/",
    "assign", "increase", "decrease", "probabilistic",
}


def parse_sexpr(text: str):
    """去注释后解析成嵌套 list。"""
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
    """['a','b','-','type','c','-','type2'] -> [('a','type'),('b','type'),('c','type2')]"""
    out = []
    pending = []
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


class Domain:
    def __init__(self, path):
        tree = parse_sexpr(open(path, encoding="utf-8").read())
        self.name = tree[1][1]
        self.types = {}       # type -> parent
        self.constants = []   # (name, type)
        self.preds = {}       # name -> [param types]
        self.funcs = {}       # name -> [param types]
        self.actions = []     # (name, {var: type}, precondition, effect, params order)
        self.derived = []     # (name, [param types], body)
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
                self.derived.append((pred[0], [params[n] for n in _ordered_names(pred[1:])],
                                     sec[2], params))
            elif head == ":action":
                name = sec[1]
                params = {}
                order = []
                pre = eff = None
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

        # 派生谓词也参与“已声明谓词”检查
        self.derived_preds = {d[0]: d[1] for d in self.derived}
        self.all_preds = dict(self.preds)
        self.all_preds.update(self.derived_preds)

    def is_subtype(self, typ, expected):
        while typ is not None:
            if typ == expected:
                return True
            typ = self.types.get(typ)
        return False


def _ordered_names(typed_items):
    """_typed_list 之后仍要保留声明顺序：直接重扫。"""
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


class Problem:
    def __init__(self, path):
        tree = parse_sexpr(open(path, encoding="utf-8").read())
        self.name = tree[1][1]
        self.objects = []
        self.init = []       # atoms (non-numeric)
        self.numeric = []    # (= (f args) value)
        self.goal = []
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
    """遍历前提/效果/目标，回调每个谓词原子（不含函数项）。"""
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
    elif head == "probabilistic":
        i = 1
        while i < len(node):
            _walk_atoms(node[i], on_atom, scope)
            i += 2
    else:
        on_atom(node, scope)


def check_domain(dom: Domain):
    problems = []
    consts = dict(dom.constants)

    def check_atom(atom, scope, numeric=False, where=""):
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
                check_term(arg, scope, where) if isinstance(arg, list) else None
        else:
            check_atom(term, scope, where=where)

    for name, params, pre, eff, order in dom.actions:
        scope = dict(params)
        if pre is None or eff is None:
            problems.append(f"动作 {name}: 缺 precondition/effect")
            continue
        _walk_atoms(pre, lambda a, s: check_atom(a, s, where=f"动作 {name} 前提"), scope)
        _walk_atoms(eff, lambda a, s: check_atom(a, s, where=f"动作 {name} 效果"), scope)

    for name, ptypes, body, params in dom.derived:
        scope = dict(params)
        _walk_atoms(body, lambda a, s: check_atom(a, s, where=f"派生 {name}"), scope)

    return problems


def check_problem(dom: Domain, prb: Problem):
    problems = []
    objects = dict(prb.objects)
    consts = dict(dom.constants)

    # 对象类型都要在域里声明
    for name, typ in prb.objects:
        if typ != "object" and typ not in dom.types:
            problems.append(f":objects {name} 的类型 {typ} 未在域中声明")

    # 表对象齐全
    need = {"crt": CRT_COLS, "gun": GUN_COLS, "charge": CHARGE_COLS}
    for kind, cols in need.items():
        for name, _lab in cols:
            if name not in objects:
                problems.append(f":objects 缺少 {name}")
    for name, _lab in GUN_ROWS + CHARGE_ROWS + MELEE_ROWS:
        if name not in objects:
            problems.append(f":objects 缺少 {name}")

    # 表事实：数量、重复、覆盖、结果名、参数类型
    table_args = {
        "crt": ("ratio-column", "die-roll"),
        "bomb-table": ("gun-column", "gun-row"),
        "charge-table": ("charge-column", "charge-row"),
        "melee": ("av", "av"),
    }
    expected = {
        "crt": {(c, r) for c, _ in CRT_COLS for r, _ in [("die%d" % i, None) for i in range(1, 7)]},
        "bomb-table": {(c, r) for c, _ in GUN_COLS for r, _ in GUN_ROWS},
        "charge-table": {(c, r) for c, _ in CHARGE_COLS for r, _ in CHARGE_ROWS},
        "melee": {(a, d) for a, _ in MELEE_ROWS for d, _ in MELEE_ROWS},
    }
    seen = {k: {} for k in expected}
    for atom in prb.init:
        if not atom:
            continue
        head = atom[0]
        if head not in expected:
            continue
        args = atom[1:]
        if len(args) != 3:
            problems.append(f"{head} 参数个数 {len(args)} != 3")
            continue
        key = tuple(args[:2])
        if key in seen[head]:
            problems.append(f"{head} 重复格 {key}")
        seen[head][key] = args[2]
        if args[2] not in PDDL_RESULT:
            problems.append(f"{head} 未知结果 {args[2]}")
        for obj, want_t in zip(args[:2], table_args[head]):
            if obj not in objects:
                problems.append(f"{head} 用了未声明对象 {obj}")
            elif not dom.is_subtype(objects[obj], want_t):
                problems.append(f"{head} 参数 {obj}:{objects[obj]} 不是 {want_t}")

    for head, want in expected.items():
        got = set(seen[head])
        if got != want:
            problems.append(f"{head}: 缺 {sorted(want - got)[:6]} 多 {sorted(got - want)[:6]}")

    # 与源矩阵逐格比对
    mismatches = []
    for rname, _rlab in GUN_ROWS:
        for i, (cname, _clab) in enumerate(GUN_COLS):
            got = seen["bomb-table"].get((cname, rname))
            if got != RESULT_PDDL[BOMB[rname][i]]:
                mismatches.append(f"bomb {cname}/{rname}: {got} != {BOMB[rname][i]}")
    for rname in CRT:
        for i, (cname, _clab) in enumerate(CRT_COLS):
            got = seen["crt"].get((cname, rname))
            if got != RESULT_PDDL[CRT[rname][i]]:
                mismatches.append(f"crt {cname}/{rname}: {got} != {CRT[rname][i]}")
    for rname in CHARGE:
        for i, (cname, _clab) in enumerate(CHARGE_COLS):
            got = seen["charge-table"].get((cname, rname))
            if got != RESULT_PDDL[CHARGE[rname][i]]:
                mismatches.append(f"charge {cname}/{rname}: {got} != {CHARGE[rname][i]}")
    for rname in MELEE:
        for i, (aname, _alab) in enumerate(MELEE_ROWS):
            got = seen["melee"].get((aname, rname))
            if got != RESULT_PDDL[MELEE[rname][i]]:
                mismatches.append(f"melee {aname}/{rname}: {got} != {MELEE[rname][i]}")
    problems.extend(mismatches)

    # 结构不变量（独立于源矩阵的“表形”检查）
    for rname in ("grow-le0", "grow-1"):
        for cname, _ in GUN_COLS:
            if seen["bomb-table"].get((cname, rname)) != "no-effect":
                problems.append(f"炮击表 {rname} 行应全是 •")
    for i, (aname, _) in enumerate(MELEE_ROWS):
        if seen["melee"].get((aname, MELEE_ROWS[i][0])) != "R1":
            problems.append(f"近战表对角 {aname}/{aname} 应为 1R")
    for i, (aname, _) in enumerate(MELEE_ROWS):
        for j, (dname, _) in enumerate(MELEE_ROWS):
            res = PDDL_RESULT.get(seen["melee"].get((aname, dname)), "")
            # 进攻方主动值高 -> 防御方退（Dr 系）；低 -> 进攻方退（Ar 系）
            if i > j and not res.startswith("Dr"):
                problems.append(f"近战表进攻方更强 {aname}/{dname} 应为 Dr*")
            if i < j and not res.startswith("Ar"):
                problems.append(f"近战表防御方更强 {aname}/{dname} 应为 Ar*")

    # init 其余原子的谓词/参数个数检查
    for atom in prb.init:
        if not atom or atom[0] in expected:
            continue
        head = atom[0]
        if head not in dom.preds:
            problems.append(f"init: 未声明谓词 {head}")
            continue
        if len(atom) - 1 != len(dom.preds[head]):
            problems.append(f"init: {head} 参数个数不对")
            continue
        for arg in atom[1:]:
            if arg not in objects and arg not in consts:
                problems.append(f"init: {head} 对象 {arg} 未声明")
    for atom in prb.numeric:
        fn = atom[1]
        if fn[0] not in dom.funcs:
            problems.append(f"init: 未声明函数 {fn[0]}")
            continue
        for arg in fn[1:]:
            if arg not in objects:
                problems.append(f"init: {fn[0]} 对象 {arg} 未声明")

    # goal 原子
    for atom in [prb.goal] if prb.goal else []:
        _walk_atoms(atom, lambda a, s: _check_problem_atom(a, dom, objects, consts, problems),
                    {})
    return problems


def _check_problem_atom(atom, dom, objects, consts, problems):
    if not isinstance(atom, list) or not atom:
        return
    head = atom[0]
    if head in KEYWORDS:
        for x in atom[1:]:
            if isinstance(x, list):
                _check_problem_atom(x, dom, objects, consts, problems)
        return
    if head in dom.funcs:
        for x in atom[1:]:
            if isinstance(x, list):
                _check_problem_atom(x, dom, objects, consts, problems)
        return
    if head not in dom.all_preds:
        problems.append(f"goal: 未声明谓词 {head}")
        return
    if len(atom) - 1 != len(dom.all_preds[head]):
        problems.append(f"goal: {head} 参数个数不对")
        return
    for arg in atom[1:]:
        if arg.startswith("?"):
            problems.append(f"goal: {head} 出现自由变量 {arg}")
        elif arg not in objects and arg not in consts:
            problems.append(f"goal: {head} 对象 {arg} 未声明")


# ---------------------------------------------------------------- 还原成人读的表
def _md_table(headers, rows):
    out = ["| " + " | ".join(headers) + " |",
           "|" + "|".join(["---"] * len(headers)) + "|"]
    for row in rows:
        out.append("| " + " | ".join(row) + " |")
    return out


def render_markdown(prb: Problem) -> str:
    cells = {k: {} for k in ("crt", "bomb-table", "charge-table", "melee")}
    for atom in prb.init:
        if atom and atom[0] in cells:
            cells[atom[0]][(atom[1], atom[2])] = PDDL_RESULT.get(atom[3], atom[3])

    out = ["# 第 32 页战斗表（从 PDDL 数据还原）", "",
           "> 由 `build_tables.py` 从 `problem_napoleon_combat_tables.p32.pddl` 读出，",
           "> 用来和规则书第 32 页逐格对照。", ""]

    out.append("## 炮击表（炮击战斗力）")
    rows = [[lab] + [cells["bomb-table"][(c, r)] for c, _ in GUN_COLS]
            for r, lab in GUN_ROWS]
    out += _md_table(["掷骰点数"] + [lab for _c, lab in GUN_COLS], rows)
    out.append("")

    out.append("## 战斗结果表（战斗力比 = 进攻方:防御方）")
    rows = [[lab] + [cells["crt"][(c, r)] for c, _ in CRT_COLS]
            for r, lab in (("die1", "1"), ("die2", "2"), ("die3", "3"),
                           ("die4", "4"), ("die5", "5"), ("die6", "6"))]
    out += _md_table(["掷骰点数"] + [lab for _c, lab in CRT_COLS], rows)
    out.append("")

    out.append("## 冲锋战斗表（战斗力比 = 进攻方:防御方）")
    rows = [[lab] + [cells["charge-table"][(c, r)] for c, _ in CHARGE_COLS]
            for r, lab in CHARGE_ROWS]
    out += _md_table(["掷骰点数"] + [lab for _c, lab in CHARGE_COLS], rows)
    out.append("")

    out.append("## 近战战斗表（进攻方主动值）")
    rows = [[lab] + [cells["melee"][(a, r)] for a, _ in MELEE_ROWS]
            for r, lab in MELEE_ROWS]
    out += _md_table(["防御方主动值"] + [lab for _a, lab in MELEE_ROWS], rows)
    out.append("")
    out.append(f"合计 {sum(len(v) for v in cells.values())} 格"
               "（战斗结果表 72 + 炮击表 56 + 冲锋表 24 + 近战表 49）。")
    return "\n".join(out) + "\n"


def render_png(prb: Problem):
    try:
        from PIL import Image, ImageDraw, ImageFont
    except Exception as exc:  # noqa: BLE001
        print(f"跳过 PNG：{exc}")
        return None
    font = None
    font_path = None
    for cand in (r"C:\Windows\Fonts\msyh.ttc", r"C:\Windows\Fonts\simhei.ttf",
                 r"C:\Windows\Fonts\simsun.ttc"):
        if os.path.exists(cand):
            font_path = cand
            font = ImageFont.truetype(cand, 16)
            break
    if font is None:
        print("跳过 PNG：找不到中文字体")
        return None

    cells = {k: {} for k in ("crt", "bomb-table", "charge-table", "melee")}
    for atom in prb.init:
        if atom and atom[0] in cells:
            cells[atom[0]][(atom[1], atom[2])] = PDDL_RESULT.get(atom[3], atom[3])

    tables = []

    def add(title, headers, rows, cell_w=58, cell_h=30, first_w=112):
        tables.append((title, headers, rows, cell_w, cell_h, first_w))

    add("炮击表（炮击战斗力）", ["掷骰点数"] + [lab for _c, lab in GUN_COLS],
        [[lab] + [cells["bomb-table"][(c, r)] for c, _ in GUN_COLS]
         for r, lab in GUN_ROWS], 66, 30)
    add("战斗结果表（战斗力比 = 进攻方:防御方）",
        ["掷骰点数"] + [lab for _c, lab in CRT_COLS],
        [[lab] + [cells["crt"][(c, r)] for c, _ in CRT_COLS]
         for r, lab in (("die1", "1"), ("die2", "2"), ("die3", "3"),
                        ("die4", "4"), ("die5", "5"), ("die6", "6"))], 58, 28)
    add("冲锋战斗表（进攻方:防御方）",
        ["掷骰点数"] + [lab for _c, lab in CHARGE_COLS],
        [[lab] + [cells["charge-table"][(c, r)] for c, _ in CHARGE_COLS]
         for r, lab in CHARGE_ROWS], 80, 30)
    add("近战战斗表（进攻方主动值）",
        ["防御方\\进攻方"] + [lab for _a, lab in MELEE_ROWS],
        [[lab] + [cells["melee"][(a, r)] for a, _ in MELEE_ROWS]
         for r, lab in MELEE_ROWS], 62, 30, 126)

    pad, gap = 26, 38
    table_h = []
    for title, headers, rows, cw, ch, fw in tables:
        table_h.append(34 + (len(rows) + 1) * ch)
    width = pad * 2 + max(t[5] + (len(t[1]) - 1) * t[3] for t in tables)
    height = pad * 2 + sum(table_h) + gap * (len(tables) - 1)

    img = Image.new("RGB", (width, height), "white")
    draw = ImageDraw.Draw(img)
    small = ImageFont.truetype(font_path, 13)
    y = pad
    for (title, headers, rows, cw, ch, fw), th in zip(tables, table_h):
        draw.text((pad, y), title, font=font, fill=(150, 20, 20))
        y0 = y + 34
        ncol = len(headers)
        for r in range(len(rows) + 1):
            x0 = pad
            for c in range(ncol):
                w = fw if c == 0 else cw
                y1 = y0 + r * ch
                draw.rectangle([x0, y1, x0 + w, y1 + ch], outline=(90, 90, 90))
                text = headers[c] if r == 0 else rows[r - 1][c]
                f = small if (r == 0 and c == 0) else font
                draw.text((x0 + 5, y1 + 6), text, font=f, fill=(0, 0, 0))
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
    problems = []
    problems += [f"domain: {p}" for p in check_domain(dom)]
    problems += [f"problem: {p}" for p in check_problem(dom, prb)]

    counts = {k: 0 for k in ("crt", "bomb-table", "charge-table", "melee")}
    for atom in prb.init:
        if atom and atom[0] in counts:
            counts[atom[0]] += 1
    print("格数:", {k: v for k, v in counts.items()}, "合计", sum(counts.values()))

    if problems:
        print(f"\n发现 {len(problems)} 个问题：")
        for p in problems:
            print(" -", p)
        sys.exit(1)
    print("校验通过：域声明/参数/类型、问题对象、四张表逐格与源数据一致。")

    if not check_only:
        with open(MARKDOWN, "w", encoding="utf-8", newline="\n") as f:
            f.write(render_markdown(prb))
        print(f"写出 {MARKDOWN}")
        render_png(prb)


if __name__ == "__main__":
    main()
