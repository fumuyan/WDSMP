# 第 32 页战斗表（从 PDDL 数据还原）

> 由 `build_tables.py` 从 `problem_napoleon_combat_tables.p32.pddl` 读出，
> 用来和规则书第 32 页逐格对照。

## 炮击表（炮击战斗力）
| 掷骰点数 | 10+ | 8-9 | 6-7 | 4-5 | 2-3 | 1 | <1 |
|---|---|---|---|---|---|---|---|
| -1, 0 | • | • | • | • | • | • | • |
| 1 | • | • | • | • | • | • | • |
| 2 | S | S | S | • | • | • | • |
| 3 | Dr | Dr | Dr | S | • | • | • |
| 4 | 1R | Dr | Dr | Dr | S | • | • |
| 5 | 1R | 1R | Dr | Dr | Dr | S | • |
| 6 | 2R | 1R | 1R | 1R | Dr | Dr | • |
| 7+ | 2R | 2R | 2R | 1R | 1R | 1R | Dr |

## 战斗结果表（战斗力比 = 进攻方:防御方）
| 掷骰点数 | 1:5+ | 1:4 | 1:3 | 1:2 | 1:1.5 | 1:1 | 1.5:1 | 2:1 | 3:1 | 4:1 | 5:1 | 6+:1 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | Ar | Ar | Dr | Dr | Dr | Dr2 | Dr2 | Dr2 | Dr3 | De | De | De |
| 2 | Ar2 | Ar | Ar | Dr* | Dr* | Dr | Dr | Dr2 | Dr2 | Dr4 | De | De |
| 3 | Ae | Ar2 | Ar | Sk | Sk | Dr* | Dr | Dr | Dr2 | Dr3 | Dr3 | De |
| 4 | Ae | Ar3 | Ar2 | Ar* | Ar* | Sk | Dr* | Dr | Dr | Dr2 | Dr2 | Dr2 |
| 5 | Ae | Ae | Ar3 | Ar2 | Ar | Ar* | Sk | Sk | Dr | Dr | Ex | Ex |
| 6 | Ae | Ae | Ae | Ar3 | Ar2 | Ar2 | Ar* | Ar* | Sk | Ex | Ex | Ex |

## 冲锋战斗表（战斗力比 = 进攻方:防御方）
| 掷骰点数 | 1+:1 | 1:2 | 1:3 | 1:4 |
|---|---|---|---|---|
| 1 | OR | OR | OR | OR |
| 2 | OR | OR | OR | Pr1 |
| 3 | OR | Pr | Pr1 | Pr2 |
| 4 | Pr | Pr1 | Pr2 | Ae |
| 5 | Pr1 | Pr2 | Ae | Ae |
| 6, 7 | Pr2 | Ae | Ae | Ae |

## 近战战斗表（进攻方主动值）
| 防御方主动值 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|
| 1 | 1R | Dr | Dr | Dr2 | Dr2 | Dr3 | Dr3 |
| 2 | Ar | 1R | Dr | Dr | Dr2 | Dr2 | Dr3 |
| 3 | Ar | Ar | 1R | Dr | Dr | Dr2 | Dr2 |
| 4 | Ar2 | Ar | Ar | 1R | Dr | Dr | Dr2 |
| 5 | Ar2 | Ar2 | Ar | Ar | 1R | Dr | Dr |
| 6 | Ar3 | Ar2 | Ar2 | Ar | Ar | 1R | Dr |
| 7 | Ar3 | Ar3 | Ar2 | Ar2 | Ar | Ar | 1R |

合计 201 格（战斗结果表 72 + 炮击表 56 + 冲锋表 24 + 近战表 49）。
