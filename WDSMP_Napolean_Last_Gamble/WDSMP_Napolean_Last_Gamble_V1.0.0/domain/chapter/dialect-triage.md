# 方言三态判定（契约 dialect-closure-contract/1.1 冻结版）

冻结口径（见 `DIALECT-CLOSURE-CONTRACT.md` §2）：23 章 × 10 方言全部 `required`，`optional` 恒为空。
每格闭合 = 有该方言标签的块（代码或 `[不可落域]` 标记）；`unlandable` 为源内标记抽取结果。

- 格子总数：230；已有：230；缺失：0；`[不可落域]` 标记：192

| 章节 | 缺失方言（全部 required） | 归属 |
|---|---|---|
| 10-combat | — | — |
| 11-combat-mods | — | — |
| 12-combat-result | — | — |
| 13-artillery | — | — |
| 14-charge | — | — |
| 15-fortifications | — | — |
| 16-vedettes | — | — |
| 17-supply | — | — |
| 18-vehicles | — | — |
| 19-reinforcements | — | — |
| 2-rules-chain | — | — |
| 20-march-orders | — | — |
| 21-morale | — | — |
| 22-recovery | — | — |
| 23-weather | — | — |
| 24-cards | — | — |
| 3-stacking | — | — |
| 4-zoc | — | — |
| 5-leaders | — | — |
| 6-command | — | — |
| 7-movement | — | — |
| 8-hidden | — | — |
| 9-expulsion | — | — |

`required_missing` 为空表示全部 required 格已有该方言标签的块；`[不可落域]` 只允许引用 NOTICE §2.x 的 PDDL 天花板；
自然语言规则问题（NOTICE §1）悬置、不阻塞、不得写成 `[不可落域]`。
