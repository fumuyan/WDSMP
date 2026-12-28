# 《孤注一掷》PDDL 工程结构

基准：domain/03-合并域总览/domain.pddl（规则 3–24，39 个 :action；含 33 个 :derived）。
2026-12-12 按术语表核对补入 `force-of`、`surrounded` 等派生与 `retreat-no-path`，并修了 `reorganize` 的军官/统帅口径。

## domain/

- 01-按track裁方言/
  - classical/domain.pddl：经典 track，33 个动作；无 probabilistic、无 :constraints。
  - probabilistic/domain.pddl：概率 track，39 个动作；保留 probabilistic，无 :constraints。
  - htn/README.md：HTN 说明；基准不含 2.0 规则链的 HDDL。
- 02-按章模块/
  - 22 个自包含章模块，文件名带章号：3-stacking.pddl … 24-cards.pddl。
  - **本目录就是唯一权威**（2026-12-14 起）：不再有 `pddl/` 基准目录，也不再从别处切出。
- 03-合并域总览/
  - domain.pddl：3–24 合并域（39 个动作）。

## 文档与数据

- [术语表.md](术语表.md)：28–29 页 47 条术语 ↔ 规则号 ↔ PDDL 符号 ↔ 落地状态；附术语表与正文的六处不一致。
- [数据/](数据/README.md)：规则集和卡牌之外的数据层——战斗结果表、近战表、炮击表、冲锋表、天气表、地形表，以及单位/OOB 字段。PDDL 里的 `crt`、`melee`、`bomb-table`、`charge-table`、`weather-effect`、`terrain-cost` 都从这里填。
- [卡牌/](卡牌/README.md)：100 张卡与 31 套卡域。

## problem/

- problem.pddl：3–24 演示问题（cu1 从 h0 移动到 h1）。

## 同步关系（2026-12-14 起已废止）

- 以前这里写着"`domain/03-合并域总览/domain.pddl` 与 `pddl/domain.pddl` 必须逐字节一致"、
  "由 `pddl/build_structure.py` 切出"——**`pddl/` 目录在 git 全历史里从未存在**，
  这类"第二真值"引用只会让人反复去核一个不存在的东西，已全部删除。
- 现在的唯一权威：本目录下的 `domain/02-按章模块/`（22 章 + 合并域口径）
  与 `domain/03-合并域总览/domain.pddl`（39 动作）。改规则 = 直接改这里。
- 读取侧的口径见仓库 `xuance/corpus.py`（语料根目录的唯一入口）。

## 战斗表/

- [战斗表/](战斗表/README.md)：规则书 31–32 页（战斗表说明 + 战斗结果表/炮击表/冲锋表/近战表）的 PDDL 转写：域 + 201 格表数据问题文件 + `build_tables.py` 校验 + 还原表。
- 表和 `数据/表/` 的 CSV 已逐格交叉核对（201/201 一致）；`Ar*/Dr*` 的 PDDL 常量名与 `数据/表/结果映射.csv` 一致（`ArStar`/`DrStar`）。
