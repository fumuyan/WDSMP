# HTN track 说明（重构中）

当前来源已改为 `domain/02-按章模块/2-rules-chain.rules.md` 的 `[HDDL]` 规则块；
该块从研究材料 `pddl/domain_napoleon_chain_hddl.pddl` 迁入，包含 2.0 规则链的
任务/方法，但仍是抽象 `apply-rule` 骨架，3–24 实际动作层的 HDDL 任务映射待下一步。

本 track 的输出目录需等全章转换完成后，由 `tools/rule_source.py` 的后续 track
生成器重建；旧目录不含可执行 HDDL domain，不可作为最终结果。
