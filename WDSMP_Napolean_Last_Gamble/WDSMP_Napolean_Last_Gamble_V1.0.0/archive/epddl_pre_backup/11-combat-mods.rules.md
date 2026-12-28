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
# 11-combat-mods 多方言规则源

;; 【规则】11-combat-mods 领域声明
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
    (cavalry ?u - unit)
    (combined-arms ?u - unit)
    (committed ?s - side)
    (guard ?u - unit)
    (guard-infantry ?u - unit)
    (formation-of ?u - unit ?f - formation)
    (guard-morale-exempt ?f - formation)
    (guard-morale-done ?f - formation)
    (guard-morale-pending ?f - formation)
    (infantry ?u - unit)
    (napoleon ?u - unit)
    (napoleon-shift ?u - unit)
    (phase-combat)
    (side-of ?u - unit ?s - side)
    (stacked-with ?u - unit ?v - unit)
  )

;; 【规则】11-combat-mods 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:functions
    (column-shift ?s - side)
    (strength ?u - unit)
    (morale ?f - formation)
  )

;; 【规则】11-combat-mods derived — 查表消费。11.3 的“近卫步兵进攻且结果 Ae/Ar/Ex -> 编制士气永久 -4” / 是 12 结果执行时的触发效果，写在接口注释里。
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (combined-arms ?u - unit)
    (and
      (exists (?i - unit) (and (stacked-with ?u ?i) (infantry ?i)))
      (exists (?g - unit) (and (stacked-with ?u ?g) (artillery ?g)))
      (exists (?c - unit) (and (stacked-with ?u ?c) (cavalry ?c)))))

;; 【规则】11-combat-mods derived — 11.4：拿破仑与参战部队堆叠
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (napoleon-shift ?u - unit)
    (exists (?n - unit) (and (napoleon ?n) (stacked-with ?u ?n))))

;; 【规则】11-combat-mods action — 11.3：押上近卫步兵进攻且结果 Ae/Ar/Ex -> 其编制士气永久 -4
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:action guard-morale-penalty
    :parameters (?f - formation)
    :precondition (and
      (phase-combat)
      (guard-morale-pending ?f)
      (not (guard-morale-done ?f))
      (not (guard-morale-exempt ?f))
    )
    :effect (and
      (decrease (morale ?f) 4)
      (not (guard-morale-pending ?f))
      (guard-morale-done ?f)
    )
  )

;; 【规则】11-combat-mods action — ---------- r11.3：押上近卫单位 ---------- / 规则 r11.3.1
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:action commit-guard
    :parameters (?g - unit ?s - side)
    :precondition (and
      (phase-combat)
      (guard ?g)
      (side-of ?g ?s)
      (not (committed ?s))         ; 每局每方一次
    )
    :effect (and
      (committed ?s)
      (increase (column-shift ?s) 1)  ; 战斗结果表正向一列
    )
  )
