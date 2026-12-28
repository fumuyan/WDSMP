# 方言闭环冻结契约（Dialect Closure Contract）

- 版本：`dialect-closure-contract/1.1`（冻结；2026-12-28 修订）
- 冻结日期：2026-12-28
- 所有者：architect（dialect architecture and closure contract owner）
- 取代：`domain/chapter/dialect-triage.*` 的「第一版」required/optional 判定
- 机器可读矩阵：`domain/chapter/dialect-triage.json`（由 `tools/rule_source.py triage` 生成）
- 规则根目录：`WDSMP_Napolean_Last_Gamble_V1.0.0/`；`domain/chapter` 为规则源，`domain/track` 为按轨道生成物。
- 本契约冻结后，**实现任务（t2–t7 及后续 track 生成器/控制层/验证）一律以本文件与 `NOTICE.md` 为准**；实现过程中不得自行改口径，发现缺口按 §11 走契约修订。

---

## 0. 一句话口径

**23 章 × 10 方言 = 230 个格子，全部 required。** 每个格子最终只有两种合法状态：

1. **有代码**：该格内至少有一个带该方言标签、符合该方言 profile 的规则块；
2. **有标记**：该格内至少有一条 `;; 【不可落域】<rule-ref> :: <reason> :: NOTICE <2.x>` 标记，且引用的 NOTICE 天花板条目真实存在。

没有 `optional`，没有「留空」，没有「以后再说」。自然语言规则问题按 NOTICE §1 **悬置**（不阻塞、不得写 `[不可落域]`）；PDDL 方言天花板按 NOTICE §2 **保留**并落成 `[不可落域]` 标记。

---

## 1. 规则源与不变量

- **唯一规则源**：`domain/chapter/<章节>.rules.md`，共 23 个分章文件：
  `2-rules-chain`、`3-stacking`、`4-zoc`、`5-leaders`、`6-command`、`7-movement`、`8-hidden`、`9-expulsion`、`10-combat`、`11-combat-mods`、`12-combat-result`、`13-artillery`、`14-charge`、`15-fortifications`、`16-vedettes`、`17-supply`、`18-vehicles`、`19-reinforcements`、`20-march-orders`、`21-morale`、`22-recovery`、`23-weather`、`24-cards`。
- `_shared.rules.md` 是共享声明层（不计入 23 章）。
- `_legacy_pddl/`、`domain/track/_legacy_pre_rebuild/` 中的旧产物（含 `classical/domain.pddl`、`probabilistic/domain.pddl`、`htn/README.md`）是重构前旧产物，只作对照，**不是验收对象**。
- 规则块不写「实现状态」，只写规则语义与方言代码；一个规则可以有多个方言的替代编码（见 §5.3）。
- **不静默缺失**：某条规则在某方言表达不了，就在该方言的规则块 `【代码】` 里写 `[不可落域]` 标记；不得删掉不谈。
- **不越权裁决**：自然语言歧义不在代码里替规则方拍板；采用保守解释并在块注释写 `NOTICE §1.x 悬置：<下标>`。

---

## 2. 目标矩阵（23 × 10，全部 required）

方言列按固定顺序（矩阵、triage.json、backlog 都按此顺序）：

`经典`、`数值`、`派生`、`约束`、`HDDL`、`随机-PPDDL`、`随机-RDDL`、`多智`、`认知`、`连续`

| 章节 | 经典 | 数值 | 派生 | 约束 | HDDL | PPDDL | RDDL | 多智 | 认知 | 连续 |
|---|---|---|---|---|---|---|---|---|---|---|
| 2-rules-chain | 有 | 缺 | 有 | 有 | 有 | 缺 | 缺 | 缺 | 缺 | 缺 |
| 3-stacking | 有 | 有 | 有 | 有 | 缺 | 缺 | 缺 | 缺 | 缺 | 缺 |
| 4-zoc | 有 | 有 | 有 | 有 | 缺 | 缺 | 缺 | 缺 | 缺 | 缺 |
| 5-leaders | 有 | 有 | 缺 | 缺 | 缺 | 有 | 缺 | 缺 | 缺 | 缺 |
| 6-command | 有 | 有 | 有 | 缺 | 缺 | 有 | 缺 | 有 | 缺 | 缺 |
| 7-movement | 有 | 有 | 缺 | 缺 | 缺 | 缺 | 缺 | 缺 | 缺 | 缺 |
| 8-hidden | 有 | 有 | 有 | 缺 | 缺 | 缺 | 缺 | 缺 | 缺 | 有 |
| 9-expulsion | 有 | 有 | 缺 | 缺 | 缺 | 缺 | 缺 | 缺 | 缺 | 缺 |
| 10-combat | 有 | 有 | 有 | 有 | 缺 | 有 | 缺 | 缺 | 缺 | 缺 |
| 11-combat-mods | 有 | 有 | 有 | 缺 | 缺 | 缺 | 缺 | 缺 | 缺 | 缺 |
| 12-combat-result | 有 | 有 | 有 | 缺 | 缺 | 有 | 缺 | 缺 | 缺 | 缺 |
| 13-artillery | 有 | 有 | 缺 | 缺 | 缺 | 有 | 缺 | 缺 | 缺 | 缺 |
| 14-charge | 有 | 有 | 缺 | 缺 | 缺 | 有 | 缺 | 缺 | 缺 | 缺 |
| 15-fortifications | 有 | 有 | 有 | 缺 | 缺 | 有 | 缺 | 缺 | 缺 | 缺 |
| 16-vedettes | 有 | 有 | 缺 | 缺 | 缺 | 缺 | 缺 | 缺 | 缺 | 缺 |
| 17-supply | 有 | 有 | 有 | 有 | 缺 | 缺 | 缺 | 缺 | 缺 | 缺 |
| 18-vehicles | 有 | 有 | 有 | 缺 | 缺 | 有 | 缺 | 缺 | 缺 | 缺 |
| 19-reinforcements | 有 | 有 | 有 | 缺 | 缺 | 缺 | 缺 | 缺 | 缺 | 缺 |
| 20-march-orders | 有 | 有 | 有 | 缺 | 缺 | 缺 | 缺 | 缺 | 缺 | 缺 |
| 21-morale | 有 | 有 | 有 | 缺 | 缺 | 缺 | 缺 | 缺 | 缺 | 缺 |
| 22-recovery | 有 | 有 | 有 | 缺 | 缺 | 有 | 缺 | 缺 | 缺 | 缺 |
| 23-weather | 有 | 有 | 有 | 缺 | 缺 | 缺 | 缺 | 缺 | 缺 | 缺 |
| 24-cards | 有 | 有 | 缺 | 有 | 缺 | 缺 | 缺 | 缺 | 缺 | 缺 |

> 矩阵是**冻结时的状态快照**（2026-12-28，按 `rule_source.py` 的标签差集机器统计）。目标态 = 23 行全部为「有」（或有同格 `[不可落域]` 标记）。实时状态以 `dialect-triage.md` / `dialect-triage.json` 为准；冻结的是 **「23×10 全部 required、无 optional」这件事**，不是这张快照本身。

**格子状态定义**（`dialect-triage.json`）：

- `required`：固定为全部 10 个方言；`optional`：固定为 `[]`。
- `required_present`：该章至少有一个规则块的 `【方言】` 行含该方言标签（多标签块对每个所列标签都算；`[随机] PPDDL` 要求同时出现 `[随机]` 与 `PPDDL`，`[随机] RDDL` 同理）。
- `required_missing`：其余。
- `unlandable`：从该章所有规则块 `【代码】` 中抽出的 `[不可落域]` 标记，形如 `{"dialect": "...", "rule": "...", "reason": "...", "notice": "2.x"}`。
- `owner_missing`：缺失方言 → 归属（见 §10）。

**格子闭合判据**：`required_missing == []`，且该格内至少有一个带该方言标签的块（代码块或含标记的块），且 `validate` 通过。

---

## 3. 方言版本与特性档（Profile）

标签写法：`[经典]`、`[数值]`、`[派生]`、`[约束]`、`[HDDL]`、`[随机] PPDDL`、`[随机] RDDL`、`[多智]`、`[认知]`、`[连续]`。方括号后允许跟版本/说明文字（如 `[数值] PDDL2.1`、`[HDDL] 层次任务`），**只有方括号标签（以及 `[随机]` 后的 `PPDDL`/`RDDL`）参与判定**。

### D01 `[经典]` — Classical PDDL 1.2 + ADL
- 规范：McDermott et al. 1998, *PDDL — The Planning Domain Definition Language*（PDDL 1.2 + ADL）。等价 requirements：`:strips :typing :negative-preconditions :disjunctive-preconditions :equality :existential-preconditions :universal-preconditions :conditional-effects`（可合写 `:adl`）。
- 允许：`(:types/:constants/:predicates)`、`:action`；前置/效果可用 `and/or/not/imply/forall/exists/when`、`=`。
- 禁止：数值（`:functions`、数值比较、`assign/increase/decrease/scale-*`）、`probabilistic`、`:derived`、`:constraints`、`:event`、`:process`、`:durative-action`、`:agents`/`:agent`、`:act_type`/`:observers`/`:p_observers`、模态 `[?i]`、`:tasks`/`:method`。
- 备注：声明块（`:types/:constants/:predicates`）属于 `[经典]`；`:functions` 属于 `[数值]`。classical track 不带 PDDL3 约束（NOTICE §2.6）。

### D02 `[数值]` — PDDL 2.1 numeric（Level 2）
- 规范：Fox & Long 2003, *PDDL2.1: An Extension to PDDL for Expressing Temporal Planning Domains*，Level 2 numeric fluents；同时是 PDDL 3.1 的数值子集。
- requirements：`:adl :numeric-fluents`（即 `:typing :negative-preconditions :disjunctive-preconditions :equality :existential-preconditions :universal-preconditions :conditional-effects :numeric-fluents`）。
- 允许：`(:functions ...)`、数值原子 `(= < <= > >=)`、算术 `+ - * /`、效果 `assign/increase/decrease/scale-up/scale-down`、条件/全称效果。
- 禁止：`probabilistic`、`:derived`、`:constraints`、`:event`/`:process`/`:durative-action`、`:agents`/`:agent`、`:act_type` 等。
- 备注：没有 `floor/ceil/mod` 与派生数值函数（NOTICE §2.3）；取整/查表走问题数据或控制层。

### D03 `[派生]` — PDDL 2.2 derived predicates
- 规范：Hoffmann & Edelkamp 2005, *PDDL2.2: The Language for the Classical Part of IPC-4*（PDDL 2.2 = PDDL 2.1 + `:derived-predicates`）。
- requirements：`:adl :numeric-fluents :derived-predicates`（纯 `[派生]` 块可不依赖数值；用到数值比较的派生块必须同时标 `[数值]`）。
- 允许：`(:derived (p ...) <formula>)`，体为谓词/等词公式；带 `[数值]` 时可用数值比较。
- 禁止：**递归**（派生谓词依赖图必须无环，含否定/蕴含分层）、`probabilistic`、`:constraints`、`:event`、`:agents`/`:act_type` 等。
- 备注：无内建最短路/最近格/最小最大值（NOTICE §2.5）。

### D04 `[约束]` — PDDL 3.0 state-trajectory constraints
- 规范：Gerevini & Long 2005, *Plan Constraints and Preferences in PDDL3*（PDDL 3.0）。
- requirements：`:adl :numeric-fluents :derived-predicates :constraints`（不使用 `:preferences`）。
- 允许：`(:constraints <con-GD>)`；模态算子子集：`always`、`sometime`、`at-most-once`、`sometime-after`、`sometime-before`、`within`、`hold-after`、`hold-during`（以及 `forall`/`imply`/`and`/`or`/`not`）。偏好（preferences）不在本轮范围。
- 禁止：`probabilistic`、`:event`/`:process`/`:durative-action`、`:agents`/`:agent`、`:act_type` 等。
- 备注：约束是对整条轨迹的规范性条件，由控制层/求解器检查；classical track 删除约束（NOTICE §2.6）。

### D05 `[HDDL]` — HDDL 1.0
- 规范：Höller, Behnke, Bercher, Biundo, Fiorino, Pellier, Alford 2019/2020, *HDDL – A Language to Describe Hierarchical Planning Problems*, arXiv:1911.05499（PANDA 兼容的 HDDL 1.0）。基础是 PDDL 2.1 的 STRIPS 片段（language level 1）+ typing + hierarchy。
- requirements：`:typing :hierarchy`（另可加 `:negative-preconditions`；不引入 ADL 量词/条件效果/数值）。
- 允许：
  - 任务声明：`(:tasks (name ?x - type) ...)` 或重复 `(:task name :parameters (...))` 两种写法都接受；**规范写法**沿用 `(:tasks ...)`。
  - 方法：`(:method name :parameters (...) :task (task ...) [:precondition (...)] :ordered-subtasks (...) | :subtasks (...) :ordering (...))`。`:subtasks` 的每个子任务带标签 `(t1 (task ...))`，`:ordering` 给出 `<` 偏序。
  - 动作：STRIPS/level-1（合取文字前置，文字合取效果，可含否定）。
- 禁止：数值、`probabilistic`、`:derived`、`:constraints`、`:event`/`:process`/`:durative-action`、`:agents`/`:agent`、`:act_type`、ADL 的 `forall/exists/when/or/imply`（HDDL 块内）。
- 形态：一个 `[HDDL]` 块可以是**自包含**的 `(define (domain ...))`（每章至多一个；沿用 2-rules-chain 的写法），也可以是片段（`:tasks`/`:method`/`:action`）由 track 生成器与 `[经典]` 声明层合并。HDDL 块内用到的动作必须在该块或合并后的同一章 HDDL 域里定义。

### D06 `[随机] PPDDL` — PPDDL 1.0
- 规范：Younes & Littman 2004, *PPDDL1.0: An Extension to PDDL for Expressing Planning Domains with Probabilistic Effects*（CMU-CS-04-167）；Younes, Littman, Majercik, Littman 2005, JAIR 24（IPC-4 probabilistic track）。PPDDL 1.0 = PDDL 2.1 Levels 1–2 的语法扩展 + 概率效果。
- requirements：`:adl :numeric-fluents :probabilistic-effects`（即 `:typing :negative-preconditions :disjunctive-preconditions :equality :existential-preconditions :universal-preconditions :conditional-effects :numeric-fluents :probabilistic-effects`）。不使用 `:rewards` / `(:reward ...)`。
- 允许：`(probabilistic p1 e1 ... pk ek)`（概率为常数或有理表达式，`Σpi = 1`，允许省略一个空效果分支）；概率效果可与 `when`/`forall` 嵌套；数值流可用（`(av ?o)` 这类写法合法）。
- 禁止：`:derived-predicates`、`:constraints`、`:event`、`:process`、`:durative-action`、`:agents`/`:agent`、`:act_type`/`:observers`/`:p_observers`、模态 `[?i]`、`:tasks`/`:method`。
- 纯度：每个 `[随机] PPDDL` 块必须至少含一个 `probabilistic` 效果（纯确定性动作属于 `[经典]`/`[数值]`）；不得混入 derived/constraints/event。

### D07 `[随机] RDDL` — RDDL 2.0
- 规范：Sanner 2011, *Relational Dynamic Influence Diagram Language (RDDL): Language Description*（IPPC 2011，即 RDDL 2.0）。
- 档位：**单动作层、无并发**（不使用 `:levels`/中间层/并发动作组合）；完全可观察（不声明 `partially-observable`）；`requirements` 只用 RDDL 2.0 词表中的 `reward-deterministic`、`cpf-deterministic`（按需）。`max-nondef-actions = 1`。
- 语法规格（冻结子集）：
  - 注释用 `//`（可另用 `/* ... */`），不用 PDDL 的 `;`。
  - `domain <name> { requirements = { ... }; types { ... }; pvariables { ... }; cpfs { ... }; state-action-constraints { ... }; reward = <expr>; };`
  - `instance <name> { domain = <name>; init-state { ... }; max-nondef-actions = 1; horizon = ...; discount = ...; };`
  - pvariable 声明：`name : { state-fluent | action-fluent | interm-fluent | non-fluent, bool|int|real|<enum>, default = ... };`（enum 类型在 `types` 或 pvariables 中声明，如 `result : { Ae, Ar, ... };`）。
  - CPF：每个状态变量一个 `name' = <expr>;`；确定性用 `KronDelta`，随机用 `Bernoulli`/`Discrete`/`Uniform`/`Normal`/`Multinomial` 等分布；条件用 `if ... then ... else ...` 或 `switch`。
  - 状态/动作约束（含动作前置条件）写 `state-action-constraints { ... };`。
  - 数值表达式支持 `+ - * /`、比较 `== ~= < > <= >=`、`min/max`、`abs`、`floor/ceil` 若目标解析器支持则以注释说明；不支持的特性走 `[不可落域]`。
- 禁止：任何 PDDL 顶层形式；并发/中间层；偏可观察；`;` 注释。
- 形态：**自包含**。每章 RDDL 块必须自带 `domain` 与 `instance`（至少各一个），track 生成器不把 RDDL 与 PDDL 块合并。

### D08 `[多智]` — MA-PDDL
- 规范：Kovacs 2012, *A Multi-Agent Extension of PDDL 3.1*（IPC-2012 multi-agent track）；BNF 以 2015-02-21 版为基础、**不含 privacy 扩展**。
- 档位（冻结子集）：确定性 MA-PDDL over PDDL 3.1：ADL + numeric + derived + `:multi-agent`。requirements：`:multi-agent :adl :numeric-fluents :derived-predicates`。
- 允许：`(:agents red blue)`；`(:action name :agent red :parameters ... )`；`:agent` 取值固定为 `red` 或 `blue` 两个常量 agent；可带 `:parameters`、ADL 前置/效果、数值、派生。
- 禁止：`probabilistic`、`:constraints`/`:preferences`、`:event`/`:process`/`:durative-action`、`:act_type`/`:observers`/`:p_observers`、模态 `[?i]`、`:private` 谓词/隐私扩展、`:tasks`/`:method`。
- 规则：`[多智]` 块内定义的动作**必须**带 `:agent red|blue`；不带 `:agent` 的动作（来自 `[经典]`/`[数值]`/`[派生]` 块）在本档位下视为 **agent-neutral 共享动作**（任何一方可执行），多智语义只由带 `:agent` 的动作承载。
- 备注：若某规则在目标 MA-PDDL 档位表达不了（例如需要概率），在 `[多智]` 块内写 `[不可落域]` 标记引 NOTICE §2.x；不要把概率效果塞进 `[多智]`。

### D09 `[认知]` — E-PDDL
- 规范：Fabiano, Srivastava, Bergamaschi Ganapini, Lenchner, Horesh, Rossi 2021, *E-PDDL: A Standardized Way of Defining Epistemic Planning Problems*, arXiv:2107.08739。**不是** IPC-26 的 DEL-based `epddl` guideline（2026）。
- requirements：`:strips :negative-preconditions :mep`（按需加 `:typing :conditional-effects`；用到数值时该块同时标 `[数值]` 并允许 `:fluents`）。
- 允许：
  - `agent` 为内建对象类型；agent 常量沿用 `red`/`blue`（与 MA-PDDL 一致）。
  - `(:action name :act_type ontic|sensing|announcement :parameters (...) :precondition <belief-formula> :effect <effect> :observers <agent-formula> [:p_observers <agent-formula>])`。
  - 前置可为信念公式：命题连接词、模态 `[?i]φ`（agent `?i` 知道 φ）。**只冻结个体知识算子 `[?i]φ`**；共同知识（多 agent 算子）本轮不作为必需项，若必须用则先在 NOTICE/契约修订中登记其语法。
  - 效果：`ontic` 为流文字/流合取；`sensing`/`announcement` 为单个流。
  - 观察者公式沿用论文写法：`(and (?i) (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j))))`；`:p_observers` 表示知道动作发生但不知道结果。
- 禁止：`probabilistic`、`:derived-predicates`、`:constraints`、`:event`/`:process`/`:durative-action`、`:tasks`/`:method`。
- 默认值（冻结）：在 `[认知]` 轨道里，来自 `[经典]`/`[数值]`/`[派生]` 块、未写 `:act_type` 的动作视为 **`ontic` 且所有 agent 完全可观察（public）**。
- 备注：隐藏信息（8/20/24）的语义由 `[认知]` 承载；在 `[经典]`/`[随机]PPDDL`/`[随机]RDDL` 等完全可观察方言里，隐藏语义本身就是 NOTICE §2.1 天花板，按 §4 写 `[不可落域]` 或只编码公开转移。

### D10 `[连续]` — PDDL+
- 规范：Fox & Long 2006, *Modelling Mixed Discrete-Continuous Domains for Planning*（PDDL+）。
- requirements：`:durative-actions :continuous-effects :duration-inequalities :numeric-fluents :adl`（另按需 `:derived-predicates`、`:time`）。
- 允许：`(:durative-action ... :duration ... :condition (and (at start ...) (over all ...) (at end ...)) :effect (and (at start ...) (at end ...) (continuous ...)))`；`(:process ...)`（效果含 `(* #t <rate>)` 连续流）；`(:event ...)` 瞬时触发事件；`#t`、`total-time`、数值流。
- 禁止：`probabilistic`、`:constraints`、`:agents`/`:agent`、`:act_type`、`:tasks`/`:method`。
- 备注：自动触发/反应窗口/阶段时序在 PDDL+ 里只能以 event/process 显式建模；没有连续时间模型的方言按 NOTICE §2.7 处理。

---

## 4. 源块文法（冻结）

### 4.1 文件骨架

```text
<!--
每段规则：
  【规则】<规则原文 / 章节号>
  【方言】<所用方言>
  【代码】<PDDL 代码>
方言标签：
  [经典] PDDL1.2/ADL        [数值] PDDL2.1/3.1        [派生] PDDL2.2
  [约束] PDDL3              [HDDL] 层次任务            [随机] PPDDL/RDDL
  [多智] MA-PDDL            [认知] EPDDL              [连续] PDDL+
-->
# <chapter> 多方言规则源

;; 【规则】<一行规则说明，可带规则号>
;; 【方言】<方言标签列表>
;; 【代码】
<代码或标记，直到下一个 ;; 【规则】 或文件尾>
```

- UTF-8（无 BOM），换行 LF/CRLF 均可，文件以换行结尾。
- 文件头必须含 `每段规则：` 与 9 个方括号标签（现有 `validate` 的 `header_ok`）。
- 块从行首 `;; 【规则】` 开始，到下一个行首 `;; 【规则】` 或 EOF 结束。块内**第二行必须是** `;; 【方言】`，**第三行必须是** `;; 【代码】`。
- `【规则】` 为单行非空文本；规则号（如 `10.4.1`、`r6.3.1.1`、`2.0`）写在其中，供 `[不可落域]` 的 `<rule-ref>` 引用。块内补充说明写在 `【代码】` 的注释里。
- `【方言】` 行必须至少含一个合法标签；合法方括号标签仅：`[经典]` `[数值]` `[派生]` `[约束]` `[HDDL]` `[随机]` `[多智]` `[认知]` `[连续]`；`[随机]` 后必须出现 `PPDDL` 或 `RDDL`（可同时出现两者=两个方言）。其他方括号标签一律非法（如 `[不可落域]` 不得写在 `【方言】` 行）。
- 一个块只有一个 `【代码】`；代码可含多个顶层形式或注释；括号必须配平（忽略行注释；RDDL 块用 `//` 注释、忽略 `/* */` 块注释与字符串）。
- 块不得为空：非注释代码至少一个形式，或至少含一条 `[不可落域]` 标记。
- 同一 `(章, 方言)` 格子内不得出现**同名顶层实体**（`:action`/`:derived`/`:function`/`:type`/`:constant` 名）；同名编码跨方言格 = 替代编码（§5.3）。不同名、同规则号的多动作（如 r6.1.1 的 `assign-command-points` 与 `assign-command-points-6-3`）都保留，不视为重复。
- 未注明方言的注释/声明不单独成块；声明必须放在 `[经典]`（`:types/:constants/:predicates`）或 `[数值]`（`:functions`）块里。

### 4.2 `[不可落域]` 标记（冻结语法）

写在对应方言块的 `【代码】` 内，整行注释：

```text
;; 【不可落域】<rule-ref> :: <reason> :: NOTICE <section>
```

- PDDL 类块用 `;;`；RDDL 块用 `//`。行内其余位置不得夹带其他内容。
- `<rule-ref>`：规则号（如 `16.26`、`12.33`、`24.33`、`r6.1.1`、`2.2`），或整章 `chapter:<chapter-id>`（如 `chapter:5-leaders`，表示该章该方言下全部规则都落在同一顶线）。
- `<reason>`：非空、不含 `::`；须与所引 NOTICE §2.x 的条目主题一致（如 §2.2 写成 "无一等堆叠对象/动态集合基数" 一类）。
- `NOTICE <section>`：只接受 `2.x` / `2.x.y`（即 NOTICE §2 的 PDDL 天花板条目）。**引用 §1.x（自然语言问题）的标记一律不合格**；§5（数据/控制层）不是顶线，也不接受。
- 标记所在的块，其 `【方言】` 行决定该标记归属的方言（多标签块对每个标签各记一条）。
- 允许在一个块里同时有代码和标记（部分规则可编码、部分规则顶线）。
- 整格只有标记（没有代码）是合法闭合状态；该格 `present`，`unlandable` 有记录。

示例：

```text
;; 【规则】3.2/3.3 堆叠上限与同师整堆
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 【不可落域】3.2 :: PDDL 没有一等堆叠对象与动态集合计数，只能按同格/固定参数近似 :: NOTICE 2.2
;; 【不可落域】3.3 :: 同上 :: NOTICE 2.2
(:action begin-stack-check ...)
```

```text
;; 【规则】24.3 卡牌环节：非第一回合每个己方卡牌环节必须打出 1 张牌
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 【不可落域】24.33 :: classical 轨按约定裁掉 PDDL3 约束，打牌义务无法用 ADL 动作前置表达 :: NOTICE 2.6
```

> 注：上例仅示范语法；`[不可落域]` 的理由必须真实对应 NOTICE §2.x（verifier 会抽查理由与条目主题是否一致）；「不产生该类规则」不是天花板，不能当顶线理由。

### 4.3 共享声明（`_shared.rules.md`）

- `_shared.rules.md` 用同一套块文法（同样以 `;; 【规则】/【方言】/【代码】` 成块），不进 23 章矩阵；其块不参与 §2 计数。
- 现有内容：`0.0` 共享常量（骰面 `d1..d6`、roll `r1..r6`、结果常量、effect-kind、card-type）与 `0.1` `roll-face` 谓词。
- 共享声明由 track 生成器合入每个 PDDL 系轨道（classic/numeric/derived/constraints/ppddl/hddl/ma-pddl/epddl/pddl-plus）；RDDL 自包含、不合并（用自身 enum 表达对应取值并在注释说明映射）。

---

## 5. 轨道生成、块选择与替代编码（冻结口径）

### 5.1 轨道清单与目录

10 条轨道（目录名冻结）：

| track 目录 | 方言 | 输出扩展名 |
|---|---|---|
| `classical` | `[经典]` | `.pddl` |
| `numeric` | `[数值]` | `.pddl21` |
| `derived` | `[派生]` | `.pddl22` |
| `constraints` | `[约束]` | `.pddl3` |
| `ppddl` | `[随机] PPDDL` | `.ppddl` |
| `rddl` | `[随机] RDDL` | `.rddl` |
| `hddl` | `[HDDL]` | `.hddl` |
| `ma-pddl` | `[多智]` | `.ma-pddl` |
| `epddl` | `[认知]` | `.epddl` |
| `pddl-plus` | `[连续]` | `.pddl+` |

> HTN 不单独列轨：由 `hddl`（HDDL 1.0）承载；`htn/` 只是重构前的旧目录名。

- 输出位置：`domain/track/<track>/<章节>.<扩展名>`，扩展名按上表（例如 `numeric/10-combat.pddl21`、`rddl/10-combat.rddl`），**逐章生成**，一章一文件；旧 `classical/domain.pddl`、`probabilistic/domain.pddl`、`htn/README.md` 已归档到 `domain/track/_legacy_pre_rebuild/`，仅作参照，不作验收。
- 生成器必须**确定性、幂等**：同一规则源重复生成逐字节一致；按用户要求，轨道文件不写英文生成头/英文头注释（保留中文规则注释）。
- 每章每轨道必须生成（即使该格只有 `[不可落域]` 标记：此时生成只含声明层/空轨的说明文件，或按生成器约定输出带注释的占位文件；不得静默跳过）。

### 5.2 块特征集与轨道允许集

- 块特征集 `S(block)` = 其 `【方言】` 行解析出的方言集合。
- 轨道允许集 `F(track)`：

| track | F(track) |
|---|---|
| classical | {经典} |
| numeric | {经典, 数值} |
| derived | {经典, 数值, 派生} |
| constraints | {经典, 数值, 派生, 约束} |
| ppddl | {经典, 数值, PPDDL} |
| hddl | {HDDL}（+ 声明层） |
| ma-pddl | {经典, 数值, 派生, 多智} |
| epddl | {经典, 数值, 派生, 认知} |
| pddl-plus | {经典, 数值, 派生, 连续} |
| rddl | {RDDL}（自包含） |

- **选择规则**：对轨道 T，选中所有 `S(block) ⊆ F(T)` 的块，加上**声明层**（`[经典]` 的 `:types/:constants/:predicates` 块与 `[数值]` 的 `:functions` 块；`hddl` 轨道也合并声明层；`rddl` 不合并）。`[经典]` 动作块/`[数值]` 动作块因此进入 `numeric`/`derived`/`constraints`/`ppddl`/`ma-pddl`/`epddl`/`pddl-plus` 轨道；`[HDDL]` 轨道只含 HDDL 块 + 声明层。
- requirements 头由生成器按轨道 profile 合成（不要从章节块的 requirements 块手抄；规则源不写 requirements 块）。`hddl` 轨道的块若已自包含 `(define (domain ...))`（含 requirements），生成器直接采用该域，不再叠加声明层。
- 标记块不参与合并（只作闭合证据）。

### 5.3 替代编码（alternative）选择规则

1. **跨方言替代 = 按轨道自动择一**：同一条规则/同一实体名在不同方言格各有编码时（如 14-charge 的 `charge` 同时有 `[数值]` 版与 `[随机] PPDDL` 版），每轨道只选中特征集 ⊆ F(T) 的那一个；两个都 ⊆ F(T) 且同名 → **生成失败**（硬错，必须消歧；`ppddl` 轨的同名例外见 1a）。
1a. **ppddl 轨同名替代（1.1 增补）**：在 `ppddl` 轨，若同一章内 `[随机] PPDDL` 块与 `[数值]` 块定义同名 action（当前仅 14-charge 的 `charge`），视为显式替代：该轨只取 `[随机] PPDDL` 版本，省略 `[数值]` 同名动作；该规则只作用于 `ppddl` 轨，其他轨出现同名仍按第 1 条硬错。
2. **同格多动作 = 全部保留**：同一格子内用不同实体名表达同一规则（如 `assign-command-points` 与 `assign-command-points-6-3`，或 `reorganize-vedette1/2/3`）都是规范内容，不是替代，不自动去重。
3. **不以规则号去重**：生成器不按 `【规则】` 文本做任何去重/择优；规则号只用于 `[不可落域]` 引用与人工审计。
4. **禁止隐式择优**：没有「后写覆盖先写」「标签多的优先」「注释掉的忽略」之类的规则；所有消歧靠显式标签/特征集或改名。
5. **实体唯一性**：同一轨道内，合并后的顶层实体名（action/derived/function/type/constant/predicate/task/method）不得重复；重复即生成失败并列出冲突块。
6. 本轮不新增「同一格内二选一」的语法（如 `【选用】`）；如确有需要，走 §11 修订，不私自发明。

### 5.4 共享常量合并

- 生成器把 `_shared.rules.md` 的 `[经典]` 声明（`:constants`、`:predicates`）与 `[数值]` 声明合入每个 PDDL 系轨道；如某章声明块重复声明了共享常量**且类型完全一致**（历史遗留：23-weather），生成器按名字去重；**类型/种类不一致即报错**。
- 新增共享常量只允许加在 `_shared.rules.md`；不要在章节文件里再声明已在 `_shared` 出现的名字。
- 生成顺序：声明层（`_shared` 在前、章节在后，按块出现顺序）→ 规则块按源文件顺序 → 标记不输出。轨道内实体顺序不保证语义顺序，只保证确定性。

---

## 6. 共享常量政策

1. **归属**：跨 ≥2 章使用、或任何 `[随机]` 块需要的对象常量——骰面（`d1..d6 - die-face`）、roll（`r1..r6 - roll` + `(roll-face ?r - roll ?d - die-face)`）、战斗结果（`Ae Ar Ar2 Ar3 Dr Dr2 Dr3 Dr4 De Ex Sk R1 S R2 Pr Pr1 Pr2 OR ArStar DrStar - result`）、天气/地形 effect-kind 常量（`los-adj` … `extinguishes-fire`）、卡牌类型（`mode tactical game arrival march leader-card - card-type`）——**只能**在 `_shared.rules.md` 声明。
2. **命名**：PDDL 对象名小写、连字符，不以数字开头、不带 `*`。规则原文里的 `1R/2R` 映射为 `R1/R2`，`Ar*/Dr*` 映射为 `ArStar/DrStar`；`Ae/Ar/De/Ex` 等按 `_shared` 的 `result` 常量表。不得新增同义别名。
3. **章节私有常量**：仅本章使用的常量放本章 `[经典]` 声明块的 `(:constants ...)`（如 2-rules-chain 的 phase 常量 `d1-weather …`、`r-weather …`）；不得与 `_shared` 名字冲突。
4. **跨方言一致性**：`[随机] PPDDL`/`[多智]`/`[认知]`/`[HDDL]`/`[连续]` 块复用同一常量名；RDDL 自包含，用 enum 值表达（如 `result : { Ae, Ar, ... };`），取值名与 `_shared` 一一对应并在块注释写明映射。
5. **修改流程**：新增/改名共享常量 → 先改 `_shared.rules.md` → 在契约变更记录登记 → 重生成全部轨道并跑验收门禁；不允许章节侧先行私造、再回流。
6. **类型口径**：`:types` 全局定义在每章 `[经典]` 声明块（由规则源现状决定）；新增类型属契约变更，需同步所有 23 章的声明块（生成器可做但先修订契约）。

---

## 7. NOTICE 分类与悬置口径（冻结）

| 类别 | NOTICE 位置 | 是否阻塞闭环 | 代码里怎么写 |
|---|---|---|---|
| 自然语言规则问题（歧义/缺并列/时序未定义） | §1.1–§1.13（列表冻结，可追加） | **否（悬置）** | 采用保守解释写代码；块注释写 `; NOTICE §1.x 悬置：<下标>`；**不得**写 `[不可落域]`；**不得**把整格标不可落域 |
| PDDL 方言天花板 | §2.1–§2.9 | **是**（必须显式） | 在受影响方言块里写 `;; 【不可落域】<rule-ref> :: <reason> :: NOTICE 2.x` |
| 数据层/控制层（不是不可落域） | §5.1–§5.3 | 否（由问题文件/控制层提供） | 代码消费相应问题数据/阶段谓词；块注释注明接口 |

- **新增自然语言问题**：实现中发现新歧义 → 不猜、不阻塞；在块注释写 `NOTICE §1.x 悬置`（临时用 `§1.14+` 编号），并报给 architect 追加到 NOTICE §1；不得自行写成 §2 天花板。
- **新增 PDDL 天花板**：必须有 NOTICE §2 新条目才能被 `[不可落域]` 引用；`[不可落域]` 引用不存在的条目 = 验收失败。
- 顶层 `NOTICE.md` 已加「§0 冻结口径」段，其表格与本节一致。

---

## 8. 控制层与问题数据接口（冻结清单）

以下**不是**「不可落域」，而是域外边界；由问题文件与控制层提供（NOTICE §5 为准）：

- **问题数据**：`weather-effect`、`crt`/`melee`/`bomb-table`/`charge-table` 表项、`terrain-cost`、`strength`、`printed-av`、`av`、`distance`、`entry-distance`、`march-speed`、`march-route-step`、`full-strength-count`、`morale-level`、`casualty-marker`、`formation-of`、`parent`、`train-formation`、`train-serves`、`small-formation`、`card-type`、`inf-mp`/`cav-mp`/`vp`、`in-deck`/`in-hand`/`first-round`/`reward-card`、`fire`/`weather`/`hidden`/`revealed` 初值。
- **控制层阶段信号**（由控制循环在其时机置真、域内 `begin-*`/`end-*` 动作消费并清理，冻结列表）：
  `phase-command-start`、`phase-move-start`、`phase-supply-check`、`phase-command-move-start`、`phase-day-start`、`phase-night-distribution`、`phase-night-move-start`、`phase-card-start`、`phase-card-end`、`phase-combat-start`、`phase-pre-retreat-end`、`phase-turn-end`。
  以及控制层在回复/重组环节置的 `phase-recovery-start`、`phase-reorg-start`（22 章已使用）。
- **控制层职责**：阶段顺序驱动（2 的规则链/夜晚顺序）、查表（d6+列→结果）、预计算（最短路/最近格/距离）、随机源（骰点、洗牌、抽牌、天气持续）、隐藏信息维护与揭示/重隐（8/20/24）、轨迹约束/规范条件检查（PDDL3 约束、强制出牌等）。
- **控制层验收**：控制层测试必须覆盖冻结的阶段信号表（置真→`begin-*` 消费→清理）与每一类问题数据读取；控制层不是 PDDL 域的一部分，不参与方言 lint，但参与端到端验证。

---

## 9. 验收门槛（Final Acceptance Gates）

独立验证（verifier ≠ 实现者）按下列门槛逐项取证；全部通过才算闭环。命令以现有 `tools/rule_source.py` 为准；标注「待建」的由 track 生成器/验证任务交付且必须先于验证落地。

| # | 门槛 | 检查 | 证据（命令/产物） | 阻塞 |
|---|---|---|---|---|
| G1 | 源文法完整 | 23 章 + `_shared` 均过 `validate`：header_ok、块结构、非空、括号配平、合法标签、标记语法合规 | `python tools/rule_source.py validate domain/chapter` 退出码 0 | 是 |
| G2 | 矩阵闭合 | `triage` 输出：23 行每行 `required_missing == []`、`optional == []`，每格至少一个带该标签的块 | `python tools/rule_source.py triage domain/chapter --json-out … --md-out …`；triage.json 断言 | 是 |
| G3 | 标记纪律 | 每条 `[不可落域]` 引用的 NOTICE §2.x 在 NOTICE.md 存在；无 §1.x 引用；`unlandable` 计数与源内标记数一致；自然语言问题未被标为不可落域 | 脚本核对 `NOTICE.md` 标题集合 + triage.json `unlandable` | 是 |
| G4 | 方言 profile 纯度（待建） | 每个块对其每个标签满足 §3 的允许/禁止（按轨道特征集与关键字/顶层形式 lint；HDDL/MA-PDDL/EPDDL/RDDL 结构检查；派生无递归、PPDDL 必有 probabilistic、HDDL 必有 task/method、多智必有 `:agents`+`:agent`、认知必有 `:mep`+`:act_type`/`:observers`、连续必有 event/process/durative、约束必有 `:constraints`、RDDL 自包含 domain+instance） | `python tools/validate_dialects.py domain/chapter`（待建）退出码 0 | 是 |
| G5 | 轨道生成（生成器已实现；独立 profile 语法检查待补） | 10 条轨道 × 23 章均生成；确定性幂等；轨道文件不写英文生成头；无实体重名冲突；HDDL 自包含规则、RDDL 自包含规则、声明层合并与 shared 去重生效；生成物逐章过各自 profile 语法检查 | `python tools/gen_tracks.py --check` 退出码 0；重跑逐字节一致 | 是 |
| G6 | 语义抽检（独立） | 每方言至少抽 2 章做语义对照（规则原文↔块）；重点核 `[不可落域]` 理由与 NOTICE §2 对应、悬置项用保守解释且注明 §1；核共享常量未被章节私造 | 验证报告（独立探针/人工对照 + 机器 grep 证据） | 是 |
| G7 | 控制层（待建） | 冻结阶段信号表全覆盖；`begin-*` 消费清理测试；问题数据读取测试 | `python tools/test_control.py`（待建）或等价测试集 | 是 |
| G8 | 文档同步 | README / NOTICE / triage / backlog / 契约版本一致；`_shared` 常量表与各轨道实际引用一致 | grep + 人工核对 | 是 |

**完成定义（DoD）**：G1–G8 全绿 + triage.json 全 23 行 `required_missing == []` 且 `unlandable` 每条有 §2.x 依据 + 独立验证报告签字。任一方言轨道缺失、任一格静默为空、或 `[不可落域]` 无 NOTICE 依据 → 未闭环。

---

## 10. 工作分解与归属（backlog 口径）

| 归属 | 方言格 | 冻结时缺失（2026-12-28 快照） |
|---|---|---:|
| `ppddl`（t2） | `[随机] PPDDL`、`[约束]`、`[连续]`，及剩余 `[数值]`/`[派生]` | 14 + 17 + 22 + 1 + 7 = **61** |
| `rddl`（t4→t5） | `[随机] RDDL` | **23** |
| `hddl`（t6） | `[HDDL]` | **22** |
| `ma-pddl`（t7） | `[多智]` | **22** |
| `epddl`（t3） | `[认知]` | **23** |
| baseline | `[经典]` | 0（全 23 已有；仅回归维护） |
| `tools/gen_tracks.py`（2026-12-28 已实现 10 轨道 × 23 章输出；独立校验器待建） | 10 轨道 × 23 章输出、校验器 | 基础设施 |
| （待建）控制层 | 阶段信号/查表/预计算/随机/隐藏信息 | 基础设施 |
| （待建）独立验证 | G1–G8 | 独立 |

- 合计缺失 **151** 格（present 79 格；已含 `[连续]` 仅 8-hidden 1 章、`[随机] PPDDL` 9 章）。`dialect-backlog.md` 由 `python tools/rule_source.py backlog domain/chapter --md-out …` 生成，是执行清单；本表只作快照。
- **每格完成 = 代码块通过 G1/G4 或 `[不可落域]` 标记通过 G3**；不接受「只写 TODO 注释」「只改 README」。
- 顺序约束：t2–t7 均依赖 t1（本契约）；track 生成器/控制层/验证的卡由 captain 另派。`rddl` 先做 `10-combat` 试点（同一契约，不做例外）。
- 现有缺口的具体工作项见 `dialect-backlog.md` §1–§3；另有两条清理项：① 23-weather 声明块重复共享常量，生成器去重（无需改源，若改源由 ppddl 负责并跑 G1）；② `[多智]` 现有 6-command 块只有两条 agent 动作，需按本章其余动作补齐 agent 版或说明共享动作（ma-pddl 负责）。

---

## 11. 变更与修订

- 本契约已冻结。实现者不得自行修改口径、不得「顺手」新增标签或去掉门槛。
- 需要修订契约（新方言语法子集、新共享常量、新 NOTICE §2 条目、G 门槛变化）时：报给 architect → architect 在本文档增补并升版本号（`1.0 → 1.1`）→ 在下面变更记录登记 → 再继续。
- 发现自然语言歧义 → 按 §7 悬置流程，不算修订门槛。
- 发现 NOTICE §1 某条实际是 PDDL 天花板（或反之）→ 报 architect 在 NOTICE 内迁移条目并更新 §7 表。

### 变更记录

| 版本 | 日期 | 变更 |
|---|---|---|
| 1.0 | 2026-12-28 | 首次冻结：23×10 全 required 矩阵；10 方言版本/profile；源块文法与 `[不可落域]` 标记语法；轨道选择与替代编码；共享常量政策；NOTICE 悬置/天花板口径；验收门槛 G1–G8；归属与 backlog 口径。 |
| 1.1 | 2026-12-28 | 按用户指令：10 条 track 使用各自最终扩展名（§5.1）；`ppddl` 轨新增 [数值]/[PPDDL] 同名 `charge` 取 PPDDL 版的显式替代（§5.3 1a）；G5/§10 标注生成器已实现；新增 `tools/gen_tracks.py` 输出 10×23 文件，RDDL 已过 RDDLSim `DynamicValidator`，其他方言独立 profile 语法检查仍待补；13-artillery 两个使用 `distance` 的动作由 `[经典]` 改标 `[数值]`（生成轨道前的 profile 纯度修正）；目录重命名：`01-按track裁方言`→`track`、`02-按章模块`→`chapter`；测试项目下规则相关文件收拢到规则根目录；`chapter` 每个 `【代码】` 块增加“规则主干”注释（不改变块文法与 230 格计数）；按用户要求删除轨道文件头英文注释，轨道只保留中文规则注释/源内注释。 |
