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
# 9-expulsion 多方言规则源

;; 【规则】9-expulsion 领域声明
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
    (hidden ?u - unit)
    (revealed ?u - unit)
    (adjacent ?h1 ?h2 - hex)
    (at ?u - unit ?h - hex)
    (expelled ?d - unit)
    (movement-ended ?u - unit)
    (must-attack ?u - unit ?d - unit)
    (phase-move)
    (retreat-pending ?d - unit)
    (road-march ?u - unit)
    (side-of ?u - unit ?s - side)
    (vedette ?u - unit)
  )

;; 【规则】9-expulsion 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:functions
    (attack-strength ?u - unit)
    (defense-strength ?h - hex ?s - side)
    (expelled-count ?d - unit)
    (move-cost ?h - hex)
    (retreat-distance ?u - unit)
    (mp ?u - unit)
  )

;; 【规则】9-expulsion action — 至该格的所有单位战斗力之和”，PDDL 不能聚合，需由状态维护或外部计算。 / 规则 r9.1.1.1
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:action expel
    :parameters (?u - unit ?d - unit ?h ?he - hex ?s - side)
    :precondition (and
      (phase-move)
      (at ?u ?h)
      (at ?d ?he)
      (adjacent ?h ?he)
      (side-of ?u ?s)
      (active ?s)
      (not (side-of ?d ?s))              ; 敌方
      (not (vedette ?u))                 ; 9.14：侦骑不能尝试驱逐
      (>= (mp ?u) (move-cost ?he))       ; 9.11：先支付敌方格的消耗
      (< (expelled-count ?d) 2)          ; 9.21：同一单位最多被驱逐 2 次
    )
    :effect (and
      (decrease (mp ?u) (move-cost ?he))
      ; 9.12：双方展示相关单位
      (not (hidden ?u)) (revealed ?u)
      (not (hidden ?d)) (revealed ?d)

      ; 成功：对侦骑总是成功；否则战斗力比 >= 5:1
      (when
        (or (vedette ?d)
            (>= (/ (attack-strength ?u) (defense-strength ?h ?s)) 5))
        (and
          (not (at ?u ?h))
          (at ?u ?he)                    ; 进入空出的格
          (retreat-pending ?d)           ; 12.3 的撤退 2 格
          (assign (retreat-distance ?d) 2)
          (expelled ?d)
          (increase (expelled-count ?d) 1)))

      ; 失败：移除道路行军标记、移动终止、下一战斗阶段必须进攻
      (when
        (and (not (vedette ?d))
             (< (/ (attack-strength ?u) (defense-strength ?h ?s)) 5))
        (and
          (not (road-march ?u))
          (not (road-march ?d))
          (movement-ended ?u)
          (must-attack ?u ?d))))
  )
