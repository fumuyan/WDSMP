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
# 21-morale 多方言规则源

;; 【规则】21-morale 领域声明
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
    (canceled-order ?u - unit)
    (casualty-recorded ?u - unit)
    (eliminated ?u - unit)
    (formation-of ?u - unit ?f - formation)
    (low-morale-formation ?f - formation)
    (low-morale-unit ?u - unit)
    (out-of-supply ?u - unit)
    (small-formation ?f - formation)
  )

;; 【规则】21-morale 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:functions
    (casualty-marker ?f - formation)
    (full-strength-count ?u - unit)
    (morale-level ?f - formation)
  )

;; 【规则】21-morale derived — 21.1：伤亡标记达到或超过士气低落等级；出现在战斗中的单位少于 3 个的 / 编制（small-formation 数据）只会因缺补给而士气低落，不由此派生触发。
;; 【方言】[派生] PDDL2.2；[数值] PDDL2.1
;; 【代码】
(:derived (low-morale-formation ?f - formation)
    (and
      (>= (casualty-marker ?f) (morale-level ?f))
      (not (small-formation ?f))))

;; 【规则】21-morale derived — 21 的三个触发：编制低士气、断补（17.2）、解除行军命令（20.23）
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (low-morale-unit ?u - unit)
    (or
      (exists (?f - formation)
        (and (formation-of ?u ?f) (low-morale-formation ?f)))
      (out-of-supply ?u)
      (canceled-order ?u)))

;; 【规则】21-morale action — 每个被消灭战斗单位只登记一次；其完整战斗力格数由 full-strength-count 给出。 / 21.3 的重组在 22 的 reorganize* 中反向扣减并清除 casualty-recorded。
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:action record-casualty
    :parameters (?u - combat-unit)
    :precondition (and
      (eliminated ?u)
      (not (casualty-recorded ?u)))
    :effect (and
      (forall (?f - formation)
        (when (formation-of ?u ?f)
          (increase (casualty-marker ?f) (full-strength-count ?u))))
      (casualty-recorded ?u)
    )
  )
