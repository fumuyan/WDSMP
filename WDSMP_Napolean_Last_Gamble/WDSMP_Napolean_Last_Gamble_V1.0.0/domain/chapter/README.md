# chapter

本目录是规则源：23 个分章 `<章节>.rules.md` + `_shared.rules.md`（共享声明）。
每个文件按 `【规则】/【方言】/【代码】` 分块，覆盖 10 个方言标签；`[不可落域]` 只能引用 NOTICE §2.x 的 PDDL 天花板，自然语言问题按 NOTICE §1 悬置。

- 每个 `【代码】` 块开头都有一条“规则主干”注释：PDDL/HDDL 用 `;;`，RDDL 用 `//`；它是规则要点的提炼，不照抄规则书全文。
- 同目录的 `coverage-report.json`、`dialect-triage.*`、`dialect-gaps.*`、`dialect-backlog.md` 是从这些源文件生成的检查报告。
- 轨道输出在 `../track/`，由 `python tools/gen_tracks.py` 生成；`python tools/gen_tracks.py --check` 验证内容幂等。
- `_legacy_pddl/` 是重构前的旧 PDDL 对照，不再编辑。

规则根目录为 `WDSMP_Napolean_Last_Gamble_V1.0.0/`。
