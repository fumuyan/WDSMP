# 《孤注一掷》PDDL 工程结构

> 自然语言规则悬置项与 PDDL 方言天花板见 [NOTICE.md](NOTICE.md)。
>
> 口径：建设方案/工程说明文档统一使用“规则、行动方、控制层、运行循环”等术语；兵棋规则原文中的角色与流程术语只保留在规则材料中。

规则根目录：`WDSMP_Napolean_Last_Gamble_V1.0.0/`。测试项目下所有规则相关文件已收拢到本目录；`domain/chapter/` 是规则源，`domain/track/` 是生成轨道。

**闭环契约已冻结**：`DIALECT-CLOSURE-CONTRACT.md`（v1.1，23 章 × 10 方言 = 230 格全部 required，无 optional）。
规则源阶段（t1–t7）已完成：23 个分章 × 10 方言 = 230 格全部有带该方言标签的规则块；其中 166 格只有代码块，64 格同时带有 `[不可落域]` 天花板标记，缺失 **0** 格。
`domain/03-合并域总览/` 已删除，不再手工维护合并域；规则源改为 `domain/chapter/*.rules.md`。23 个分章均已覆盖经典、数值、派生、约束、HDDL、PPDDL、RDDL、MA-PDDL、E-PDDL、PDDL+ 十个方言标签。
旧 `.pddl` 已移入 `domain/chapter/_legacy_pddl/` 对照，不再作为最终规则源。

## domain/

- track/
  - 已由 `tools/gen_tracks.py` 生成 10 轨 × 23 章 = 230 个文件；每个 track 使用独立扩展名（见下）。旧 `classical/domain.pddl`、`probabilistic/domain.pddl`、`htn/README.md` 已归档到 `_legacy_pre_rebuild/`，仅作参照。
  - 10 条轨道与后缀：classical `.pddl`、numeric `.pddl21`、derived `.pddl22`、constraints `.pddl3`、ppddl `.ppddl`、rddl `.rddl`、hddl `.hddl`、ma-pddl `.ma-pddl`、epddl `.epddl`、pddl-plus `.pddl+`（profile 与目录见 `DIALECT-CLOSURE-CONTRACT.md` §3/§5）。
  - HTN 不单列轨道，由 `hddl/`（HDDL 1.0）承载。
  - 旧 HTN 说明已归档到 `_legacy_pre_rebuild/htn-README.md`；2.0 链的 HDDL 源在 `domain/chapter/2-rules-chain.rules.md`。
- chapter/
  - 旧章模块：`_legacy_pddl/2-rules-chain.pddl`、`3-stacking.pddl` … `24-cards.pddl`（仅对照，不再编辑）。
  - 新格式：`*.rules.md`，头部写方言标签，正文按 `【规则】/【方言】/【代码】` 分块；23 个分章均已生成。
  - 每个 `【代码】` 块开头有一条“规则主干”注释：PDDL/HDDL 用 `;;`，RDDL 用 `//`；内容从规则提炼，不照抄规则书全文。
  - `_shared.rules.md`：骰面、roll、结果、天气 effect-kind、卡牌类型等共享常量与对照谓词，供各 track 生成器合并。
  - `coverage-report.json` 是 23 个分章 + `_shared.rules.md`（24 个文件）的规则块/方言标签/覆盖检查报告。
  - `dialect-gaps.md` / `dialect-gaps.json` 是 23 个规则源文件对全部目标 dialect 的机器差集清单。
  - `dialect-triage.md` / `dialect-triage.json` 是契约冻结版矩阵：全部 10 方言 required、`optional` 恒空；`unlandable` 为源内 `[不可落域]` 标记抽取。
  - `dialect-backlog.md` 是全量待补清单：规则源阶段缺失 **0** 格；后续工程项见其 §3。
  - `rddl-pilot-10-combat-notes.md` / `rddl-chapters-implementation-notes.md`：RDDL 试点的覆盖表、实现取舍与语法坑。
  - **本目录是规则源；track 文件夹才是可解析的 dialect 输出。**

## tools/

- `rule_source.py`：规则块提取/校验、章节转换、差集/三态/待补清单生成；track 输出由 `gen_tracks.py` 生成。
- `gen_tracks.py`：按 track 选择规则块、合并共享与章节声明、合成 requirements、生成 230 个 per-track 文件；`--check` 验证内容幂等与逐字节一致。`ppddl` 轨对 14-charge 同名 `charge` 按契约 §5.3 1a 取 PPDDL 版。
- `epddl_check.py`：E-PDDL 块自检脚本（从测试项目根移入 `tools/`，源目录已更新为 `domain/chapter`）。
- `rddl_pilot/`：RDDL 2.0 校验与冒烟资产（`run_pilot_check.py`、`check_all_rddl.py`、`CombatPilotCheck.java`、`RddlSmokeSim.java` 等；需要本地 rddlsim 与 JDK，用法见其 README）。

## archive/

- `epddl_apply.py`、`epddl_pre_backup/`：E-PDDL 改造时的一次性脚本与改造前副本，仅作历史对照。

## 文档与数据

- [术语表.md](术语表.md)：28–29 页 47 条术语 ↔ 规则号 ↔ PDDL 符号 ↔ 落地状态；附术语表与正文的六处不一致。
- [数据/](数据/README.md)：规则集和卡牌之外的数据层——战斗结果表、近战表、炮击表、冲锋表、天气表、地形表，以及单位/OOB 字段。PDDL 里的 `crt`、`melee`、`bomb-table`、`charge-table`、`weather-effect`、`terrain-cost` 都从这里填。
- [卡牌/](卡牌/README.md)：100 张卡与 31 套卡域。

## problem/

- problem.pddl：3–24 演示问题（cu1 从 h0 移动到 h1）。
- 2-rules-chain-problem.pddl：第 2 章规则链的环节与 next 边。
- 利尼战役.pddl：利尼地图问题文件（从测试项目根移入）。
- 测试模块.module：孤注一掷测试模块（从测试项目根移入）。

## 同步关系（规则源与 per-track 输出均已生成）

- **唯一规则源**：`domain/chapter/*.rules.md`。
- `domain/03-合并域总览/` 已按要求删除；不再手工维护第二份合并域。
- `tools/gen_tracks.py` 已按契约 §5 生成 10 条轨道 × 23 章文件；`--check` 验证内容幂等、逐字节一致。
- 生成物是结构合成的 per-track 文件；RDDL 已过 RDDLSim `DynamicValidator` 与随机冒烟，其他方言的独立 profile parser/lint 尚待补齐（G4/G5）。
- 每条规则在某个 dialect 不能表达时，在 `【代码】` 下写
  `;; 【不可落域】<rule-ref> :: <reason> :: NOTICE <2.x>`（只引 NOTICE §2 的 PDDL 天花板；自然语言问题按 §1 悬置、不得写成不可落域），不允许静默缺失。详见 `DIALECT-CLOSURE-CONTRACT.md` §4.2。
- 读取侧口径仍以 `xuance/corpus.py` 的唯一入口为准，待本轮重构后再更新。

## 战斗表/

- [战斗表/](战斗表/README.md)：规则书 31–32 页（战斗表说明 + 战斗结果表/炮击表/冲锋表/近战表）的 PDDL 转写：域 + 201 格表数据问题文件 + `build_tables.py` 校验 + 还原表。
- 表和 `数据/表/` 的 CSV 已逐格交叉核对（201/201 一致）；`Ar*/Dr*` 的 PDDL 常量名与 `数据/表/结果映射.csv` 一致（`ArStar`/`DrStar`）。
