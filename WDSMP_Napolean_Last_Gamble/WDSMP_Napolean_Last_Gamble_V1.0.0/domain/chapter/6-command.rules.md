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
# 6-command 多方言规则源

;; 【规则】6-command 领域声明
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 规则主干：域声明：本章类型、常量与谓词。
(:types
    object
    side hex edge formation source path card card-type result column roll
    die-face weather-kind effect-kind division round rule force
    unit - object
    command-target - unit
    blocker - command-target
    zoc-unit - blocker
    combat-unit - zoc-unit
    infantry cavalry artillery - combat-unit
    leader - unit
    officer - leader
    commander - leader
    commander-officer - officer
    vedette - zoc-unit
    vehicle - command-target
    pontoon train - vehicle
    stack - command-target
  )
(:predicates
    (at ?u - unit ?h - hex)
    (can-advance ?u - unit)
    (can-bridge ?u - unit)
    (checked ?o - unit)
    (effectively-in-command ?u - unit)
    (failed ?u - unit)
    (formation-of ?u - unit ?f - formation)
    (force-anchor ?f - force ?u - unit)
    (force-formation ?f - force ?fm - formation)
    (force-of ?u - unit ?f - force)
    (in-command ?x - object)
    (is-commander ?l - leader)
    (phase-command-start)
    (in-range3 ?o - officer ?u - combat-unit)
    (in-range4 ?l - leader ?x - object)
    (leader ?u - unit)
    (low-morale-unit ?u - unit)
    (march-order ?u - unit)
    (may-move ?u - unit)
    (officer ?u - unit)
    (out-of-command ?x - object)
    (passed ?u - unit)
    (phase-active-move)
    (phase-command)
    (phase-command-end)
    (reorg-ooc ?o - unit)
    (same-org ?u - combat-unit ?o - officer)
    (vehicle ?u - unit)
  )

;; 【规则】6-command 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：数值声明：本章使用的数值函数。
(:functions
    (av ?u - unit)
    (cp ?l - leader)
  )

;; 【规则】6-command derived — - 6.1 步骤 1 末句的“军官接受 -> 3 格内同编制单位自动接受”写成条件效果 / （若要按 6.1 S3 作为系统公理，也可改写成 :derived）。
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：6.1 步骤 1 末句的“军官接受 -> 3 格内同编制单位自动接受”写成条件效果；（若要按 6.1 S3 作为系统公理，也可改写成 :derived）。
(:derived (is-commander ?l - leader)
    (or (exists (?c - commander) (= ?c ?l))
        (exists (?co - commander-officer) (= ?co ?l))))

;; 【规则】6-command action — 6.2：新的己方指挥环节开始时重置上一回合的“接受指挥/脱离指挥/已检定”
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 规则主干：6.2：新的己方指挥环节开始时重置上一回合的“接受指挥/脱离指挥/已检定”
(:action begin-command-phase
    :parameters ()
    :precondition (phase-command-start)
    :effect (and
      (not (phase-command-start))
      (forall (?x - object) (not (in-command ?x)))
      (forall (?x - object) (not (out-of-command ?x)))
      (forall (?o - unit) (not (checked ?o)))
      (forall (?u - unit) (not (passed ?u)))
      (forall (?u - unit) (not (failed ?u)))
      (forall (?o - unit) (not (reorg-ooc ?o)))
    )
  )

;; 【规则】6-command action — 规则 r6.1.1
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：6.1.1 分配指挥点：指挥官消耗 1 点，使军官及 3 格内同编制单位进入指挥状态。
(:action assign-command-points
    :parameters (?l - leader ?o - officer ?u - command-target)
    :precondition (and
      (phase-command)
      (is-commander ?l)
      (>= (cp ?l) 1)
      (in-range4 ?l ?o)
      (in-range4 ?l ?u)
      (not (in-command ?o))
      (not (reorg-ooc ?o))
    )
    :effect (and
      (in-command ?o)
      (in-command ?u)
      (not (out-of-command ?o))
      (not (out-of-command ?u))
      (decrease (cp ?l) 1)
      ; 6.1 步骤 1 末句：军官接受 -> 3 格内同编制单位自动接受
      (forall (?s - combat-unit)
        (when (and (same-org ?s ?o) (in-range3 ?o ?s))
          (and (in-command ?s) (not (out-of-command ?s)))))
    )
  )

;; 【规则】6-command action — 或 HTN 方法保证。 / 规则 —（非规则动作）
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 规则主干：或 HTN 方法保证。规则 —（非规则动作）
(:action settle-command-markers
    :parameters ()
    :precondition (phase-command-end)
    :effect (and
      (forall (?o - officer)
        (when (not (in-command ?o)) (out-of-command ?o)))
      (forall (?u - combat-unit)
        (when (not (in-command ?u)) (out-of-command ?u)))
      (forall (?s - stack)
        (when (not (in-command ?s)) (out-of-command ?s)))
    )
  )

;; 【规则】6-command derived — 编制口径由 force-formation 指到编制，堆叠口径由 force-anchor 锚定一个单位； / 这两条关系是数据，由问题文件给出（堆叠随移动变化，锚定单位不变）。
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：编制口径由 force-formation 指到编制，堆叠口径由 force-anchor 锚定一个单位；这两条关系是数据，由问题文件给出（堆叠随移动变化，锚定单位不变）。
(:derived (force-of ?u - unit ?f - force)
    (and
      (not (out-of-command ?u))
      (or
        (exists (?fm - formation)
          (and (force-formation ?f ?fm) (formation-of ?u ?fm)))
        (exists (?a - unit ?h - hex)
          (and (force-anchor ?f ?a) (at ?a ?h) (at ?u ?h))))))

;; 【规则】6-command derived — - 6.2 的闭包（军官接受 -> 3 格内同编制接受）写成 derived； / - 6.2 S9“进攻/炮击/冲锋不要求接受指挥”是别章前置的缺省，不在此域写。
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：6.2 的闭包（军官接受 -> 3 格内同编制接受）写成 derived；6.2 S9“进攻/炮击/冲锋不要求接受指挥”是别章前置的缺省，不在此域写。
(:derived (effectively-in-command ?u - unit)
    (or
      (in-command ?u)
      (exists (?o - officer ?c - combat-unit)
        (and (officer ?o) (in-command ?o) (= ?c ?u)
             (same-org ?c ?o) (in-range3 ?o ?c)))
      (leader ?u)
      (vehicle ?u)
      (march-order ?u)))

;; 【规则】6-command derived — 6.2 S2 + S7：接受指挥可移动；脱离指挥须经 6.32
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：6.2 S2 + S7：接受指挥可移动；脱离指挥须经 6.32
(:derived (may-move ?u - unit)
    (or (effectively-in-command ?u) (passed ?u)))

;; 【规则】6-command derived — 6.2 S2 + S8：接受指挥可战后推进；脱离指挥不能
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：6.2 S2 + S8：接受指挥可战后推进；脱离指挥不能
(:derived (can-advance ?u - unit)
    (effectively-in-command ?u))

;; 【规则】6-command derived — 6.2 S6：脱离指挥不能破坏/修复跨桥
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：6.2 S6：脱离指挥不能破坏/修复跨桥
(:derived (can-bridge ?u - unit)
    (effectively-in-command ?u))

;; 【规则】6-command action — ---------- r6.1.1：分配指挥点（6.1 步骤 1） ---------- / 规则 r6.1.1
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：r6.1.1：分配指挥点（6.1 步骤 1）
(:action assign-command-points-6-3
    :parameters (?l - unit ?o - unit ?u - combat-unit)
    :precondition (and
      (leader ?l)
      (officer ?o)
      (phase-command)
      (is-commander ?l)
      (>= (cp ?l) 1)
      (in-range4 ?l ?o)
      (in-range4 ?l ?u)
      (not (in-command ?o))
      (not (reorg-ooc ?o))
    )
    :effect (and
      (in-command ?o)
      (in-command ?u)
      (not (out-of-command ?o))
      (not (out-of-command ?u))
      (decrease (cp ?l) 1)
    )
  )

;; 【规则】6-command action — ---------- r6.3.1.1：军官主动性检定（6.3.1） ---------- / 规则 r6.3.1.1
;; 【方言】[随机] PPDDL；[数值] PDDL2.1
;; 【代码】
;; 规则主干：r6.3.1.1：军官主动性检定（6.3.1）
(:action officer-check
    :parameters (?o - officer)
    :precondition (and
      (officer ?o)
      (phase-command)
      (not (in-command ?o))
      (not (checked ?o))
      (not (reorg-ooc ?o))
      (not (low-morale-unit ?o))
    )
    :effect (probabilistic
      (/ (av ?o) 6)
      (and (in-command ?o) (checked ?o) (not (out-of-command ?o))
           (forall (?s - combat-unit)
             (when (and (same-org ?s ?o) (in-range3 ?o ?s))
               (and (in-command ?s) (not (out-of-command ?s))))))
      (- 1 (/ (av ?o) 6))
      (and (out-of-command ?o) (checked ?o))
    )
  )

;; 【规则】6-command action — 21.2：低士气军官的主动性检定 AV -1
;; 【方言】[随机] PPDDL；[数值] PDDL2.1
;; 【代码】
;; 规则主干：21.2：低士气军官的主动性检定 AV -1
(:action officer-check-low-morale
    :parameters (?o - officer)
    :precondition (and
      (officer ?o)
      (phase-command)
      (not (in-command ?o))
      (not (checked ?o))
      (not (reorg-ooc ?o))
      (low-morale-unit ?o)
    )
    :effect (probabilistic
      (/ (- (av ?o) 1) 6)
      (and (in-command ?o) (checked ?o) (not (out-of-command ?o))
           (forall (?s - combat-unit)
             (when (and (same-org ?s ?o) (in-range3 ?o ?s))
               (and (in-command ?s) (not (out-of-command ?s))))))
      (- 1 (/ (- (av ?o) 1) 6))
      (and (out-of-command ?o) (checked ?o))
    )
  )

;; 【规则】6-command action — ---------- r6.3.2.1：战斗单位主动性检定（6.3.2） ---------- / 规则 r6.3.2.1
;; 【方言】[随机] PPDDL；[数值] PDDL2.1
;; 【代码】
;; 规则主干：r6.3.2.1：战斗单位主动性检定（6.3.2）
(:action unit-check
    :parameters (?u - combat-unit)
    :precondition (and
      (phase-active-move)
      (out-of-command ?u)
      (not (low-morale-unit ?u))
      (not (exists (?o - officer)
             (and (officer ?o) (checked ?o) (same-org ?u ?o) (in-range3 ?o ?u))))
    )
    :effect (probabilistic
      (/ (av ?u) 6)
      (passed ?u)
      (- 1 (/ (av ?u) 6))
      (failed ?u)
    )
  )

;; 【规则】6-command action — 21.2：低士气战斗单位的主动性检定 AV -1
;; 【方言】[随机] PPDDL；[数值] PDDL2.1
;; 【代码】
;; 规则主干：21.2：低士气战斗单位的主动性检定 AV -1
  (:action unit-check-low-morale
    :parameters (?u - combat-unit)
    :precondition (and
      (phase-active-move)
      (out-of-command ?u)
      (low-morale-unit ?u)
      (not (exists (?o - officer)
             (and (officer ?o) (checked ?o) (same-org ?u ?o) (in-range3 ?o ?u))))
    )
    :effect (probabilistic
      (/ (- (av ?u) 1) 6)
      (passed ?u)
      (- 1 (/ (- (av ?u) 1) 6))
      (failed ?u)
    )
  )

;; 【规则】6.31/6.32 红蓝双方 agent 版指挥动作（6.1 分配指挥点、6.2 阶段标记、6.3 主动性检定）
;; 【方言】[多智] MA-PDDL
;; 【代码】
;; 规则主干：6.31/6.32 红蓝双方 agent 版指挥动作（6.1 分配指挥点、6.2 阶段标记、6.3 主动性检定）
; MA-PDDL（Kovacs 2012）确定性档：:multi-agent :adl :numeric-fluents :derived-predicates
; （requirements 头由 track 生成器按轨道合成）。
; [数值]/[经典] 的对应动作是 agent-neutral 共享动作；本块给出红/蓝双方 agent 版。
; 6.3 的主动性检定是概率效果（(av ?o)/6 等），MA-PDDL 确定性档不能表达 → NOTICE §2.8。

(:agents red blue)

(:action begin-command-phase-red
  :agent red
  :parameters ()
  :precondition (phase-command-start)
  :effect (and
    (not (phase-command-start))
    (forall (?x - object) (not (in-command ?x)))
    (forall (?x - object) (not (out-of-command ?x)))
    (forall (?o - unit) (not (checked ?o)))
    (forall (?u - unit) (not (passed ?u)))
    (forall (?u - unit) (not (failed ?u)))
    (forall (?o - unit) (not (reorg-ooc ?o)))
  )
)

(:action begin-command-phase-blue
  :agent blue
  :parameters ()
  :precondition (phase-command-start)
  :effect (and
    (not (phase-command-start))
    (forall (?x - object) (not (in-command ?x)))
    (forall (?x - object) (not (out-of-command ?x)))
    (forall (?o - unit) (not (checked ?o)))
    (forall (?u - unit) (not (passed ?u)))
    (forall (?u - unit) (not (failed ?u)))
    (forall (?o - unit) (not (reorg-ooc ?o)))
  )
)

(:action assign-command-points-red
  :agent red
  :parameters (?l - leader ?o - officer ?u - command-target)
  :precondition (and
    (phase-command)
    (is-commander ?l)
    (>= (cp ?l) 1)
    (in-range4 ?l ?o)
    (in-range4 ?l ?u)
    (not (in-command ?o))
    (not (reorg-ooc ?o))
  )
  :effect (and
    (in-command ?o)
    (in-command ?u)
    (not (out-of-command ?o))
    (not (out-of-command ?u))
    (decrease (cp ?l) 1)
    ; 6.1 步骤 1 末句：军官接受 -> 3 格内同编制单位自动接受
    (forall (?s - combat-unit)
      (when (and (same-org ?s ?o) (in-range3 ?o ?s))
        (and (in-command ?s) (not (out-of-command ?s)))))
  )
)

(:action assign-command-points-blue
  :agent blue
  :parameters (?l - leader ?o - officer ?u - command-target)
  :precondition (and
    (phase-command)
    (is-commander ?l)
    (>= (cp ?l) 1)
    (in-range4 ?l ?o)
    (in-range4 ?l ?u)
    (not (in-command ?o))
    (not (reorg-ooc ?o))
  )
  :effect (and
    (in-command ?o)
    (in-command ?u)
    (not (out-of-command ?o))
    (not (out-of-command ?u))
    (decrease (cp ?l) 1)
    (forall (?s - combat-unit)
      (when (and (same-org ?s ?o) (in-range3 ?o ?s))
        (and (in-command ?s) (not (out-of-command ?s)))))
  )
)

(:action assign-command-points-6-3-red
  :agent red
  :parameters (?l - unit ?o - unit ?u - combat-unit)
  :precondition (and
    (leader ?l)
    (officer ?o)
    (phase-command)
    (is-commander ?l)
    (>= (cp ?l) 1)
    (in-range4 ?l ?o)
    (in-range4 ?l ?u)
    (not (in-command ?o))
    (not (reorg-ooc ?o))
  )
  :effect (and
    (in-command ?o)
    (in-command ?u)
    (not (out-of-command ?o))
    (not (out-of-command ?u))
    (decrease (cp ?l) 1)
  )
)

(:action assign-command-points-6-3-blue
  :agent blue
  :parameters (?l - unit ?o - unit ?u - combat-unit)
  :precondition (and
    (leader ?l)
    (officer ?o)
    (phase-command)
    (is-commander ?l)
    (>= (cp ?l) 1)
    (in-range4 ?l ?o)
    (in-range4 ?l ?u)
    (not (in-command ?o))
    (not (reorg-ooc ?o))
  )
  :effect (and
    (in-command ?o)
    (in-command ?u)
    (not (out-of-command ?o))
    (not (out-of-command ?u))
    (decrease (cp ?l) 1)
  )
)

(:action settle-command-markers-red
  :agent red
  :parameters ()
  :precondition (phase-command-end)
  :effect (and
    (forall (?o - officer)
      (when (not (in-command ?o)) (out-of-command ?o)))
    (forall (?u - combat-unit)
      (when (not (in-command ?u)) (out-of-command ?u)))
    (forall (?s - stack)
      (when (not (in-command ?s)) (out-of-command ?s)))
  )
)

(:action settle-command-markers-blue
  :agent blue
  :parameters ()
  :precondition (phase-command-end)
  :effect (and
    (forall (?o - officer)
      (when (not (in-command ?o)) (out-of-command ?o)))
    (forall (?u - combat-unit)
      (when (not (in-command ?u)) (out-of-command ?u)))
    (forall (?s - stack)
      (when (not (in-command ?s)) (out-of-command ?s)))
  )
)

;; 【不可落域】r6.3.1.1 :: 军官主动性检定 (av ?o)/6 的概率分支需要概率效果，MA-PDDL 确定性档不可表达，由 PPDDL/控制层承载 :: NOTICE 2.8
;; 【不可落域】r6.3.2.1 :: 战斗单位主动性检定 (av ?u)/6 的概率分支同样需要概率效果 :: NOTICE 2.8
;; 【不可落域】21.2 :: 低士气军官/战斗单位的主动性检定 AV-1 仍是概率检定 :: NOTICE 2.8
;; 【不可落域】6.1 :: 整师堆叠、道路行军纵队与指挥链需要动态编队集合身份，MA-PDDL 无一等堆叠对象（以 in-range/same-org 谓词近似） :: NOTICE 2.2

;; 【规则】6-command 认知层 — 指挥状态（in-command/out-of-command）的感知与公开
;; 【方言】[认知] E-PDDL
;; 【代码】
;; 规则主干：指挥状态（in-command/out-of-command）的感知与公开
; ============================================================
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
; 本章内容:
;   - in-command / out-of-command / passed / failed / checked 是状态事实；
;     6.2 的指令状态是双方可见的公共信息（本块用 sensing + announcement 建模）。
;   - 6.1/6.4 的整师堆叠、道路行军纵队与指挥链需要动态集合与聚合（NOTICE §2.2 标记）。
;   - 6.31/6.32 的主动性检定是 D6 随机结果（AV/6）；E-PDDL 无概率效果，
;     骰点结果只能由控制层作为公开事件/感知结果给出（NOTICE §2.8 标记）。
; 悬置: 本章无新增自然语言歧义。
;; 【不可落域】6.1 :: 整师堆叠、道路行军纵队与指挥链需要动态堆叠集合与集合聚合，E-PDDL 固定对象模型无法表达 :: NOTICE 2.2
;; 【不可落域】6.4 :: 整师堆叠与道路行军纵队的动态集合判定无法用 E-PDDL 固定对象/聚合表达 :: NOTICE 2.2
;; 【不可落域】6.31 :: 军官主动性检定是 D6 随机掷骰（AV/6），E-PDDL 无概率效果，结果只能由控制层作为公开事件提供 :: NOTICE 2.8
;; 【不可落域】6.32 :: 战斗单位主动性检定是 D6 随机掷骰（AV/6），E-PDDL 无概率效果，结果只能由控制层作为公开事件提供 :: NOTICE 2.8
(:action announce-in-command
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
; ============================================================


;; 【规则】6.2 接受/脱离指挥互斥；6.3.2 主动性检定未通过（passed）只出现在脱离指挥时；6.2 军官重编 OOC 期间不接受指挥。
;; 【方言】[约束] PDDL3
;; 【代码】
;; 规则主干：6.2 接受/脱离指挥互斥；6.3.2 主动性检定未通过（passed）只出现在脱离指挥时；6.2 军官重编 OOC 期间不接受指挥。
(:constraints
  (and
    (always (forall (?u - unit)
      (not (and (in-command ?u) (out-of-command ?u)))))
    (always (forall (?u - combat-unit)
      (imply (passed ?u) (out-of-command ?u))))
    (always (forall (?o - officer)
      (imply (reorg-ooc ?o) (not (in-command ?o)))))))


;; 【规则】6.2 新的己方指挥环节开始自动重置上一回合的接受/脱离/已检定/通过/失败/OOC 标记：PDDL+ 事件消费 phase-command-start。
;; 【方言】[连续] PDDL+
;; 【代码】
;; 规则主干：6.2 新的己方指挥环节开始自动重置上一回合的接受/脱离/已检定/通过/失败/OOC 标记：PDDL+ 事件消费 phase-command-start。
(:event reset-command-phase
    :parameters ()
    :precondition (phase-command-start)
    :effect (and
      (not (phase-command-start))
      (forall (?x - object) (not (in-command ?x)))
      (forall (?x - object) (not (out-of-command ?x)))
      (forall (?o - unit) (not (checked ?o)))
      (forall (?u - unit) (not (passed ?u)))
      (forall (?u - unit) (not (failed ?u)))
      (forall (?o - unit) (not (reorg-ooc ?o))))
  )


;; 【规则】6-command 行动层 HTN（HDDL 1.0）：指挥环节重置、分配指挥点、主动性检定、结算标记
;; 【方言】[HDDL] 层次任务
;; 【代码】
;; 规则主干：6-command 行动层 HTN（HDDL 1.0）：指挥环节重置、分配指挥点、主动性检定、结算标记
; ------------------------------------------------------------
; 6-command — HDDL 1.0（:typing :hierarchy :negative-preconditions）
; 输入谓词（问题数据/控制层预计算）：can-allocate（含 cp 足够与 4 格范围）、
;   check-succeeds、unit-check-succeeds、in-range3、same-org。
; 阶段谓词 phase-command-start、phase-command、phase-command-end、phase-active-move
; 由控制层按 2-rules-chain 置真。NOTICE §1.x 无本章新增悬置。
; ------------------------------------------------------------
(define (domain napoleon-command-hddl)
  (:requirements :typing :hierarchy :negative-preconditions)
  (:types
    hex side - object
    unit - object
    combat-unit - unit
    officer - unit
    leader - unit
    infantry cavalry artillery - combat-unit
  )
  (:predicates
    (phase-command-start)
    (phase-command)
    (phase-command-end)
    (phase-active-move)
    (in-command ?u - unit)
    (out-of-command ?u - unit)
    (checked ?u - unit)
    (passed ?u - unit)
    (failed ?u - unit)
    (reorg-ooc ?u - unit)
    (is-commander ?l - leader)
    (in-range4 ?l - leader ?u - unit)
    (in-range3 ?o - officer ?u - combat-unit)
    (same-org ?u - combat-unit ?o - officer)
    (can-allocate ?l - leader ?o - officer ?u - unit)
    (check-succeeds ?o - officer)
    (unit-check-succeeds ?u - combat-unit)
    (command-points-spent ?l - leader)
  )
  ;; 【不可落域】r6.3.1.1 :: HDDL 无概率效果，军官主动性检定的随机结果由控制层随机源判定后以 check-succeeds 提供 :: NOTICE 2.8
  ;; 【不可落域】r6.3.2.1 :: HDDL 无概率效果，战斗单位主动性检定的随机结果由控制层随机源判定后以 unit-check-succeeds 提供 :: NOTICE 2.8
  (:tasks
    (command-start-reset ?u - unit)
    (allocate-command ?l - leader ?o - officer ?u - combat-unit)
    (auto-accept-task ?o - officer ?s - combat-unit)
    (officer-initiative ?o - officer)
    (unit-initiative ?u - combat-unit)
    (settle-command ?u - unit)
    (command-phase-step ?l - leader ?o - officer ?u - combat-unit)
  )
  (:action reset-command-state
    :parameters (?u - unit)
    :precondition (and (phase-command-start))
    :effect (and
      (not (in-command ?u))
      (not (out-of-command ?u))
      (not (checked ?u))
      (not (passed ?u))
      (not (failed ?u))
      (not (reorg-ooc ?u))
    )
  )
  (:action allocate-command-points
    :parameters (?l - leader ?o - officer ?u - unit)
    :precondition (and
      (phase-command)
      (is-commander ?l)
      (can-allocate ?l ?o ?u)
      (not (in-command ?o))
      (not (reorg-ooc ?o))
    )
    :effect (and
      (in-command ?o)
      (in-command ?u)
      (not (out-of-command ?o))
      (not (out-of-command ?u))
      (command-points-spent ?l)
    )
  )
  (:action auto-accept-subordinate
    :parameters (?o - officer ?s - combat-unit)
    :precondition (and
      (in-command ?o)
      (same-org ?s ?o)
      (in-range3 ?o ?s)
    )
    :effect (and (in-command ?s) (not (out-of-command ?s)))
  )
  (:action settle-command-marker
    :parameters (?u - unit)
    :precondition (and (phase-command-end) (not (in-command ?u)))
    :effect (out-of-command ?u)
  )
  (:action officer-check-pass
    :parameters (?o - officer)
    :precondition (and
      (phase-command)
      (not (in-command ?o))
      (not (checked ?o))
      (not (reorg-ooc ?o))
      (check-succeeds ?o)
    )
    :effect (and (in-command ?o) (checked ?o) (not (out-of-command ?o)))
  )
  (:action officer-check-fail
    :parameters (?o - officer)
    :precondition (and
      (phase-command)
      (not (in-command ?o))
      (not (checked ?o))
      (not (reorg-ooc ?o))
      (not (check-succeeds ?o))
    )
    :effect (and (out-of-command ?o) (checked ?o))
  )
  (:action unit-check-pass
    :parameters (?u - combat-unit)
    :precondition (and
      (phase-active-move)
      (out-of-command ?u)
      (unit-check-succeeds ?u)
    )
    :effect (passed ?u)
  )
  (:action unit-check-fail
    :parameters (?u - combat-unit)
    :precondition (and
      (phase-active-move)
      (out-of-command ?u)
      (not (unit-check-succeeds ?u))
    )
    :effect (failed ?u)
  )
  (:method m-command-start-reset
    :parameters (?u - unit)
    :task (command-start-reset ?u)
    :precondition (and (phase-command-start))
    :ordered-subtasks (and (t1 (reset-command-state ?u)))
  )
  (:method m-allocate-command
    :parameters (?l - leader ?o - officer ?u - combat-unit)
    :task (allocate-command ?l ?o ?u)
    :precondition (and
      (phase-command)
      (is-commander ?l)
      (can-allocate ?l ?o ?u)
      (not (in-command ?o))
      (not (reorg-ooc ?o))
      (same-org ?u ?o)
      (in-range3 ?o ?u)
    )
    :subtasks (and
      (t1 (allocate-command-points ?l ?o ?u))
      (t2 (auto-accept-task ?o ?u))
    )
    :ordering (and (< t1 t2))
  )
  (:method m-auto-accept
    :parameters (?o - officer ?s - combat-unit)
    :task (auto-accept-task ?o ?s)
    :precondition (and
      (in-command ?o)
      (same-org ?s ?o)
      (in-range3 ?o ?s)
    )
    :ordered-subtasks (and (t1 (auto-accept-subordinate ?o ?s)))
  )
  (:method m-officer-check-pass
    :parameters (?o - officer)
    :task (officer-initiative ?o)
    :precondition (and
      (phase-command)
      (not (in-command ?o))
      (not (checked ?o))
      (not (reorg-ooc ?o))
      (check-succeeds ?o)
    )
    :ordered-subtasks (and (t1 (officer-check-pass ?o)))
  )
  (:method m-officer-check-fail
    :parameters (?o - officer)
    :task (officer-initiative ?o)
    :precondition (and
      (phase-command)
      (not (in-command ?o))
      (not (checked ?o))
      (not (reorg-ooc ?o))
      (not (check-succeeds ?o))
    )
    :ordered-subtasks (and (t1 (officer-check-fail ?o)))
  )
  (:method m-unit-check-pass
    :parameters (?u - combat-unit)
    :task (unit-initiative ?u)
    :precondition (and
      (phase-active-move)
      (out-of-command ?u)
      (unit-check-succeeds ?u)
    )
    :ordered-subtasks (and (t1 (unit-check-pass ?u)))
  )
  (:method m-unit-check-fail
    :parameters (?u - combat-unit)
    :task (unit-initiative ?u)
    :precondition (and
      (phase-active-move)
      (out-of-command ?u)
      (not (unit-check-succeeds ?u))
    )
    :ordered-subtasks (and (t1 (unit-check-fail ?u)))
  )
  (:method m-settle-command
    :parameters (?u - unit)
    :task (settle-command ?u)
    :precondition (and (phase-command-end) (not (in-command ?u)))
    :ordered-subtasks (and (t1 (settle-command-marker ?u)))
  )
  (:method m-command-phase-step
    :parameters (?l - leader ?o - officer ?u - combat-unit)
    :task (command-phase-step ?l ?o ?u)
    :precondition (and
      (phase-command)
      (is-commander ?l)
      (can-allocate ?l ?o ?u)
    )
    :subtasks (and
      (t1 (allocate-command ?l ?o ?u))
      (t2 (officer-initiative ?o))
      (t3 (unit-initiative ?u))
    )
    :ordering (and (< t1 t2) (< t2 t3))
  )
)

;; 【规则】6-command — RDDL 2.0（IPPC 2011）自包含模型：分配指挥点/主动性检定/指挥状态（6.1/6.2/6.3）
;; 【方言】[随机] RDDL
;; 【代码】
// 规则主干：RDDL 2.0（IPPC 2011）自包含模型：分配指挥点/主动性检定/指挥状态（6.1/6.2/6.3）
// 6-command — RDDL 2.0 (IPPC 2011) self-contained model
// source: domain/chapter/6-command.rules.md
// r6.1.1: a commander with command points >= 1 assigns a command point to an
// officer and a command target in range 4; the officer and target become
// in-command.  The officer-accepted closure (same-org units in range 3 also
// accept) is applied by the in-command' CPF, as in the PDDL conditional effect.
// r6.3.1/r6.3.2: officer/unit initiative checks succeed with AV/6 (low-morale
// variants with (AV-1)/6), sampled by the intermediate Bernoulli nodes
// roll-success / roll-success-low.  A fresh command phase clears the flags.
// may-move / can-advance / can-bridge derived predicates are comments (they
// are consumers in chapters 7/12/18); in-command / out-of-command / passed are
// the public state consumed there.
// NOTICE §5.2: phase-command / phase-active-move are the control-layer phase
// flags; NOTICE §2.2: force/stack aggregation is represented by the same-org,
// range and cp data (the command-point budget is a numeric fluent).
domain command-6 {
	requirements = { reward-deterministic };

	types {
		unit : object;
	};

	pvariables {
		leader(unit) : { non-fluent, bool, default = false };
		officer(unit) : { non-fluent, bool, default = false };
		is-commander(unit) : { non-fluent, bool, default = false };
		combat-unit(unit) : { non-fluent, bool, default = false };
		low-morale(unit) : { non-fluent, bool, default = false };
		same-org(unit, unit) : { non-fluent, bool, default = false };
		in-range3(unit, unit) : { non-fluent, bool, default = false };
		in-range4(unit, unit) : { non-fluent, bool, default = false };
		av(unit) : { non-fluent, int, default = 2 };

		in-command(unit) : { state-fluent, bool, default = false };
		out-of-command(unit) : { state-fluent, bool, default = false };
		checked(unit) : { state-fluent, bool, default = false };
		passed(unit) : { state-fluent, bool, default = false };
		failed(unit) : { state-fluent, bool, default = false };
		reorg-ooc(unit) : { state-fluent, bool, default = false };
		cp(unit) : { state-fluent, int, default = 0 };
		phase-command : { state-fluent, bool, default = false };
		phase-active-move : { state-fluent, bool, default = false };

		roll-success(unit) : { interm-fluent, bool, level = 1 };
		roll-success-low(unit) : { interm-fluent, bool, level = 1 };

		assign-command-points(unit, unit, unit) : { action-fluent, bool, default = false };
		officer-check(unit) : { action-fluent, bool, default = false };
		officer-check-low-morale(unit) : { action-fluent, bool, default = false };
		unit-check(unit) : { action-fluent, bool, default = false };
		unit-check-low-morale(unit) : { action-fluent, bool, default = false };
		begin-command-phase : { action-fluent, bool, default = false };
		begin-active-move-phase : { action-fluent, bool, default = false };
	};

	cpfs {
		roll-success(?u) = Bernoulli( av(?u) / 6.0 );
		roll-success-low(?u) = Bernoulli( ( av(?u) - 1 ) / 6.0 );

		in-command'(?u) =
			if ( begin-command-phase )
			then KronDelta(false)
			else if (
				( exists_{?l : unit, ?o : unit} [ assign-command-points(?l, ?o, ?u) ] ) |
				( exists_{?l : unit, ?t : unit} [ assign-command-points(?l, ?u, ?t) ] ) |
				( officer-check(?u) ^ roll-success(?u) ) |
				( officer-check-low-morale(?u) ^ roll-success-low(?u) ) |
				( exists_{?o : unit} [ officer-check(?o) ^ roll-success(?o) ^ same-org(?u, ?o) ^ in-range3(?o, ?u) ] ) |
				( exists_{?o : unit} [ officer-check-low-morale(?o) ^ roll-success-low(?o) ^ same-org(?u, ?o) ^ in-range3(?o, ?u) ] )
			)
			then KronDelta(true)
			else KronDelta(in-command(?u));

		out-of-command'(?u) =
			if ( begin-command-phase )
			then KronDelta(false)
			else if ( ( officer-check(?u) ^ ~roll-success(?u) ) | ( officer-check-low-morale(?u) ^ ~roll-success-low(?u) ) )
			then KronDelta(true)
			else if (
				( exists_{?l : unit, ?o : unit} [ assign-command-points(?l, ?o, ?u) ] ) |
				( exists_{?l : unit, ?t : unit} [ assign-command-points(?l, ?u, ?t) ] )
			)
			then KronDelta(false)
			else KronDelta(out-of-command(?u));

		checked'(?u) =
			if ( begin-command-phase )
			then KronDelta(false)
			else if ( officer-check(?u) | officer-check-low-morale(?u) )
			then KronDelta(true)
			else KronDelta(checked(?u));

		passed'(?u) =
			if ( begin-command-phase )
			then KronDelta(false)
			else if ( ( unit-check(?u) ^ roll-success(?u) ) | ( unit-check-low-morale(?u) ^ roll-success-low(?u) ) )
			then KronDelta(true)
			else KronDelta(passed(?u));

		failed'(?u) =
			if ( begin-command-phase )
			then KronDelta(false)
			else if ( ( unit-check(?u) ^ ~roll-success(?u) ) | ( unit-check-low-morale(?u) ^ ~roll-success-low(?u) ) )
			then KronDelta(true)
			else KronDelta(failed(?u));

		cp'(?u) =
			if ( ( exists_{?o : unit, ?t : unit} [ assign-command-points(?u, ?o, ?t) ] ) )
			then KronDelta(cp(?u) - 1)
			else KronDelta(cp(?u));

		reorg-ooc'(?u) = KronDelta(reorg-ooc(?u));

		phase-command' =
			if ( begin-command-phase )
			then KronDelta(true)
			else if ( begin-active-move-phase )
			then KronDelta(false)
			else KronDelta(phase-command);

		phase-active-move' =
			if ( begin-active-move-phase )
			then KronDelta(true)
			else if ( begin-command-phase )
			then KronDelta(false)
			else KronDelta(phase-active-move);
	};

	state-action-constraints {
		forall_{?l : unit, ?o : unit, ?u : unit} [
			assign-command-points(?l, ?o, ?u) =>
				phase-command ^ leader(?l) ^ officer(?o) ^ is-commander(?l) ^
				( cp(?l) >= 1 ) ^ in-range4(?l, ?o) ^ in-range4(?l, ?u) ^
				~in-command(?o) ^ ~reorg-ooc(?o)
		];

		forall_{?o : unit} [
			officer-check(?o) =>
				officer(?o) ^ phase-command ^ ~in-command(?o) ^ ~checked(?o) ^
				~reorg-ooc(?o) ^ ~low-morale(?o)
		];
		forall_{?o : unit} [
			officer-check-low-morale(?o) =>
				officer(?o) ^ phase-command ^ ~in-command(?o) ^ ~checked(?o) ^
				~reorg-ooc(?o) ^ low-morale(?o)
		];

		forall_{?u : unit} [
			unit-check(?u) =>
				phase-active-move ^ out-of-command(?u) ^ ~low-morale(?u) ^
				~( exists_{?o : unit} [
					officer(?o) ^ checked(?o) ^ same-org(?u, ?o) ^ in-range3(?o, ?u)
				] )
		];
		forall_{?u : unit} [
			unit-check-low-morale(?u) =>
				phase-active-move ^ out-of-command(?u) ^ low-morale(?u) ^
				~( exists_{?o : unit} [
					officer(?o) ^ checked(?o) ^ same-org(?u, ?o) ^ in-range3(?o, ?u)
				] )
		];

		begin-command-phase => ~phase-command;
		begin-active-move-phase => phase-command;

		// invariants (6.2/6.3.2)
		forall_{?u : unit} [ ~( in-command(?u) ^ out-of-command(?u) ) ];
		forall_{?u : unit} [ passed(?u) => out-of-command(?u) ];
		forall_{?u : unit} [ failed(?u) => out-of-command(?u) ];
	};

	reward =
		  ( if ( ( exists_{?l : unit, ?o : unit, ?u : unit} [ assign-command-points(?l, ?o, ?u) ] ) ) then 1 else 0 )
		+ ( if ( ( exists_{?o : unit} [ officer-check(?o) | officer-check-low-morale(?o) ] ) ) then 1 else 0 )
		+ ( if ( ( exists_{?u : unit} [ unit-check(?u) | unit-check-low-morale(?u) ] ) ) then 1 else 0 );
}

non-fluents command-6-nf {
	domain = command-6;
	objects {
		unit : { red-cmd, red-off, red-off-low, red-infc, red-ooc };
	};
	non-fluents {
		leader(red-cmd);
		leader(red-off);
		leader(red-off-low);
		officer(red-off);
		officer(red-off-low);
		is-commander(red-cmd);
		combat-unit(red-infc);
		combat-unit(red-ooc);
		low-morale(red-off-low);
		same-org(red-off, red-infc);
		same-org(red-off-low, red-infc);
		in-range4(red-cmd, red-off);
		in-range4(red-cmd, red-infc);
		in-range3(red-off, red-infc);
		in-range3(red-off-low, red-infc);
		in-range3(red-off, red-off);
		in-range3(red-off-low, red-off-low);
		av(red-cmd) = 4;
		av(red-off) = 3;
		av(red-off-low) = 3;
		av(red-infc) = 2;
		av(red-ooc) = 2;
	};
}

instance command-6-pilot {
	domain = command-6;
	non-fluents = command-6-nf;
	init-state {
		phase-command = true;
		phase-active-move = false;
		cp(red-cmd) = 2;
		out-of-command(red-ooc) = true;
	};
	max-nondef-actions = 1;
	horizon = 4;
	discount = 1.0;
}
