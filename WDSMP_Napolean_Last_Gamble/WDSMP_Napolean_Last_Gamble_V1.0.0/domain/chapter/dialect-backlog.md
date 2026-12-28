# 全量方言待补清单

生成依据：`dialect-triage.json`（23 个分章；`_shared.rules.md` 不计入分章）。
契约：`DIALECT-CLOSURE-CONTRACT.md`（dialect-closure-contract/1.1）：23 章 × 10 方言 = 230 格全部 required，无 optional。

当前：格子 230；已有 230；**缺失 0**；`[不可落域]` 标记 192。

闭合口径：每个缺失格必须补成「有效代码块（过 G1/G4）」或「`[不可落域]` 标记 + NOTICE §2.x 依据（过 G3）」。
自然语言规则问题（NOTICE §1）悬置、不阻塞、不得写成 `[不可落域]`。

## 1. 按归属（执行清单）

### ppddl — [随机] PPDDL / [约束] / [连续] / 剩余 [数值] [派生]（t2）（缺 0 格）

—

### epddl — [认知]（t3）（缺 0 格）

—

### rddl — [随机] RDDL（t4 试点 → t5）（缺 0 格）

—

### hddl — [HDDL]（t6）（缺 0 格）

—

### ma-pddl — [多智]（t7）（缺 0 格）

—

## 2. 按方言（缺多少章）

| 方言 | 归属 | 缺失章数 | 缺失章节 |
|---|---|---:|---|
| [经典] | baseline | 0 | — |
| [数值] | ppddl | 0 | — |
| [派生] | ppddl | 0 | — |
| [约束] | ppddl | 0 | — |
| [HDDL] | hddl | 0 | — |
| [随机] PPDDL | ppddl | 0 | — |
| [随机] RDDL | rddl | 0 | — |
| [多智] | ma-pddl | 0 | — |
| [认知] | epddl | 0 | — |
| [连续] | ppddl | 0 | — |

## 3. 本轮完成与后续工程

### 3.1 本轮已完成

- 规则源：23 章 × 10 方言 = 230 格闭合（缺失 0；192 条 `[不可落域]`）。
- track 生成器：`tools/gen_tracks.py` 生成 10 轨 × 23 章 = 230 个文件到 `domain/track/<track>/<chapter>.<ext>`；扩展名按契约 §5.1（`.pddl` / `.pddl21` / `.pddl22` / `.pddl3` / `.ppddl` / `.rddl` / `.hddl` / `.ma-pddl` / `.epddl` / `.pddl+`）；`--check` 验证内容幂等、逐字节一致。
- 旧 track 产物已归档到 `domain/track/_legacy_pre_rebuild/`。
- RDDL：23 章自包含模型经官方 RDDLSim `DynamicValidator`；22 章 × 2 seeds 随机冒烟与 10-combat pilot 检查通过。

### 3.2 仍需完成（不在本轮 track 生成范围）

- 方言校验器：契约 G4 的 profile lint（`tools/validate_dialects.py` 待建）；HDDL/PPDDL/MA-PDDL/E-PDDL/PDDL+ 等独立 parser 检查仍待补。
- 控制层：契约 §8 的阶段信号/查表/预计算/随机/隐藏信息接口与测试（G7）。
- 独立验证：G1–G8、语义抽检（G6）、报告签字；验证者不得是实现者。
- 跨方言派生依赖：`classical` / `numeric` / `ppddl` 轨按 §5.2 不含 `[派生]` 定义，但部分动作仍引用派生谓词（`next`、`must-pre-retreat`、`in-supply-normal` 等）；需 G6 确认由问题数据/控制层补值，或修订契约把 `[派生]` 纳入这些轨。
- 最终文档收口：独立验证通过后同步 README / NOTICE / backlog / 契约状态（G8）。

## 4. 生成器实现说明（已实现）

- 声明层按 `_shared.rules.md` 在前、章节在后合并；共享常量按名去重，23-weather 的重复常量已处理。
- 规则块按 `S(block) ⊆ F(track)` 选择；`ppddl` 轨对 14-charge 同名 `charge` 按契约 §5.3 1a 取 PPDDL 版。
- RDDL、HDDL 采用自包含块；EPDDL 补 `(looking ?i - agent)`；MA-PDDL 的 `:agents` 每章去重一次。
- `[不可落域]` 标记只作闭合证据，不写入轨道文件。

## 5. 不是「待补」，但不能落域、需要逐条标记的项

详见 `NOTICE.md`（§0 冻结口径）：
- **自然语言规则问题（悬置，不阻塞域闭环）**：NOTICE §1.1–§1.13。不得写成 `[不可落域]`；代码用保守解释并在块注释注明 `NOTICE §1.x 悬置`。
- **PDDL 天花板（保留说明，按方言落 `[不可落域]` 标记引 NOTICE §2.x）**：§2.1 隐藏信息/完全可观察性、§2.2 堆叠/集合、§2.3 取整/派生数值、§2.4 条件边代价、§2.5 递归路径/最近格、§2.6 classical 裁掉 PDDL3 约束、§2.7 自动触发/阶段时序、§2.8 随机/牌堆、§2.9 卡牌自然语言效果。
- 问题数据与控制层（NOTICE §5）**不是**不可落域；由问题文件/控制层提供。
