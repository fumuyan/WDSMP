# 战斗表（规则书第 31–32 页）的 PDDL 转写

把《拿破仑的孤注一掷》第 31 页「战斗表说明」和第 32 页「战斗表」转成
PDDL 2.1。表数据全部落在问题文件，域只负责查表与执行结果；这是本工程
12.0 已经采用的「表驱动」写法。

## 文件

| 文件 | 内容 |
|---|---|
| `domain_napoleon_combat_tables.pddl` | 域：四张表的谓词、第 31 页的结果执行/列移/修正，17 个动作 |
| `problem_napoleon_combat_tables.p32.pddl` | 201 格表数据 + 列顺序 + 演示局面（生成，勿手改） |
| `build_tables.py` | 表数据源；生成问题文件、还原表和校验 |
| `tables_reconstructed.md` / `tables_reconstructed.png` | 从 PDDL 数据还原的四张表，供与第 32 页逐格对照 |

```powershell
python build_tables.py           # 生成 + 校验
python build_tables.py --check   # 只校验
```

## 表结构

| 表 | 谓词 | 列 | 行 | 格数 |
|---|---|---|---|---|
| 战斗结果表 | `(crt 列 骰点 结果)` | 12（1:5+ … 6+:1） | 6（D6） | 72 |
| 炮击表 | `(bomb-table 列 行 结果)` | 7（10+ … <1） | 8（-1,0 / 1…6 / 7+） | 56 |
| 冲锋战斗表 | `(charge-table 列 行 结果)` | 4（1+:1 … 1:4） | 6（1…5 / 6,7） | 24 |
| 近战战斗表 | `(melee 攻方主动值 守方主动值 结果)` | 7（1…7） | 7（1…7） | 49 |

结果代号：`• → no-effect`，`1R/2R → R1/R2`，`Ar*/Dr* → ArStar/DrStar`
（PDDL 名字不能带 `*`，也不能以数字开头；与 `数据/表/结果映射.csv` 一致）。

## 第 31 页 → 代码

| 第 31 页 | 代码 |
|---|---|
| Ae (De) | `apply-result`：`eliminated` |
| Ar (Ar2/Ar3) | `apply-result`：`retreat-pending` + `retreat-distance` 1/2/3 |
| Ar*/Dr* 在雷暴/沙暴/雪暴、山脊格边、攻入沼泽/树林/果园/城镇时视为近战 | `star-converts-to-melee` + `must-go-to-melee`，损坏桥梁是原文例外 |
| Dr (Dr2/3/4) 在城堡且未士气低落时视为近战 | `castle-holds` + `must-go-to-melee` |
| Sk：领军单位、士气 -1、独处炮兵主动值 =1、突破骑兵领军 | `leading`、`melee-morale-penalty`、`melee-lone-artillery-av`、`breakthrough-cavalry` |
| 穿过损坏的桥梁：左移两列 | `shift-column-damaged-bridge` |
| 穿过损坏的桥梁进攻结果自动 1R | `apply-result` 的损坏桥梁分支（`damaged-bridge-attack`） |
| 1R：双方各减损 1，最高战斗力/主动值者先减 | `apply-result` 的 `R1` 分支（只记 `losses`，挑哪个单位属 12.1） |
| Ex：弱方全灭、强方至少损 50% 纸面战斗力 | `apply-exchange`（只判方向；50% 属 12.1） |
| 驱逐失败：左移两列且其它列移不生效 | `shift-column-expelled-failure`（其它列移都要求 `(not (expelled-failure))`） |
| 拿破仑：与参战部队堆叠时向有利方向一列 | `shift-column-napoleon`（可选动作） |
| 押上近卫：每方一次，向有利方向一列 | `shift-column-guard` + `committed`（青卫 YG/骑卫 GC 由 `guard` 赋值排除） |
| 兵种协同：步+炮+骑齐全向右一列 | `combined-arms` + `shift-column-combined-arms` |
| 兵种协同不适用：城镇/树林/果园/沼泽/工事/城堡/过桥 | `defender-in-protected-terrain` |
| 炮击战斗力修正：三格距离 ½、沼泽 ½、城镇 ⅔、炎热/下雨/雷暴 ¾ | `gun-strength`（修正后整数，由调用方/13.x 算好） |
| 炮击掷骰修正：泥泞 -2、侧射 +1、大炮群 +1 | 行号作为 `resolve-bombard` 参数（`gun-row`） |
| 炮击结果 •/S/Dr/1R/2R | `resolve-bombard`；Dr→1R 的主动性检定用 `active-check-passed` |
| 冲锋结果 OR/Ae/Pr/Pr1/Pr2 | `resolve-charge` |
| 近战 +0/+1/+2、3:1 列进攻方 +1 | 骰子修正给 `melee-av` 输入；`melee-3to1-bonus` |

## 读法决定（原文没说清的地方）

1. **损坏桥梁**：第 31 页同时写「左移两列」和「结果自动为 1R」。本转写
   按「列移照常；会被转成近战的结果（Sk、Dr/Dr*/城堡 Dr）改为 1R；
   Ar* 按原文例外不转近战、照常执行 Ar」处理。理由：这样四条相关文字
   （Ar* 例外、Dr 下第二条、Sk 条、列移）能同时成立。替代读法（任何
   结果都自动 1R）会让列移完全失去意义。
2. **Dr 下第二条**「如果穿过损坏的桥梁进攻（见 7.63）。」原文没有谓语；
   按上一条落到 `damaged-bridge-attack` → 1R。
3. **冲锋 Pr（无数字）**：第 31 页只给 Pr1/2 的 1/2 级减损，第 32 页注
   又写「Pr、Pr1 或 Pr2 … 减损 1 或 2 级」。本转写按 Pr=0 级、Pr1=1 级、
   Pr2=2 级处理（表里的强弱次序 OR < Pr < Pr1 < Pr2 < Ae 支持这一读法；
   `数据/表/结果映射.csv` 把 Pr 记作「减损 1 级」，与此不同，待勘误）。
4. **向下取整**：PDDL 没有 floor。`gun-strength` 由调用方算成整数再交给
   `select-gun-column`；`<1` 列按 0 处理（取整后非负）。
5. **近战主动值 1–7**：表只有 1–7 档。修正后落在 8 以上或 1 以下时
   `resolve-melee` 找不到 `av` 对象，动作不可用（原表没给这些档）。
6. **列移方向**：按进攻方视角写：拿破仑/近卫/兵种协同向右，损坏桥梁/
   驱逐失败向左。防御方用拿破仑/近卫时方向应相反，本域只实现进攻方
   一侧（见「未实现」）。
7. **骰子**：本域是经典 ADL，不写 `probabilistic`。骰点、修正后的行号、
   近战 +0/+1/+2 都作为动作参数（真人掷骰）；需要自动掷骰时接 10.0/
   12.0 的 probabilistic 版。

## 未实现（属别的章）

- 多格战斗、堆叠整体进攻、一个防御堆叠最多被 6 个堆叠进攻（10.33）
- 战斗力比 → 列的换算（10.4 步骤 1；本域用 `attack-column` 输入）
- 炮击资格：视线、距离、EZOC、道路行军等（13.x）
- 冲锋资格：未移动、非轻骑兵、目标同时被常规进攻、地形/桥梁禁冲（14.x）
- Ex 的 50% 算法、堆叠炮兵计入、突破骑兵先消灭（12.1）
- 撤退路径、过桥掷骰、战斗后推进（12.3/12.4）
- 防御方视角的拿破仑/近卫列移（方向相反，见读法第 6 条）

## 与现有域的关系

- 接口沿用 10.x/11.x/12.x/13.x/14.x 的词汇：`engaged`、`attack-column`、
  `crt`、`bomb-table`、`charge-table`、`melee`、`retreat-pending`、
  `exchange-pending`、`committed`、`combined-arms`。
- 本目录是第 31–32 页的权威表数据。`domain/chapter/12-combat-result.pddl`
  里「战斗结果表（46 页）… 列对象 1:2…7:1、骰点 0–8」是早期占位注释，
  与第 32 页不符，以本目录的 12 列 × D6 为准。
- 合并域里 `melee` 的形参声明成 `roll`；按第 31 页它应是双方**主动值**
  （1–7），本域用 `av` 类型改正，接入合并域时需要同步改形参类型。

## 校验记录

`build_tables.py` 每次运行都会：

1. 解析域和问题文件，检查谓词/函数是否声明、参数个数、变量作用域、
   对象类型（含子类型）是否匹配；
2. 检查四张表的格数、重复、列/行覆盖、结果代号；
3. 与 `build_tables.py` 里的源矩阵逐格比对；
4. 做表形不变量检查（炮击表 -1,0/1 行全 `•`、近战表对角全 `1R`、
   进攻方主动值高的一侧全是 Dr 系、低的一侧全是 Ar 系）；
5. 从 PDDL 读出四张表，生成 `tables_reconstructed.md` 和 `.png`，
   用来和第 32 页目视逐格对照。

另外用 `pddl 0.6.1`（WhiteMech）的 `DomainParser` / `ProblemParser`
做过一次独立的文法解析，两个文件都能通过。

最后与 `测试项目_孤注一掷/PDDL/数据/表/` 的四个 CSV（另一路独立转录）逐格交叉核对：
战斗结果表 72、炮击表 56、冲锋表 24、近战表 49，共 201 格全部一致。
