# -*- coding: utf-8 -*-
"""Append the [认知] E-PDDL block to each chapter source (t3 / epddl).

Append-only: never rewrites existing content. Each block is a full
`;; 【规则】/;; 【方言】/;; 【代码】` unit as frozen by DIALECT-CLOSURE-CONTRACT.md.
"""
import sys
import io
import hashlib
from pathlib import Path

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8")

ROOT = Path(r"D:\Codes\XuanCe\测试项目_孤注一掷\WDSMP_Napolean_Last_Gamble_V1.0.0")
SRC = ROOT / "domain" / "chapter"

HEAD = """; ============================================================
; E-PDDL 认知层（Fabiano et al. 2021, arXiv:2107.08739；本工程 profile）
; requirements: :strips :negative-preconditions :typing :conditional-effects :mep
;   （requirements 由 epddl 轨道合成；本块不写 :requirements/:types/:predicates 声明）
; Agent: agent 为 E-PDDL 内建对象类型；agent 常量 red/blue 由问题实例 (:agent red blue) 给出。
; 模态: [?i]φ = agent ?i 知道 φ（只冻结个体知识算子；共同知识本轮不作必需项）。
; 观察层语义:
;   - [经典]/[数值]/[派生] 块中未写 :act_type 的动作在 epddl 轨道默认 ontic + public；
;   - sensing: 仅执行者 fully observant（私有地获得 effect 中的结果）；正在观察的
;     他人 (looking ?j) 为 partial observer（知道动作发生、不知道结果）；
;   - announcement: 执行者把已知命题公开，观察者据此更新知识；
;   - (looking ?i - agent) 是 E-PDDL 注意力谓词，按契约 §3 D09 的观察者公式使用。
"""

TAIL = """; ============================================================
"""

# rule line title, comment body (observation/knowledge semantics), markers, actions
CHAPTERS = {}

CHAPTERS["2-rules-chain"] = (
    "2-rules-chain 认知层 — 阶段链的公开知识（announcement / sensing / 知识前提推进）",
    """\"\"\"
; 本章内容:
;   - 2.0 规则链的当前阶段 (phase ?p) 与 next 链是双方的公共知识；next 由 [派生] 块给出。
;   - 阶段推进由控制层阶段信号驱动（NOTICE §5.2 接口，不是不可落域）。
;   - 本块用 announcement 公告当前阶段，用 sensing 观察当前阶段，
;     并用 [?i](next ?p ?q) 知识前提约束推进（执行者知道下一步才推进）。
; 悬置: 本章无新增自然语言歧义。
\"\"\"""",
    "",
    """(:action announce-phase
  :act_type announcement
  :parameters (?i - agent ?p - phase)
  :precondition (and
    (phase ?p)
    ([?i] (phase ?p)))
  :effect (phase ?p)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action sense-current-phase
  :act_type sensing
  :parameters (?i - agent ?p ?q - phase)
  :precondition (and
    (phase ?p)
    (next ?p ?q)
    ([?i] (next ?p ?q)))
  :effect (phase ?p)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action advance-announced-phase
  :act_type ontic
  :parameters (?i - agent ?p ?q - phase)
  :precondition (and
    (phase ?p)
    (next ?p ?q)
    ([?i] (next ?p ?q)))
  :effect (and
    (not (phase ?p))
    (phase ?q))
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
""",
)

CHAPTERS["3-stacking"] = (
    "3-stacking 认知层 — 堆叠组成与军官在场是阶段末可观察/可公告的信息",
    """\"\"\"
; 本章内容:
;   - 3.1 堆叠上限只在阶段末检查；phase-end 由控制层阶段信号置真（NOTICE §5.2）。
;   - stack-legal / same-division-hex / no-vehicle-stack 是 [派生] 的公共规则，
;     由公开的位置事实与问题数据给出；本块让 agent 私有观察“某单位在某格”
;     “该格有军官”，并把堆叠组成公开宣告。
;   - 3.2/3.3 的动态堆叠基数与集合聚合是 E-PDDL 固定对象模型表达不了的
;     方言天花板（见下方标记，引 NOTICE §2.2）。
; 悬置: 本章无新增自然语言歧义。
\"\"\"""",
    """;; 【不可落域】3.2 :: 同格堆叠上限与同师整堆需要动态堆叠集合、集合基数与聚合，E-PDDL 没有一等堆叠/集合对象，只能用同格谓词与问题数据近似 :: NOTICE 2.2
;; 【不可落域】3.3 :: 浮桥/辎重车“不能与任何类型单位同格”要对同格全部单位做动态集合判定，E-PDDL 无法聚合计数 :: NOTICE 2.2
""",
    """(:action announce-stack-composition
  :act_type announcement
  :parameters (?i - agent ?u - unit ?h - hex)
  :precondition (and
    (phase-end)
    (in ?u ?h)
    ([?i] (in ?u ?h)))
  :effect (in ?u ?h)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action sense-in-stack
  :act_type sensing
  :parameters (?i - agent ?u - unit ?h - hex)
  :precondition (and
    (in ?u ?h)
    ([?i] (phase-end)))
  :effect (in ?u ?h)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action sense-officer-present
  :act_type sensing
  :parameters (?i - agent ?h - hex)
  :precondition (and
    (phase-end)
    ([?i] (phase-end)))
  :effect (has-officer ?h)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
""",
)

CHAPTERS["4-zoc"] = (
    "4-zoc 认知层 — 控制区由公开位置派生；单位位置可感知、可公告",
    """\"\"\"
; 本章内容:
;   - zoc / ezoc / must-stop / vehicle-blocked / leader-blocked 是 [派生] 公共规则，
;     由公开的 (at ...) / (side-of ...) 与问题数据派生（4.31/4.32 的进入限制随之为公共知识）。
;   - 本块让单个 agent 私有观察单位位置，并公开宣告位置。
;   - 4.4 阶段末“处于敌方控制区的战斗单位必须已进攻”是规范性检查，
;     由控制层/规范条件检查（NOTICE §5.2，不是不可落域）。
; 悬置: 本章无新增自然语言歧义。
\"\"\"""",
    "",
    """(:action announce-unit-position
  :act_type announcement
  :parameters (?i - agent ?u - unit ?h - hex)
  :precondition (and
    (at ?u ?h)
    ([?i] (at ?u ?h)))
  :effect (at ?u ?h)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action sense-unit-position
  :act_type sensing
  :parameters (?i - agent ?u - unit ?s - side ?h - hex)
  :precondition (and
    (at ?u ?h)
    (side-of ?u ?s)
    ([?i] (active ?s)))
  :effect (at ?u ?h)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
""",
)

CHAPTERS["5-leaders"] = (
    "5-leaders 认知层 — 将领风险/去向的感知与公告（随机掷骰的边界见标记）",
    """\"\"\"
; 本章内容:
;   - leader-at-risk / leader-retreat-pending / captured / off-map 是状态事实；
;     “将领被俘”只有观察者知道，本块用 sensing 观察风险、announcement 公告被俘。
;   - 5.42 的“5/6 随堆叠撤退、1/6 被俘”是随机掷骰：E-PDDL 无概率效果，
;     骰点结果只能由控制层作为公开事件/问题数据给出（NOTICE §2.8 标记）。
;   - 5.23/5.3/5.41 的将领-编制-堆叠组合需要动态集合与聚合（NOTICE §2.2 标记）。
; 悬置: 本章无新增自然语言歧义。
\"\"\"""",
    """;; 【不可落域】5.23 :: 将领、编制与战后推进的组合需要动态堆叠集合与聚合，E-PDDL 固定对象模型无法表达 :: NOTICE 2.2
;; 【不可落域】5.3 :: 将领与编制的指挥/堆叠关系依赖动态集合身份，E-PDDL 只能用固定对象与同格谓词近似 :: NOTICE 2.2
;; 【不可落域】5.41 :: 与己方战斗单位堆叠的将领撤退/战后推进需要动态堆叠身份与集合聚合，E-PDDL 无法表达 :: NOTICE 2.2
;; 【不可落域】5.42 :: 将领撤退检定是 5/6 与 1/6 的随机掷骰结果，E-PDDL 没有概率效果，只能由控制层作为公开事件提供 :: NOTICE 2.8
""",
    """(:action announce-leader-fate
  :act_type announcement
  :parameters (?i - agent ?l - leader)
  :precondition (and
    (captured ?l)
    ([?i] (captured ?l)))
  :effect (captured ?l)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action sense-leader-at-risk
  :act_type sensing
  :parameters (?i - agent ?l - leader ?h - hex)
  :precondition (and
    (at ?l ?h)
    (is-commander ?l)
    ([?i] (is-commander ?l)))
  :effect (leader-at-risk ?l)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action order-leader-retreat-check
  :act_type ontic
  :parameters (?i - agent ?l - leader ?h - hex)
  :precondition (and
    (leader-at-risk ?l)
    (at ?l ?h)
    (not (captured ?l))
    ([?i] (leader-at-risk ?l)))
  :effect (leader-retreat-pending ?l)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
""",
)

CHAPTERS["6-command"] = (
    "6-command 认知层 — 指挥状态（in-command/out-of-command）的感知与公开",
    """\"\"\"
; 本章内容:
;   - in-command / out-of-command / passed / failed / checked 是状态事实；
;     6.2 的指令状态是双方可见的公共信息（本块用 sensing + announcement 建模）。
;   - 6.1/6.4 的整师堆叠、道路行军纵队与指挥链需要动态集合与聚合（NOTICE §2.2 标记）。
;   - 6.31/6.32 的主动性检定是 D6 随机结果（AV/6）；E-PDDL 无概率效果，
;     骰点结果只能由控制层作为公开事件/感知结果给出（NOTICE §2.8 标记）。
; 悬置: 本章无新增自然语言歧义。
\"\"\"""",
    """;; 【不可落域】6.1 :: 整师堆叠、道路行军纵队与指挥链需要动态堆叠集合与集合聚合，E-PDDL 固定对象模型无法表达 :: NOTICE 2.2
;; 【不可落域】6.4 :: 整师堆叠与道路行军纵队的动态集合判定无法用 E-PDDL 固定对象/聚合表达 :: NOTICE 2.2
;; 【不可落域】6.31 :: 军官主动性检定是 D6 随机掷骰（AV/6），E-PDDL 无概率效果，结果只能由控制层作为公开事件提供 :: NOTICE 2.8
;; 【不可落域】6.32 :: 战斗单位主动性检定是 D6 随机掷骰（AV/6），E-PDDL 无概率效果，结果只能由控制层作为公开事件提供 :: NOTICE 2.8
""",
    """(:action announce-in-command
  :act_type announcement
  :parameters (?i - agent ?x - object)
  :precondition (and
    (phase-command)
    (in-command ?x)
    ([?i] (in-command ?x)))
  :effect (in-command ?x)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action sense-command-status
  :act_type sensing
  :parameters (?i - agent ?x - object)
  :precondition (and
    (phase-command)
    ([?i] (phase-command)))
  :effect (in-command ?x)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
""",
)

CHAPTERS["7-movement"] = (
    "7-movement 认知层 — 移动/道路行军状态的公开与可观察性",
    """\"\"\"
; 本章内容:
;   - road-march / moved / march-step-allowed 等移动状态是双方可见的；
;     本块用 sensing 观察可走的一步、用 announcement 公开宣告进入道路行军。
;   - 7.53/7.55 的道路行军堆叠/纵队限制需要动态堆叠集合（NOTICE §2.2 标记）。
;   - 7.6 桥梁/浮桥的边相关通行代价需要按边与单位类型选择，数值条件效果难以表达
;     （NOTICE §2.4 标记）。
; 悬置: 本章无新增自然语言歧义。
\"\"\"""",
    """;; 【不可落域】7.53 :: 道路行军的堆叠/纵队限制需要动态堆叠集合与基数，E-PDDL 固定对象模型无法表达 :: NOTICE 2.2
;; 【不可落域】7.55 :: 道路行军的纵队限制需要对同格/同路单位做动态集合判定，E-PDDL 无法聚合 :: NOTICE 2.2
;; 【不可落域】7.6 :: 桥梁/浮桥的通行代价随边、单位类型与是否道路行军而变，PDDL 数值效果缺少通用条件选择，E-PDDL 不能精确表达 :: NOTICE 2.4
""",
    """(:action announce-road-march
  :act_type announcement
  :parameters (?i - agent ?u - unit)
  :precondition (and
    (road-march ?u)
    ([?i] (road-march ?u)))
  :effect (road-march ?u)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action sense-move-option
  :act_type sensing
  :parameters (?i - agent ?u - unit ?from ?to - hex)
  :precondition (and
    (phase-move)
    (at ?u ?from)
    ([?i] (phase-move)))
  :effect (march-step-allowed ?u ?from ?to)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
""",
)

CHAPTERS["8-hidden"] = (
    "8-hidden 认知层 — 隐藏/可见单位的观察、展示与重隐（E-PDDL 承载 8/20/24 的隐藏语义）",
    """\"\"\"
; 本章内容:
;   - 隐藏信息由 [认知] 承载：hidden / revealed 是状态，visible / los 是 [派生] 公共规则；
;     完全可观察方言（经典/数值/派生/约束/PPDDL/RDDL/HDDL/多智/连续）无法表达 8.1/8.2/8.3，
;     在那里按 NOTICE §2.1 处理。§2.1 不适用于 [认知] 轨道本身。
;   - 本块: sensing-hidden-unit 让执行者私有观察“某单位是否隐藏”；
;     announce-reveal 公告展示；reveal-by-sight / rehide-by-observation 把 8.3/8.5
;     的展示与重隐写成带知识前提的 ontic 动作（时机由控制层阶段信号触发，NOTICE §5.2）。
;   - 8.2 遮盖算子的“最上面单位”需要动态堆叠身份（NOTICE §2.2 标记）。
;   - 8.3 侦察表的概率展示是隐藏随机观察（NOTICE §2.8 标记）。
; 悬置: 本章无新增自然语言歧义。
\"\"\"""",
    """;; 【不可落域】8.2 :: 遮盖算子的“最上面单位”与堆叠身份需要动态堆叠集合，E-PDDL 固定对象模型没有一等堆叠对象 :: NOTICE 2.2
;; 【不可落域】8.3 :: 侦察表对隐藏单位的展示是隐藏随机观察（掷骰/查表）；E-PDDL 的 sensing 只处理可观察命题，没有概率效果，结果只能由控制层提供 :: NOTICE 2.8
""",
    """(:action announce-reveal
  :act_type announcement
  :parameters (?i - agent ?u - unit)
  :precondition (and
    (revealed ?u)
    ([?i] (revealed ?u)))
  :effect (revealed ?u)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action sense-hidden-unit
  :act_type sensing
  :parameters (?i - agent ?u - unit ?h - hex)
  :precondition (and
    (at ?u ?h)
    (hidden ?u)
    ([?i] (at ?u ?h)))
  :effect (hidden ?u)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action reveal-by-sight
  :act_type ontic
  :parameters (?i - agent ?u - unit ?h - hex)
  :precondition (and
    (hidden ?u)
    (at ?u ?h)
    (phase-combat-start)
    (visible ?u)
    ([?i] (phase-combat-start)))
  :effect (and
    (not (hidden ?u))
    (revealed ?u))
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action rehide-by-observation
  :act_type ontic
  :parameters (?i - agent ?u - unit)
  :precondition (and
    (revealed ?u)
    (phase-combat-end)
    (not (visible ?u))
    ([?i] (phase-combat-end)))
  :effect (and
    (not (revealed ?u))
    (hidden ?u))
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
""",
)

CHAPTERS["9-expulsion"] = (
    "9-expulsion 认知层 — 驱逐的揭示（9.12 双方展示相关单位）与结果感知",
    """\"\"\"
; 本章内容:
;   - expelled / hidden / revealed / must-attack 是状态事实（9.12 驱逐时双方展示相关单位）；
;     本块用 sensing 观察驱逐结果、announcement 公告，并把 9.12 的展示写成
;     带知识前提的 ontic 动作 reveal-on-expel-attempt。
;   - 9.11/9.12 的多方格控制区与防御战斗力聚合需要动态集合与聚合
;     （NOTICE §2.2 标记）。
; 悬置: 本章无新增自然语言歧义。
\"\"\"""",
    """;; 【不可落域】9.11 :: 多方格控制区与“至该格所有单位战斗力之和”的防御聚合需要动态集合与求和，E-PDDL 固定对象模型无法表达 :: NOTICE 2.2
;; 【不可落域】9.12 :: 驱逐判定依赖对同格全部单位战斗力的动态聚合，E-PDDL 没有集合/求和运算 :: NOTICE 2.2
""",
    """(:action announce-expelled
  :act_type announcement
  :parameters (?i - agent ?d - unit)
  :precondition (and
    (expelled ?d)
    ([?i] (expelled ?d)))
  :effect (expelled ?d)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action sense-expelled
  :act_type sensing
  :parameters (?i - agent ?d - unit ?h - hex)
  :precondition (and
    (at ?d ?h)
    (phase-move)
    ([?i] (phase-move)))
  :effect (expelled ?d)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action reveal-on-expel-attempt
  :act_type ontic
  :parameters (?i - agent ?u ?d - unit ?h ?he - hex ?s - side)
  :precondition (and
    (phase-move)
    (at ?u ?h)
    (at ?d ?he)
    (adjacent ?h ?he)
    (side-of ?u ?s)
    (not (side-of ?d ?s))
    ([?i] (at ?u ?h)))
  :effect (and
    (not (hidden ?u))
    (revealed ?u)
    (not (hidden ?d))
    (revealed ?d))
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
""",
)

CHAPTERS["10-combat"] = (
    "10-combat 认知层 — 进攻宣告/掷骰结果的观察与公开",
    """\"\"\"
; 本章内容:
;   - declared / engaged / resolved / no-pursuit 是状态事实；10.3 的进攻宣告是公开的，
;     10.4 的 D6 骰点结果由 [随机] PPDDL 块枚举，在本轨道只能作为观察结果。
;   - 本块用 announcement 公开宣告进攻、sensing 观察是否已结算/已宣告，
;     并给出带知识前提的 declare-attack-knowingly（执行者知道自己已接触目标）。
;   - 10.2 战前撤退先后手与 10.31 阶段末强制进攻检查由控制层阶段信号驱动（NOTICE §2.7）。
;   - 10.33 多格/多堆叠战斗需要动态集合聚合（NOTICE §2.2）。
;   - 10.4 D6 随机结果 E-PDDL 无概率效果（NOTICE §2.8）。
; 悬置: 本章无新增自然语言歧义。
\"\"\"""",
    """;; 【不可落域】10.2 :: 战前撤退的先后手顺序与展示/撤退窗口由控制层阶段信号驱动，E-PDDL 没有自动事件引擎 :: NOTICE 2.7
;; 【不可落域】10.31 :: 阶段末强制进攻的自动检查没有事件引擎，只能由控制层阶段信号触发与检查 :: NOTICE 2.7
;; 【不可落域】10.33 :: 多格/多堆叠战斗（最多 6 个进攻堆叠、堆叠整体进攻、一个堆叠进攻多个目标）需要动态堆叠集合与聚合，E-PDDL 无法表达 :: NOTICE 2.2
;; 【不可落域】10.4 :: 战斗结算的 D6 掷骰是随机结果，E-PDDL 没有概率效果，只能由控制层作为公开事件提供 :: NOTICE 2.8
""",
    """(:action announce-attack-declaration
  :act_type announcement
  :parameters (?i - agent ?a ?d - unit ?ha ?hd - hex)
  :precondition (and
    (phase-combat)
    (declared ?a ?d)
    (at ?a ?ha)
    (at ?d ?hd)
    ([?i] (declared ?a ?d)))
  :effect (declared ?a ?d)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action observe-combat-roll
  :act_type sensing
  :parameters (?i - agent ?a ?d - unit)
  :precondition (and
    (engaged ?a ?d)
    ([?i] (declared ?a ?d)))
  :effect (resolved ?a ?d)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action declare-attack-knowingly
  :act_type ontic
  :parameters (?i - agent ?a ?d - unit ?ha ?hd - hex)
  :precondition (and
    (phase-combat)
    (at ?a ?ha)
    (at ?d ?hd)
    (in-contact ?a ?d)
    (not (declared ?a ?d))
    ([?i] (in-contact ?a ?d)))
  :effect (and
    (declared ?a ?d)
    (engaged ?a ?d))
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
""",
)

CHAPTERS["11-combat-mods"] = (
    "11-combat-mods 认知层 — 近卫押上/士气惩罚的感知与公告",
    """\"\"\"
; 本章内容:
;   - committed / guard / guard-infantry / guard-morale-pending 等是状态事实；
;     本块用 sensing 观察己方近卫是否已押上/某单位是否近卫步兵，
;     用 announcement 公告待结算的编制士气惩罚。
;   - 11.1/11.2/11.4 的 +50%、减半、加倍、列修正需要取整与派生数值，
;     E-PDDL 不能精确表达（NOTICE §2.3 标记）。
; 悬置: 本章无新增自然语言歧义。
\"\"\"""",
    """;; 【不可落域】11.1 :: 地形战斗力修正（+50%、减半、加倍）需要向下取整/浮点运算，E-PDDL 数值语言没有 floor/ceil/mod 与派生数值函数 :: NOTICE 2.3
;; 【不可落域】11.2 :: 兵种协同修正需要按比例缩放与取整，E-PDDL 没有 floor/ceil 与派生数值函数 :: NOTICE 2.3
;; 【不可落域】11.4 :: 拿破仑的列修正需要倍率与取整，E-PDDL 数值语言无法精确表达 :: NOTICE 2.3
""",
    """(:action announce-guard-morale-pending
  :act_type announcement
  :parameters (?i - agent ?f - formation)
  :precondition (and
    (guard-morale-pending ?f)
    ([?i] (guard-morale-pending ?f)))
  :effect (guard-morale-pending ?f)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action sense-guard-commitment
  :act_type sensing
  :parameters (?i - agent ?s - side)
  :precondition (and
    (phase-combat)
    ([?i] (phase-combat)))
  :effect (committed ?s)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action sense-guard-infantry
  :act_type sensing
  :parameters (?i - agent ?u - unit ?s - side)
  :precondition (and
    (side-of ?u ?s)
    ([?i] (phase-combat)))
  :effect (guard-infantry ?u)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
""",
)

CHAPTERS["12-combat-result"] = (
    "12-combat-result 认知层 — 战斗结果/撤退/推进的观察与公开",
    """\"\"\"
; 本章内容:
;   - engaged / resolved / retreat-pending / advance-pending / waiting 是状态事实；
;     本块用 sensing 观察战斗是否已结算、announcement 公告撤退与推进待结算。
;   - 12.1 Ex“至少一半”与结果表取整需要 floor/ceil（NOTICE §2.3 标记）。
;   - 12.2 近战 2D6 36 支随机结果与 12.3.4 无路可退的 50/50 掷骰是随机结果
;     （NOTICE §2.8 标记）。
;   - 12.4 战后推进的堆叠限制需要动态堆叠集合（NOTICE §2.2 标记）。
;   - 12.34 部分撤退路径被挡/包围需要路径搜索与最短路（NOTICE §2.5 标记）；
;     12.3 结果处理/撤退/推进的自动顺序由控制层阶段信号驱动（NOTICE §2.7 标记）。
; 悬置（NOTICE §1，保守解释，不写 [不可落域]）:
;   - §1.10 12.1/12.2：Ex 的失血分配与 Ar*/Dr* 转近战的优先级未定；
;     保守解释：apply-result 把 Ex 简化成双方结算，Ar*/Dr* 按表结果直接执行。
;   - §1.12 12.32/12.33：侦骑移开与过桥掷骰的主语/阈值未完全展开；
;     保守解释：按 12.31 的 retreat-blocked 判定，过桥沿用数值动作。
\"\"\"""",
    """;; 【不可落域】12.1 :: Ex“至少一半”及结果表取整需要 floor/ceil 与派生数值函数，E-PDDL 数值语言无法精确表达 :: NOTICE 2.3
;; 【不可落域】12.2 :: 近战表 2D6 的 36 支随机结果需要概率效果，E-PDDL 没有概率，结果只能由控制层提供 :: NOTICE 2.8
;; 【不可落域】12.3 :: 战斗结果、撤退与推进的自动处理顺序由控制层阶段信号驱动，E-PDDL 没有自动事件引擎 :: NOTICE 2.7
;; 【不可落域】12.3.4 :: 无路可退的 50/50 消灭/等待回复掷骰是随机结果，E-PDDL 没有概率效果 :: NOTICE 2.8
;; 【不可落域】12.4 :: 战后推进不能超过堆叠、受堆叠限制需要动态堆叠集合与基数，E-PDDL 无法表达 :: NOTICE 2.2
;; 【不可落域】12.34 :: 部分撤退路径被挡/包围的判定需要图搜索与最短路，派生谓词不能递归且没有内建路径搜索 :: NOTICE 2.5
""",
    """(:action announce-retreat-pending
  :act_type announcement
  :parameters (?i - agent ?u - unit)
  :precondition (and
    (retreat-pending ?u)
    ([?i] (retreat-pending ?u)))
  :effect (retreat-pending ?u)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action observe-combat-result
  :act_type sensing
  :parameters (?i - agent ?a ?d - unit ?ha ?hd - hex)
  :precondition (and
    (engaged ?a ?d)
    (at ?a ?ha)
    (at ?d ?hd)
    ([?i] (engaged ?a ?d)))
  :effect (resolved ?a ?d)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action announce-advance-pending
  :act_type announcement
  :parameters (?i - agent ?a - unit)
  :precondition (and
    (advance-pending ?a)
    ([?i] (advance-pending ?a)))
  :effect (advance-pending ?a)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
""",
)

CHAPTERS["13-artillery"] = (
    "13-artillery 认知层 — 炮击/反击的观察与结果公告",
    """\"\"\"
; 本章内容:
;   - bombarded / bombarded-unit / bombard-forbidden 是状态事实；
;     本块用 sensing 观察炮击结果与是否禁止炮击，用 announcement 公告被炮击格。
;   - 13.1 炮击阶段开始/13.38 结果执行的自动流程由控制层阶段信号驱动（NOTICE §2.7 标记）。
;   - 13.5 反炮兵减半与 13.35–13.37 炮击战斗力/距离/天气修正需要取整与派生数值
;     （NOTICE §2.3 标记）。
;   - 13.3 炮击掷骰（bomb-table 查表）是随机结果（NOTICE §2.8 标记）。
; 悬置: 本章无新增自然语言歧义。
\"\"\"""",
    """;; 【不可落域】13.1 :: 炮击阶段开始与逐单位/逐格炮击标记的自动清除由控制层阶段信号驱动，E-PDDL 没有自动事件引擎 :: NOTICE 2.7
;; 【不可落域】13.3 :: 炮击掷骰与 bomb-table 查表是随机结果，E-PDDL 没有概率效果，只能由控制层提供 :: NOTICE 2.8
;; 【不可落域】13.5 :: 反炮兵减半需要取整，E-PDDL 数值语言没有 floor/ceil 与派生数值函数 :: NOTICE 2.3
;; 【不可落域】13.35 :: 炮击战斗力修正需要倍率与取整，E-PDDL 数值语言无法精确表达 :: NOTICE 2.3
;; 【不可落域】13.36 :: 炮击距离修正需要取整/查表，E-PDDL 数值语言无法精确表达 :: NOTICE 2.3
;; 【不可落域】13.37 :: 炮击天气修正需要倍率与取整，E-PDDL 数值语言无法精确表达 :: NOTICE 2.3
;; 【不可落域】13.38 :: 炮击结果的自动执行顺序由控制层阶段信号驱动，E-PDDL 没有自动事件引擎 :: NOTICE 2.7
""",
    """(:action announce-bombardment
  :act_type announcement
  :parameters (?i - agent ?h - hex)
  :precondition (and
    (bombarded ?h)
    ([?i] (bombarded ?h)))
  :effect (bombarded ?h)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action observe-bombard-result
  :act_type sensing
  :parameters (?i - agent ?u - unit ?h - hex)
  :precondition (and
    (phase-bombard)
    (at ?u ?h)
    ([?i] (phase-bombard)))
  :effect (bombarded-unit ?u)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action sense-bombard-permission
  :act_type sensing
  :parameters (?i - agent ?h - hex)
  :precondition (and
    (phase-bombard)
    ([?i] (phase-bombard)))
  :effect (bombard-forbidden)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
""",
)

CHAPTERS["14-charge"] = (
    "14-charge 认知层 — 冲锋目标/可行性的观察与公告",
    """\"\"\"
; 本章内容:
;   - charged / charged-unit / moved 是状态事实；本块用 sensing 观察单位是否已移动、
;     目标格是否已被冲锋，用 announcement 公告冲锋已执行。
;   - 14.2 冲锋掷骰（D6→r1..r6）与查表是随机结果（NOTICE §2.8 标记）。
;   - 14.3 泥泞/夜晚的冲锋限制与 14.2 的修正需要倍率/取整（NOTICE §2.3 标记）。
;   - 14.24 冲锋后的后续战斗自动触发由控制层阶段信号驱动（NOTICE §2.7 标记）。
; 悬置: 本章无新增自然语言歧义。
\"\"\"""",
    """;; 【不可落域】14.2 :: 冲锋先掷 D6 得 roll 再查冲锋表，是随机结果；E-PDDL 没有概率效果，只能由控制层提供 roll/result :: NOTICE 2.8
;; 【不可落域】14.3 :: 冲锋修正（地形/泥泞/夜晚的倍率与取整）需要派生数值与 floor/ceil，E-PDDL 无法精确表达 :: NOTICE 2.3
;; 【不可落域】14.24 :: 冲锋后的后续战斗（近战/结果结算）自动触发由控制层阶段信号驱动，E-PDDL 没有自动事件引擎 :: NOTICE 2.7
""",
    """(:action announce-charge-executed
  :act_type announcement
  :parameters (?i - agent ?u - unit ?h - hex)
  :precondition (and
    (charged-unit ?u)
    (at ?u ?h)
    ([?i] (charged-unit ?u)))
  :effect (charged-unit ?u)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action observe-charge-feasibility
  :act_type sensing
  :parameters (?i - agent ?u - unit ?h - hex)
  :precondition (and
    (phase-charge)
    (at ?u ?h)
    ([?i] (phase-charge)))
  :effect (moved ?u)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action sense-target-charged
  :act_type sensing
  :parameters (?i - agent ?h - hex)
  :precondition (and
    (phase-charge)
    ([?i] (phase-charge)))
  :effect (charged ?h)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
""",
)

CHAPTERS["15-fortifications"] = (
    "15-fortifications 认知层 — 构筑进度/工事存在的观察与公告",
    """\"\"\"
; 本章内容:
;   - fortification / moved 是状态事实（15.2 的工事存在与 15.3 的构筑条件）；
;     本块用 sensing 观察单位是否本阶段未移动、该格是否已有工事，并公告工事落成。
;   - 15.31 工事化阵地防御加倍与 15.33 构筑进度需要取整/派生数值（NOTICE §2.3 标记）。
;   - 15.33 构筑工事掷骰的时刻由控制层触发（NOTICE §2.7 标记），
;     掷骰结果本身是随机结果（NOTICE §2.8 标记）。
; 悬置: 本章无新增自然语言歧义。
\"\"\"""",
    """;; 【不可落域】15.31 :: 工事化阵地防御加倍与构筑进度需要倍率/取整，E-PDDL 数值语言没有 floor/ceil 与派生数值函数 :: NOTICE 2.3
;; 【不可落域】15.33 :: 构筑工事掷骰的触发时机由控制层阶段信号驱动，E-PDDL 没有自动事件引擎 :: NOTICE 2.7
;; 【不可落域】15.33 :: 构筑工事掷骰（1 完成，2–6 施工中）是随机结果，E-PDDL 没有概率效果 :: NOTICE 2.8
""",
    """(:action announce-fortification
  :act_type announcement
  :parameters (?i - agent ?h - hex)
  :precondition (and
    (fortification ?h)
    ([?i] (fortification ?h)))
  :effect (fortification ?h)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action observe-unit-moved
  :act_type sensing
  :parameters (?i - agent ?u - unit ?h - hex)
  :precondition (and
    (phase-move)
    (at ?u ?h)
    ([?i] (phase-move)))
  :effect (moved ?u)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action sense-fortification
  :act_type sensing
  :parameters (?i - agent ?h - hex)
  :precondition (and
    (phase-move)
    ([?i] (phase-move)))
  :effect (fortification ?h)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
""",
)

CHAPTERS["16-vedettes"] = (
    "16-vedettes 认知层 — 侦骑位置/接受指挥/池状态的观察与公告",
    """\"\"\"
; 本章内容:
;   - accepted / in-pool / at / full-strength / reduced 是状态事实；侦骑是双方的侦察单位，
;     本块用 sensing 观察侦骑位置与是否在池中，用 announcement 公告接受指挥。
;   - 16.22/16.24 的侦骑堆叠与结果传播依赖动态堆叠身份（NOTICE §2.2 标记）。
;   - 16.12 与 16.22 的暂态超堆叠窗口未定义（NOTICE §1.1 悬置，保守解释：
;     允许 16.12 整堆再集结时处理 4 个以上侦骑，3-stacking 在阶段末检查上限；不写 [不可落域]）。
;   - 16.26 与 12.34 的“无法撤退”处置口径未定（NOTICE §1.2 悬置，保守解释：
;     先 eliminated，再由 22.25 vedette-to-waiting 转入等待回复栏；不写 [不可落域]）。
\"\"\"""",
    """;; 【不可落域】16.22 :: 侦骑同格最多 3 个与“整堆”需要动态堆叠集合与基数，E-PDDL 固定对象模型没有一等堆叠对象 :: NOTICE 2.2
;; 【不可落域】16.24 :: 与参战战斗单位同格的侦骑承受同一战斗结果（同格传播）需要动态堆叠身份与集合聚合，E-PDDL 无法完整表达 :: NOTICE 2.2
""",
    """(:action announce-vedette-accepted
  :act_type announcement
  :parameters (?i - agent ?c - unit)
  :precondition (and
    (accepted ?c)
    ([?i] (accepted ?c)))
  :effect (accepted ?c)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action sense-vedette-position
  :act_type sensing
  :parameters (?i - agent ?v - vedette ?h - hex)
  :precondition (and
    (vedette ?v)
    (at ?v ?h)
    ([?i] (phase-move)))
  :effect (at ?v ?h)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action sense-vedette-pool
  :act_type sensing
  :parameters (?i - agent ?v - unit)
  :precondition (and
    (vedette ?v)
    ([?i] (phase-reorg)))
  :effect (in-pool ?v)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
""",
)

CHAPTERS["17-supply"] = (
    "17-supply 认知层 — 补给状态（in-supply/out-of-supply）的观察与公告",
    """\"\"\"
; 本章内容:
;   - out-of-supply / auto-supply / train-serves 是状态/问题数据事实；
;     本块用 sensing 观察断补与自动补给状态，用 announcement 公告断补。
;   - 17.41 辎重车对“另一编制的一个堆叠”的服务关系需要动态堆叠集合（NOTICE §2.2 标记）；
;     补给线的最最近源/辎重车与路径需要最短路/最近搜索（NOTICE §2.5 标记）。
;   - 17.44 敌方控制区不阻断补给（不是天花板）。
; 悬置（NOTICE §1，保守解释，不写 [不可落域]）:
;   - §1.9 17.41/18.21 辎重车分配：一个辎重车最多服务另一编制的一个堆叠、
;     每个此类堆叠需追溯到不同辎重车，但缺少分配优先级与并列规则；
;     保守解释：域内用约束保证同一辆车的 train-serves 对象同格同编制，
;     “不同堆叠必须不同辎重车”的成对约束仍需规则方给出明确分配规则。
\"\"\"""",
    """;; 【不可落域】17.41 :: 辎重车对“另一编制的一个堆叠”的服务关系需要动态堆叠集合与聚合，E-PDDL 固定对象模型只能由问题数据 train-serves 指认 :: NOTICE 2.2
;; 【不可落域】17.41 :: 补给线最近补给源/辎重车与路径需要图搜索与最短路，派生谓词不能递归且没有内建最近格/最值运算 :: NOTICE 2.5
""",
    """(:action announce-out-of-supply
  :act_type announcement
  :parameters (?i - agent ?u - unit)
  :precondition (and
    (out-of-supply ?u)
    ([?i] (out-of-supply ?u)))
  :effect (out-of-supply ?u)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action sense-supply-status
  :act_type sensing
  :parameters (?i - agent ?u - unit ?s - side)
  :precondition (and
    (phase-supply-check)
    (side-of ?u ?s)
    ([?i] (phase-supply-check)))
  :effect (out-of-supply ?u)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action sense-auto-supply
  :act_type sensing
  :parameters (?i - agent ?u - unit)
  :precondition (and
    (phase-supply-check)
    ([?i] (phase-supply-check)))
  :effect (auto-supply ?u)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
""",
)

CHAPTERS["18-vehicles"] = (
    "18-vehicles 认知层 — 车辆/浮桥状态的观察与公告",
    """\"\"\"
; 本章内容:
;   - deployed / pontoon-captured / vehicle-captured / vehicle-destroyed 是状态事实；
;     本块用 sensing 观察浮桥/车辆的缴获状态，用 announcement 公告浮桥架设。
;   - 18.14 已架设浮桥邻敌的即时掷骰由控制层触发（NOTICE §2.7 标记），
;     掷骰结果本身是随机结果（NOTICE §2.8 标记）。
;   - 18.21 辎重车对另一编制堆叠的补给分配需要动态堆叠集合（NOTICE §2.2 标记）。
;   - 18.33 过浮桥 +1/+2 需要取整（NOTICE §2.3）、条件化边代价（NOTICE §2.4）、
;     桥/浮桥路径代价（NOTICE §2.5）。
; 悬置（NOTICE §1，保守解释，不写 [不可落域]）:
;   - §1.9 17.41/18.21 辎重车分配：按问题数据 train-serves 指认，缺少分配优先级；
;   - §1.12 18.16“唯一可用格”是否按 12.31 的完整 retreat-blocked 判定未展开；
;   - §1.13 24.4/24.39 车辆是否随卡牌移动力移动未单列；保守解释：车辆仍用印刷移动力。
\"\"\"""",
    """;; 【不可落域】18.14 :: 已架设浮桥邻敌时的即时掷骰/自动触发由控制层阶段信号驱动，E-PDDL 没有自动事件引擎 :: NOTICE 2.7
;; 【不可落域】18.14 :: 浮桥邻敌的掷骰（1–3/4–6 结果）是随机结果，E-PDDL 没有概率效果 :: NOTICE 2.8
;; 【不可落域】18.21 :: 辎重车/浮桥车补给另一编制的堆叠需要动态堆叠集合与聚合，E-PDDL 固定对象模型无法表达 :: NOTICE 2.2
;; 【不可落域】18.33 :: 过浮桥的 +1/+2 需要取整，E-PDDL 数值语言没有 floor/ceil 与派生数值函数 :: NOTICE 2.3
;; 【不可落域】18.33 :: 过桥/浮桥的通行代价随边、单位类型与是否存在既有桥/浮桥而变，数值效果缺少通用条件选择 :: NOTICE 2.4
;; 【不可落域】18.33 :: 桥/浮桥路径代价与可达性需要图搜索/最短路，派生谓词不能递归且没有内建路径搜索 :: NOTICE 2.5
""",
    """(:action announce-pontoon-deployed
  :act_type announcement
  :parameters (?i - agent ?p - unit ?e - edge)
  :precondition (and
    (deployed ?p ?e)
    ([?i] (deployed ?p ?e)))
  :effect (deployed ?p ?e)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action sense-pontoon-captured
  :act_type sensing
  :parameters (?i - agent ?p - unit)
  :precondition (and
    (pontoon ?p)
    (phase-move)
    ([?i] (phase-move)))
  :effect (pontoon-captured ?p)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action sense-vehicle-captured
  :act_type sensing
  :parameters (?i - agent ?v - unit)
  :precondition (and
    (vehicle ?v)
    (phase-move)
    ([?i] (phase-move)))
  :effect (vehicle-captured ?v)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
""",
)

CHAPTERS["19-reinforcements"] = (
    "19-reinforcements 认知层 — 进场格/延误/受阻状态的观察与公告",
    """\"\"\"
; 本章内容:
;   - entry-hex / reinforcement / delayed / enemy-occupied 是状态/问题数据事实；
;     本块用 sensing 观察进场格是否被占/增援是否延误，用 announcement 公告进场格。
;   - 19.21/19.23 堆叠进场与过剩堆叠需要动态堆叠集合（NOTICE §2.2 标记）。
;   - 19.31 最近可用格的最近搜索需要最短路/最近格预计算（NOTICE §2.5 标记）。
; 悬置（NOTICE §1，保守解释，不写 [不可落域]）:
;   - §1.3 19.31 最近可用格的并列与范围未规定；当前用问题数据 entry-distance 与
;     派生 nearest-open-entry 做数值比较，等距时由求解器选择（保守解释）。
\"\"\"""",
    """;; 【不可落域】19.21 :: 堆叠进场与后续堆叠支付此前每个堆叠的进场消耗需要动态堆叠集合与聚合，E-PDDL 固定对象模型无法表达 :: NOTICE 2.2
;; 【不可落域】19.23 :: 过剩堆叠/后续堆叠的进场限制需要动态堆叠集合与基数，E-PDDL 无法表达 :: NOTICE 2.2
;; 【不可落域】19.31 :: 距进场格最近的可用格需要最近搜索/最短路，派生谓词不能递归且没有内建最近格运算 :: NOTICE 2.5
""",
    """(:action announce-entry-hex
  :act_type announcement
  :parameters (?i - agent ?u - unit ?h - hex)
  :precondition (and
    (entry-hex ?u ?h)
    ([?i] (entry-hex ?u ?h)))
  :effect (entry-hex ?u ?h)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action sense-entry-obstruction
  :act_type sensing
  :parameters (?i - agent ?u - unit ?h - hex)
  :precondition (and
    (phase-command-move)
    (entry-hex ?u ?h)
    ([?i] (phase-command-move)))
  :effect (enemy-occupied ?h)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action sense-reinforcement-delayed
  :act_type sensing
  :parameters (?i - agent ?u - unit)
  :precondition (and
    (reinforcement ?u)
    ([?i] (phase-command-move)))
  :effect (delayed ?u)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
""",
)

CHAPTERS["20-march-orders"] = (
    "20-march-orders 认知层 — 秘密行军命令/全体撤退的知识层（隐藏语义由 [认知] 承载）",
    """\"\"\"
; 本章内容:
;   - 20.21 行军命令目标秘密写下：完全可观察方言（经典/数值/派生/约束/PPDDL/RDDL/HDDL/多智/连续）
;     无法表达，按 NOTICE §2.1 处理；[认知] 轨道用 write-secret-march-order 承载：
;     :observers (?i) 只让执行者 fully observant；他人若 looking ?j 则只是 partial observer
;     （知道写下了命令、不知道目标）。sense-secret-march-order 让侦察者私有观察敌方命令目标；
;     announce-march-order 公开宣告命令目标（20.21 的公开化）。
;   - 20.51 全体撤退是公开事件（announce-general-retreat）；整支部队/编制的动态集合
;     属 NOTICE §2.2 天花板。
;   - 20.4 夜晚时机、20.51 时机由控制层阶段信号驱动（NOTICE §2.7 标记）。
;   - 20.22 最慢速度/最短路径：取整/比较（NOTICE §2.3）、条件化代价（§2.4）、
;     最短路径（§2.5）。
; 悬置（NOTICE §1，保守解释，不写 [不可落域]）:
;   - §1.4 20.22 最短路径、最慢速度与通行性：用 march-route-step（问题数据预计算的
;     最短路径下一步）与 march-speed（最慢速度数据）表达；等长路径、能否穿过敌方控制区等
;     由问题数据决定；
;   - §1.5 20.51 谁可以解除全体撤退：实现为逐单位 general-retreat-exempt。
\"\"\"""",
    """;; 【不可落域】20.4 :: 夜晚回合的时机与分派/移动阶段窗口由控制层阶段信号驱动，E-PDDL 没有自动事件引擎 :: NOTICE 2.7
;; 【不可落域】20.22 :: 最慢速度与最短路径的比较/取整需要派生数值与 floor/ceil，E-PDDL 数值语言无法精确表达 :: NOTICE 2.3
;; 【不可落域】20.22 :: 最慢单位速度、通行性与道路行军的条件化代价需要按单位/地形选择数值，缺少通用条件选择 :: NOTICE 2.4
;; 【不可落域】20.22 :: 最短路径需要图搜索/最短路，派生谓词不能递归且没有内建最短路运算 :: NOTICE 2.5
;; 【不可落域】20.51 :: 全体撤退作用于整支部队/编制并逐单位释放，需要动态集合与聚合，E-PDDL 固定对象模型无法完整表达 :: NOTICE 2.2
""",
    """(:action write-secret-march-order
  :act_type ontic
  :parameters (?i - agent ?u - unit ?h - hex ?s - side)
  :precondition (and
    (game-start)
    (side-of ?u ?s)
    (march-eligible ?u)
    (not (used-start-order ?s))
    (or (town ?h) (bridge-hex ?h))
    (not (exists (?h2 - hex) (march-order__march_orders ?u ?h2)))
    (not (pending-march-order ?u ?h))
    ([?i] (game-start)))
  :effect (and
    (march-order__march_orders ?u ?h)
    (used-start-order ?s))
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action sense-secret-march-order
  :act_type sensing
  :parameters (?i - agent ?u - unit ?h - hex)
  :precondition (and
    (march-order__march_orders ?u ?h)
    ([?i] (game-start)))
  :effect (march-order__march_orders ?u ?h)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action announce-march-order
  :act_type announcement
  :parameters (?i - agent ?u - unit ?h - hex)
  :precondition (and
    (march-order__march_orders ?u ?h)
    ([?i] (march-order__march_orders ?u ?h)))
  :effect (march-order__march_orders ?u ?h)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action announce-general-retreat
  :act_type announcement
  :parameters (?i - agent ?s - side ?h - hex)
  :precondition (and
    (general-retreat ?s ?h)
    ([?i] (general-retreat ?s ?h)))
  :effect (general-retreat ?s ?h)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
""",
)

CHAPTERS["21-morale"] = (
    "21-morale 认知层 — 伤亡登记/缺补给的观察与公告",
    """\"\"\"
; 本章内容:
;   - casualty-recorded / eliminated / out-of-supply 是状态事实；
;     low-morale-unit / low-morale-formation 是 [派生] 公共规则（由问题数据
;     full-strength-count、morale-level 与 small-formation 判定）。
;   - 本块用 sensing 观察伤亡登记，用 announcement 公告伤亡；
;     低士气判定是公共派生，不需要额外知识层。
;   - 21.1 的 small-formation、full-strength-count 是问题数据（NOTICE §5.1，不是天花板）。
; 悬置（NOTICE §1，保守解释，不写 [不可落域]）:
;   - §1.7 21.1 “出现在战斗中的单位少于 3 个的编制”中的数量口径未定义
;     （战斗中/地图上/完整编制）；当前用问题数据 small-formation 表示该条件。
\"\"\"""",
    "",
    """(:action announce-casualty
  :act_type announcement
  :parameters (?i - agent ?u - unit)
  :precondition (and
    (casualty-recorded ?u)
    ([?i] (casualty-recorded ?u)))
  :effect (casualty-recorded ?u)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action sense-casualty-record
  :act_type sensing
  :parameters (?i - agent ?u - unit)
  :precondition (and
    (eliminated ?u)
    ([?i] (eliminated ?u)))
  :effect (casualty-recorded ?u)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action sense-out-of-supply
  :act_type sensing
  :parameters (?i - agent ?u - unit ?f - formation)
  :precondition (and
    (formation-of ?u ?f)
    ([?i] (formation-of ?u ?f)))
  :effect (out-of-supply ?u)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
""",
)

CHAPTERS["22-recovery"] = (
    "22-recovery 认知层 — 回复/重组检定与结果的观察与公告",
    """\"\"\"
; 本章内容:
;   - recovery-tested / recovered / reorg-checked / waiting 是状态事实；
;     本块用 sensing 观察回复/重组检定，用 announcement 公告回复结果。
;   - 22.2 一次带回 2 个战斗单位 + 0–3 个侦骑需要动态堆叠集合与基数（NOTICE §2.2 标记）。
;   - 22.12 回复与 22.23 低士气重组风险的掷骰是随机结果（NOTICE §2.8 标记）。
;   - 22.24 重组失败的自动触发/时序由控制层阶段信号驱动（NOTICE §2.7 标记）。
; 悬置（NOTICE §1，保守解释，不写 [不可落域]）:
;   - §1.6 22.24 重组侦骑时的脱离指挥例外未说明范围；保守解释：reorganize-vedette1/2/3
;     仍按普通重组处理；另“重组失败也放 OOC 标记”目前只在成功动作中设置。
\"\"\"""",
    """;; 【不可落域】22.2 :: 一次带回 2 个战斗单位 + 0–3 个侦骑需要动态堆叠集合与基数，E-PDDL 固定对象模型没有一等堆叠对象 :: NOTICE 2.2
;; 【不可落域】22.12 :: 回复检定（用所印主动值掷骰）是随机结果，E-PDDL 没有概率效果，只能由控制层提供 :: NOTICE 2.8
;; 【不可落域】22.23 :: 低士气编制重组时的消灭风险（5–6 消灭）是随机掷骰，E-PDDL 没有概率效果 :: NOTICE 2.8
;; 【不可落域】22.24 :: 重组失败的自动触发/后续时序由控制层阶段信号驱动，E-PDDL 没有自动事件引擎 :: NOTICE 2.7
""",
    """(:action announce-recovered
  :act_type announcement
  :parameters (?i - agent ?u - unit)
  :precondition (and
    (recovered ?u)
    ([?i] (recovered ?u)))
  :effect (recovered ?u)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action sense-recovery-result
  :act_type sensing
  :parameters (?i - agent ?u - unit)
  :precondition (and
    (phase-recovery)
    ([?i] (phase-recovery)))
  :effect (recovery-tested ?u)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action sense-reorg-check
  :act_type sensing
  :parameters (?i - agent ?u - unit)
  :precondition (and
    (phase-reorg)
    ([?i] (phase-reorg)))
  :effect (reorg-checked ?u)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
""",
)

CHAPTERS["23-weather"] = (
    "23-weather 认知层 — 天气/着火格的观察与公告",
    """\"\"\"
; 本章内容:
;   - weather / weather-effect / fire 是状态/问题数据事实；weather-effect 表是问题数据。
;   - 本块用 sensing 观察当前天气与着火格，用 announcement 公告天气。
;   - 23.11/23.12/23.16 的天气掷骰与持续回合是隐藏随机结果/时序（NOTICE §2.8 标记；
;     时序另见 §2.7）。
;   - 23.13 的 0.75/0.5 因子、移动加倍需要取整（NOTICE §2.3），且是条件化边/单位代价
;     （NOTICE §2.4）。
; 悬置（NOTICE §1，保守解释，不写 [不可落域]）:
;   - §1.11 23.14/23.16 天气时序：最后一个白天回合为雷暴/泥泞则夜晚为泥泞，
;     与雷暴后“接下来 2 个回合为下雨加泥泞”的叠加顺序未明确；
;     “雷暴仅持续 1 小时”与回合/小时的映射未给出固定口径；
;     当前域只提供 weather / weather-effect 表与派生标志，具体时序由问题数据/控制层补充。
\"\"\"""",
    """;; 【不可落域】23.11 :: 天气掷骰是随机结果，E-PDDL 没有概率效果，只能由控制层作为公开事件提供 :: NOTICE 2.8
;; 【不可落域】23.12 :: 天气掷骰与逐回合持续是随机/时序过程，E-PDDL 没有概率效果与自动事件引擎 :: NOTICE 2.8
;; 【不可落域】23.13 :: 天气的 0.75/0.5 因子与移动加倍需要取整，E-PDDL 数值语言没有 floor/ceil 与派生数值函数 :: NOTICE 2.3
;; 【不可落域】23.13 :: 车辆/炮兵移动消耗加倍随天气/地形/单位类型而变，数值效果缺少通用条件选择 :: NOTICE 2.4
;; 【不可落域】23.16 :: 雷暴后“接下来 2 个回合为下雨加泥泞”的持续与叠加是随机时序，E-PDDL 没有概率与自动事件引擎 :: NOTICE 2.8
""",
    """(:action announce-weather
  :act_type announcement
  :parameters (?i - agent ?w - weather-kind)
  :precondition (and
    (weather ?w)
    ([?i] (weather ?w)))
  :effect (weather ?w)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action sense-weather
  :act_type sensing
  :parameters (?i - agent ?w - weather-kind)
  :precondition (and
    (weather ?w)
    ([?i] (weather ?w)))
  :effect (weather ?w)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action sense-fire
  :act_type sensing
  :parameters (?i - agent ?h - hex ?w - weather-kind)
  :precondition (and
    (weather ?w)
    ([?i] (weather ?w)))
  :effect (fire ?h)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
""",
)

CHAPTERS["24-cards"] = (
    "24-cards 认知层 — 手牌/牌堆/出牌的隐藏信息层（24.22 手牌暗置、24.23 洗回、24.3 抓牌）",
    """\"\"\"
; 本章内容:
;   - 24.22 手牌暗置、24.23 牌堆洗回、24.3 抓牌：目标是隐藏信息，由 [认知] 承载；
;     完全可观察方言按 NOTICE §2.1 处理。
;   - 本块用 peek-own-hand 让执行者私有观察自己的手牌；draw-card-privately 把抓牌写成
;     private-effect ontic 动作（他人只知道抓了一张牌、不知道是哪张，p_observers）；
;     announce-card-played 公开发布打出的牌（出牌是公开事件）。
;   - 24.2 洗牌、24.3 抓牌、24.31 模式卡抓取是随机/隐藏随机结果（NOTICE §2.8 标记）；
;     24.8 战斗阶段战术卡清理与 24.36 战斗阶段战术卡时点由控制层阶段信号驱动
;     （NOTICE §2.7 标记）；卡牌自然语言效果无法自动解释（NOTICE §2.9 标记）。
;   - 24.33 强制出牌义务由控制层用 phase-card-end 检查（NOTICE §5.2，不是不可落域）。
; 悬置（NOTICE §1，保守解释，不写 [不可落域]）:
;   - §1.8 24.31/24.33/24.36：第一回合模式卡是否受“必须打 1 张”约束、
;     “必须打 1 张”与战斗阶段战术卡是否互斥/替代、战术卡是否计胜利点数未明确；
;     保守解释：普通牌 card-played 每阶段最多 1 张；第一回合模式卡不受 card-played 限制；
;     战术卡在战斗阶段单独用 combat-card-played 限制每阶段 1 张；
;     phase-card-end 约束非第一回合必须有 card-played。
;   - §1.13 24.4/24.39 车辆是否随卡牌移动力移动未单列；保守解释：7 只对步兵/骑兵应用，
;     车辆仍用印刷移动力。
\"\"\"""",
    """;; 【不可落域】24.2 :: 洗牌是对牌堆排列的隐藏随机过程，E-PDDL 没有概率效果且无法枚举排列，只能由控制层提供 :: NOTICE 2.8
;; 【不可落域】24.3 :: 从牌堆顶抓牌依赖隐藏随机牌序，E-PDDL 没有概率效果，牌堆顶顺序只能由控制层/问题数据提供 :: NOTICE 2.8
;; 【不可落域】24.31 :: 模式卡抓取依赖牌堆随机顺序，E-PDDL 没有概率效果 :: NOTICE 2.8
;; 【不可落域】24.8 :: 战斗阶段战术卡的清理/使用时点由控制层阶段信号驱动，E-PDDL 没有自动事件引擎 :: NOTICE 2.7
;; 【不可落域】24.36 :: 战斗阶段也可以打战术卡（时点与计数）由控制层阶段信号驱动，E-PDDL 没有自动事件引擎 :: NOTICE 2.7
;; 【不可落域】chapter:24-cards :: 100 张卡牌的自然语言效果不能由 PDDL 自动解释，需逐卡人工翻译为动作/条件效果或问题数据 :: NOTICE 2.9
""",
    """(:action announce-card-played
  :act_type announcement
  :parameters (?i - agent ?c - card)
  :precondition (and
    (played ?c)
    ([?i] (played ?c)))
  :effect (played ?c)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action peek-own-hand
  :act_type sensing
  :parameters (?i - agent ?c - card ?s - side)
  :precondition (and
    (phase-card)
    (in-hand ?c ?s)
    ([?i] (phase-card)))
  :effect (in-hand ?c ?s)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action draw-card-privately
  :act_type ontic
  :parameters (?i - agent ?c - card ?s - side)
  :precondition (and
    (phase-card)
    (in-deck ?c)
    (not (in-hand ?c ?s))
    (not (played ?c))
    ([?i] (phase-card)))
  :effect (and
    (not (in-deck ?c))
    (in-hand ?c ?s))
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action play-tactical-card-observed
  :act_type ontic
  :parameters (?i - agent ?c - card ?s - side)
  :precondition (and
    (phase-combat)
    (in-hand ?c ?s)
    (card-type ?c tactical)
    (not (played ?c))
    (not (combat-card-played ?s))
    ([?i] (in-hand ?c ?s)))
  :effect (and
    (played ?c)
    (not (in-hand ?c ?s))
    (combat-card-played ?s))
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
""",
)


def build_block(chapter: str) -> str:
    title, body, markers, actions = CHAPTERS[chapter]
    body_lines = body.splitlines()
    if body_lines and body_lines[0].strip() == '"""':
        body_lines = body_lines[1:]
    if body_lines and body_lines[-1].strip() == '"""':
        body_lines = body_lines[:-1]
    body = "\n".join(body_lines)
    lines = [f";; 【规则】{title}", ";; 【方言】[认知] E-PDDL", ";; 【代码】"]
    lines.append(HEAD.rstrip("\n"))
    lines.append(body)
    if markers:
        lines.append(markers.rstrip("\n"))
    lines.append(actions.rstrip("\n"))
    lines.append(TAIL.rstrip("\n"))
    return "\n".join(lines) + "\n"


def main() -> int:
    missing = []
    for chapter in CHAPTERS:
        p = SRC / f"{chapter}.rules.md"
        if not p.exists():
            missing.append(str(p))
    if missing:
        print("MISSING FILES:", missing)
        return 1
    for chapter in sorted(CHAPTERS, key=lambda s: (len(s), s)):
        p = SRC / f"{chapter}.rules.md"
        text = p.read_text(encoding="utf-8")
        block = build_block(chapter)
        # Safety: never duplicate; only a 【方言】 line counts as an actual [认知] block
        # (every file header already lists [认知] EPDDL in the legend).
        dialect_lines = [ln for ln in text.splitlines() if ln.startswith(";; 【方言】")]
        if any("[认知]" in ln for ln in dialect_lines):
            print(f"SKIP {p.name}: already has a [认知] dialect block")
            continue
        before = hashlib.sha256(text.encode("utf-8")).hexdigest()[:12]
        sep = "" if text.endswith("\n\n") else ("\n" if text.endswith("\n") else "\n\n")
        with open(p, "a", encoding="utf-8", newline="") as f:
            f.write(sep + block + "\n")
        after = p.read_text(encoding="utf-8")
        ok = after.rstrip("\n").endswith(TAIL.rstrip("\n")) and block.strip()[:60] in after
        print(f"APPEND {p.name}: before={before} tail_ok={ok} bytes+={len(after.encode('utf-8')) - len(text.encode('utf-8'))}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
