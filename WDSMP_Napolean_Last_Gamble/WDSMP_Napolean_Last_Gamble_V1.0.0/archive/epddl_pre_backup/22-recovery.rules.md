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
# 22-recovery 多方言规则源

;; 【规则】22-recovery 领域声明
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
    (active ?s - side)
    (adjacent ?h1 ?h2 - hex)
    (at ?u - unit ?h - hex)
    (casualty-recorded ?u - unit)
    (can-reorganize ?l - leader ?u - combat-unit)
    (can-reorganize-vedette ?l - leader ?v - vedette)
    (eliminated ?u - unit)
    (empty ?h - hex)
    (ezoc__recovery ?h - hex)
    (formation-of ?u - unit ?f - formation)
    (general-retreat-bonus ?u - unit)
    (in-range4 ?l - leader ?x - object)
    (is-commander ?l - leader)
    (low-morale-unit ?u - unit)
    (night)
    (ooc ?l - leader)
    (phase-command-start)
    (phase-recovery)
    (phase-recovery-start)
    (phase-reorg)
    (phase-reorg-start)
    (recon-eliminated ?v - vedette)
    (recovered ?u - unit)
    (recovery-tested ?u - unit)
    (reduced ?u - unit)
    (reorg-checked ?u - unit)
    (reorg-ooc ?o - unit)
    (same-org ?u - combat-unit ?o - officer)
    (same-org-vedette ?v - vedette ?o - officer)
    (side-of ?u - unit ?s - side)
    (vedette ?u - unit)
    (waiting ?u - unit)
  )

;; 【规则】22-recovery 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:functions
    (av ?u - unit)
    (casualty-marker ?f - formation)
    (full-strength-count ?u - unit)
    (printed-av ?u - unit)
  )

;; 【规则】22-recovery action — ---------- 22.12 的辅助：控制层在回复环节开始时置 phase-recovery-start ----------
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
(:action begin-recovery-phase
    :parameters ()
    :precondition (and (phase-recovery) (phase-recovery-start))
    :effect (and
      (not (phase-recovery-start))
      (forall (?u - combat-unit) (not (recovery-tested ?u)))
    )
  )

;; 【规则】22-recovery action
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
(:action begin-reorg-phase
    :parameters ()
    :precondition (and (phase-reorg) (phase-reorg-start))
    :effect (and (not (phase-reorg-start))
      (forall (?u - combat-unit) (not (reorg-checked ?u))))
  )

;; 【规则】22-recovery action — ---------- r22.1.2.1：22.12 回复（每单位每环节一次；用所印主动值；当前玩家） ----------
;; 【方言】[随机] PPDDL；[数值] PDDL2.1
;; 【代码】
(:action recover-unit
    :parameters (?u - combat-unit ?s - side)
    :precondition (and
      (phase-recovery)
      (waiting ?u)
      (not (night))
      (not (phase-recovery-start))
      (not (recovery-tested ?u))
      (side-of ?u ?s)
      (active ?s)
    )
    :effect (probabilistic
      (/ (printed-av ?u) 6)
      (and (not (waiting ?u)) (recovered ?u) (reduced ?u) (recovery-tested ?u))
      (- 1 (/ (printed-av ?u) 6))
      (and (recovery-tested ?u))
    )
  )

;; 【规则】22-recovery action — ---------- r22.1.3.1：22.13 夜晚自动回复（环节开始一次性） ----------
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
(:action night-auto-recovery
    :parameters (?s - side)
    :precondition (and (phase-recovery) (night) (phase-recovery-start) (active ?s))
    :effect (and
      (not (phase-recovery-start))
      (forall (?u - combat-unit)
        (when (and (waiting ?u) (side-of ?u ?s))
          (and (not (waiting ?u)) (recovered ?u) (reduced ?u) (recovery-tested ?u))))
    )
  )

;; 【规则】22-recovery derived — ---------- 22.23/22.24 派生：谁能重组谁、谁不脱离指挥 ----------
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (is-commander ?l - leader)
    (or (exists (?c - commander) (= ?c ?l))
        (exists (?co - commander-officer) (= ?co ?l))))

;; 【规则】22-recovery derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (can-reorganize ?l - leader ?u - combat-unit)
    (or
      (exists (?o - officer) (and (= ?o ?l) (same-org ?u ?o)))
      (and (is-commander ?l)
           (exists (?o - officer) (and (in-range4 ?l ?o) (same-org ?u ?o))))))

;; 【规则】22-recovery derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (can-reorganize-vedette ?l - leader ?v - vedette)
    (or
      (exists (?o - officer) (and (= ?o ?l) (same-org-vedette ?v ?o)))
      (and (is-commander ?l)
           (exists (?o - officer) (and (in-range4 ?l ?o) (same-org-vedette ?v ?o))))))

;; 【规则】22-recovery action — ---------- 22.22 + 22.24：重组（2 个战斗单位 + 0–3 个侦骑） ----------
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:action reorganize
    :parameters (?l - leader ?h - hex ?u1 ?u2 - combat-unit)
    :precondition (and
      (phase-reorg) (at ?l ?h) (not (ezoc__recovery ?h))
      (recovered ?u1) (recovered ?u2) (not (= ?u1 ?u2))
      (can-reorganize ?l ?u1) (can-reorganize ?l ?u2)
    )
    :effect (and
      (not (recovered ?u1)) (at ?u1 ?h)
      (not (recovered ?u2)) (at ?u2 ?h)
      ; 21.3：重组时伤亡标记下降所带回战斗单位的完整战斗力格数
      (forall (?f - formation)
        (when (formation-of ?u1 ?f)
          (decrease (casualty-marker ?f) (full-strength-count ?u1))))
      (forall (?f - formation)
        (when (formation-of ?u2 ?f)
          (decrease (casualty-marker ?f) (full-strength-count ?u2))))
      (not (casualty-recorded ?u1))
      (not (casualty-recorded ?u2))
      (when (not (is-commander ?l)) (and (ooc ?l) (reorg-ooc ?l)))
    )
  )

;; 【规则】22-recovery action
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:action reorganize-vedette1
    :parameters (?l - leader ?h - hex ?u1 ?u2 - combat-unit ?v1 - vedette)
    :precondition (and
      (phase-reorg) (at ?l ?h) (not (ezoc__recovery ?h))
      (recovered ?u1) (recovered ?u2) (not (= ?u1 ?u2))
      (can-reorganize ?l ?u1) (can-reorganize ?l ?u2)
      (recovered ?v1) (vedette ?v1) (can-reorganize-vedette ?l ?v1)
    )
    :effect (and
      (not (recovered ?u1)) (at ?u1 ?h)
      (not (recovered ?u2)) (at ?u2 ?h)
      (not (recovered ?v1)) (at ?v1 ?h)
      ; 21.3：重组时伤亡标记下降所带回战斗单位的完整战斗力格数
      (forall (?f - formation)
        (when (formation-of ?u1 ?f)
          (decrease (casualty-marker ?f) (full-strength-count ?u1))))
      (forall (?f - formation)
        (when (formation-of ?u2 ?f)
          (decrease (casualty-marker ?f) (full-strength-count ?u2))))
      (not (casualty-recorded ?u1))
      (not (casualty-recorded ?u2))
      (when (not (is-commander ?l)) (and (ooc ?l) (reorg-ooc ?l)))
    )
  )

;; 【规则】22-recovery action
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:action reorganize-vedette2
    :parameters (?l - leader ?h - hex ?u1 ?u2 - combat-unit ?v1 ?v2 - vedette)
    :precondition (and
      (phase-reorg) (at ?l ?h) (not (ezoc__recovery ?h))
      (recovered ?u1) (recovered ?u2) (not (= ?u1 ?u2))
      (can-reorganize ?l ?u1) (can-reorganize ?l ?u2)
      (recovered ?v1) (recovered ?v2) (not (= ?v1 ?v2))
      (vedette ?v1) (vedette ?v2)
      (can-reorganize-vedette ?l ?v1) (can-reorganize-vedette ?l ?v2)
    )
    :effect (and
      (not (recovered ?u1)) (at ?u1 ?h)
      (not (recovered ?u2)) (at ?u2 ?h)
      (not (recovered ?v1)) (at ?v1 ?h)
      (not (recovered ?v2)) (at ?v2 ?h)
      ; 21.3：重组时伤亡标记下降所带回战斗单位的完整战斗力格数
      (forall (?f - formation)
        (when (formation-of ?u1 ?f)
          (decrease (casualty-marker ?f) (full-strength-count ?u1))))
      (forall (?f - formation)
        (when (formation-of ?u2 ?f)
          (decrease (casualty-marker ?f) (full-strength-count ?u2))))
      (not (casualty-recorded ?u1))
      (not (casualty-recorded ?u2))
      (when (not (is-commander ?l)) (and (ooc ?l) (reorg-ooc ?l)))
    )
  )

;; 【规则】22-recovery action
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:action reorganize-vedette3
    :parameters (?l - leader ?h - hex ?u1 ?u2 - combat-unit ?v1 ?v2 ?v3 - vedette)
    :precondition (and
      (phase-reorg) (at ?l ?h) (not (ezoc__recovery ?h))
      (recovered ?u1) (recovered ?u2) (not (= ?u1 ?u2))
      (can-reorganize ?l ?u1) (can-reorganize ?l ?u2)
      (recovered ?v1) (recovered ?v2) (recovered ?v3)
      (not (= ?v1 ?v2)) (not (= ?v1 ?v3)) (not (= ?v2 ?v3))
      (vedette ?v1) (vedette ?v2) (vedette ?v3)
      (can-reorganize-vedette ?l ?v1) (can-reorganize-vedette ?l ?v2)
      (can-reorganize-vedette ?l ?v3)
    )
    :effect (and
      (not (recovered ?u1)) (at ?u1 ?h)
      (not (recovered ?u2)) (at ?u2 ?h)
      (not (recovered ?v1)) (at ?v1 ?h)
      (not (recovered ?v2)) (at ?v2 ?h)
      (not (recovered ?v3)) (at ?v3 ?h)
      ; 21.3：重组时伤亡标记下降所带回战斗单位的完整战斗力格数
      (forall (?f - formation)
        (when (formation-of ?u1 ?f)
          (decrease (casualty-marker ?f) (full-strength-count ?u1))))
      (forall (?f - formation)
        (when (formation-of ?u2 ?f)
          (decrease (casualty-marker ?f) (full-strength-count ?u2))))
      (not (casualty-recorded ?u1))
      (not (casualty-recorded ?u2))
      (when (not (is-commander ?l)) (and (ooc ?l) (reorg-ooc ?l)))
    )
  )

;; 【规则】22-recovery action — ---------- 22.22 堆叠超限时可移开原格单位（非规则动作） ----------
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
(:action displace-unit
    :parameters (?u - unit ?h ?to - hex)
    :precondition (and (phase-reorg) (at ?u ?h) (adjacent ?h ?to) (empty ?to))
    :effect (and (not (at ?u ?h)) (at ?u ?to))
  )

;; 【规则】22-recovery action — ---------- 22.23 + 21.2：低士气编制重组时的消灭风险（5–6 消灭） ----------
;; 【方言】[随机] PPDDL
;; 【代码】
(:action low-morale-reorg-check
    :parameters (?u - combat-unit)
    :precondition (and (phase-reorg) (recovered ?u)
                       (low-morale-unit ?u) (not (general-retreat-bonus ?u))
                       (not (reorg-checked ?u)))
    :effect (probabilistic
      (/ 2 6)
      (and (eliminated ?u) (not (recovered ?u)) (reorg-checked ?u))
      (/ 4 6)
      (and (not (eliminated ?u)) (reorg-checked ?u))
    )
  )

;; 【规则】22-recovery action — 20.51 + 21.2：全体撤退命令下达回合，低士气部队重组掷骰 +1。 / 正常 5-6 消灭（2/6）；+1 后 4-6 消灭（3/6）。
;; 【方言】[随机] PPDDL
;; 【代码】
(:action low-morale-reorg-check-general-retreat
    :parameters (?u - combat-unit)
    :precondition (and (phase-reorg) (recovered ?u)
                       (low-morale-unit ?u) (general-retreat-bonus ?u)
                       (not (reorg-checked ?u)))
    :effect (probabilistic
      (/ 3 6)
      (and (eliminated ?u) (not (recovered ?u)) (reorg-checked ?u))
      (/ 3 6)
      (and (not (eliminated ?u)) (reorg-checked ?u))
    )
  )

;; 【规则】22-recovery action — ---------- 22.24：下一己方指挥环节开始清除脱离指挥标记 ----------
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
(:action clear-reorg-ooc
    :parameters ()
    :precondition (phase-command-start)
    :effect (and
      (forall (?o - unit) (not (reorg-ooc ?o)))
      (forall (?l - leader) (not (ooc ?l)))
    )
  )

;; 【规则】22-recovery action — ---------- 22.25：侦骑进入等待回复栏（战斗/侦察两种来源） ----------
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
(:action vedette-to-waiting
    :parameters (?v - vedette)
    :precondition (and (eliminated ?v) (not (waiting ?v)) (not (recovered ?v)))
    :effect (and (waiting ?v) (not (eliminated ?v)))
  )

;; 【规则】22-recovery action
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
(:action recon-vedette-to-waiting
    :parameters (?v - vedette)
    :precondition (recon-eliminated ?v)
    :effect (and (waiting ?v) (not (recon-eliminated ?v)))
  )
