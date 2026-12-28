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
(:functions
    (av ?u - unit)
    (cp ?l - leader)
  )

;; 【规则】6-command derived — - 6.1 步骤 1 末句的“军官接受 -> 3 格内同编制单位自动接受”写成条件效果 / （若要按 6.1 S3 作为系统公理，也可改写成 :derived）。
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (is-commander ?l - leader)
    (or (exists (?c - commander) (= ?c ?l))
        (exists (?co - commander-officer) (= ?co ?l))))

;; 【规则】6-command action — 6.2：新的己方指挥环节开始时重置上一回合的“接受指挥/脱离指挥/已检定”
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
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
(:derived (may-move ?u - unit)
    (or (effectively-in-command ?u) (passed ?u)))

;; 【规则】6-command derived — 6.2 S2 + S8：接受指挥可战后推进；脱离指挥不能
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (can-advance ?u - unit)
    (effectively-in-command ?u))

;; 【规则】6-command derived — 6.2 S6：脱离指挥不能破坏/修复跨桥
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (can-bridge ?u - unit)
    (effectively-in-command ?u))

;; 【规则】6-command action — ---------- r6.1.1：分配指挥点（6.1 步骤 1） ---------- / 规则 r6.1.1
;; 【方言】[数值] PDDL2.1
;; 【代码】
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

;; 【不可落域】r6.3.1.1 :: 军官主动性检定 (av ?o)/6 的概率分支需要 probabilistic 效果，MA-PDDL 确定性档不可表达，由 PPDDL/控制层承载 :: NOTICE 2.8
;; 【不可落域】r6.3.2.1 :: 战斗单位主动性检定 (av ?u)/6 的概率分支同样需要 probabilistic 效果 :: NOTICE 2.8
;; 【不可落域】21.2 :: 低士气军官/战斗单位的主动性检定 AV-1 仍是概率检定 :: NOTICE 2.8
;; 【不可落域】6.1 :: 整师堆叠、道路行军纵队与指挥链需要动态编队集合身份，MA-PDDL 无一等堆叠对象（以 in-range/same-org 谓词近似） :: NOTICE 2.2
