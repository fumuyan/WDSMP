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
# 15-fortifications 多方言规则源

;; 【规则】15-fortifications 领域声明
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
    (artillery ?u - unit)
    (at ?u - unit ?h - hex)
    (castle ?h - hex)
    (castle-active ?h - hex)
    (cavalry ?u - unit)
    (fortification ?h - hex)
    (fortification-forbidden)
    (fire-fortification-forbidden ?h - hex)
    (castle-defense ?h - hex)
    (low-morale-unit ?u - unit)
    (infantry ?u - unit)
    (moved ?u - unit)
    (phase-move)
    (vehicle ?u - unit)
  )

;; 【规则】15-fortifications 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:functions
    (infantry-count ?h - hex)
  )

;; 【规则】15-fortifications derived — 这些修正落在 4.x（控制区）、11.x（兵种协同/地形）、12.x（结果）、 / 13.x（炮击）、14.x（冲锋）的前置或效果里，本域只写构筑动作与城堡生效的派生。
;; 【方言】[派生] PDDL2.2；[数值] PDDL2.1
;; 【代码】
(:derived (castle-active ?h - hex)
    (and
      (castle ?h)
      (<= (infantry-count ?h) 2)
      (not (exists (?u - unit)
             (and (at ?u ?h)
                  (or (artillery ?u) (cavalry ?u) (vehicle ?u)))))))

;; 【规则】15-fortifications derived — 15.22：城堡防御修正生效（城堡有效且并非全部守军士气低落）
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (castle-defense ?h - hex)
    (and (castle-active ?h)
         (exists (?u - unit) (and (at ?u ?h) (not (low-morale-unit ?u))))))

;; 【规则】15-fortifications action — 构筑格中至少有 2 个在本移动阶段未移动的步兵；城镇中只需 2 点兵力的步兵。 / 规则 r15.3.2.1
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
  (:action build-fortification
    :parameters (?h - hex ?i1 ?i2 - unit)
    :precondition (and
      (phase-move)
      (at ?i1 ?h)
      (at ?i2 ?h)
      (infantry ?i1)
      (infantry ?i2)
      (not (= ?i1 ?i2))
      (not (moved ?i1))
      (not (moved ?i2))
      (not (fortification ?h))
      ; 23.13/23.15：天气/着火格禁止构筑工事化阵地
      (not (fortification-forbidden))
      (not (fire-fortification-forbidden ?h))
    )
    :effect (and (fortification ?h))
  )

;; 【规则】15.33 构筑工事化阵地——掷骰表（1 完成，2–6 施工中）
;; 【方言】[随机] PPDDL
;; 【代码】
(:predicates
    (fortification-building ?h - hex)
  )

(:action build-fortification-roll
    :parameters (?h - hex ?i1 ?i2 - unit)
    :precondition (and
      (phase-move)
      (at ?i1 ?h)
      (at ?i2 ?h)
      (infantry ?i1)
      (infantry ?i2)
      (not (= ?i1 ?i2))
      (not (moved ?i1))
      (not (moved ?i2))
      (not (fortification ?h))
      (not (fortification-building ?h))
      (not (fortification-forbidden))
      (not (fire-fortification-forbidden ?h))
    )
    :effect (probabilistic
      (/ 1 6)
      (and (fortification ?h) (not (fortification-building ?h)))
      (/ 5 6)
      (and (fortification-building ?h) (not (fortification ?h)))
    )
  )
