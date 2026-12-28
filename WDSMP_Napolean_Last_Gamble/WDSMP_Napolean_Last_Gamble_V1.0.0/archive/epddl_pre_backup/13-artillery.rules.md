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
# 13-artillery 多方言规则源

;; 【规则】13-artillery 领域声明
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
    (bridge-edge ?h1 ?h2 - hex)
    (frozen-edge ?h1 ?h2 - hex)
    (river-edge ?h1 ?h2 - hex)
    (orchard ?h - hex)
    (town ?h - hex)
    (leader ?u - unit)
    (low-morale-unit ?u - unit)
    (bombarded-unit ?u - unit)
    (phase-bombard-start)
    (adjacent ?h1 ?h2 - hex)
    (artillery ?u - unit)
    (at ?u - unit ?h - hex)
    (bomb-result ?h - hex ?r - result)
    (bomb-table ?c - column ?d - roll ?r - result)
    (bombarded ?h - hex)
    (castle ?h - hex)
    (enemy-occupied ?h - hex)
    (bombard-forbidden)
    (fire-bombard-forbidden ?h - hex)
    (ezoc__artillery ?h - hex)
    (los ?h1 ?h2 - hex)
    (phase-bombard)
    (phase-reaction)
    (road-march ?u - unit)
    (stacked-with ?u - unit ?v - unit)
    (woods ?h - hex)
  )

;; 【规则】13-artillery 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:functions
    (av ?u - unit)
    (distance ?h1 ?h2)
  )

;; 【规则】13-artillery action — 问题文件；动作只负责“查表 + 落结果”。 / 13.1：炮击阶段开始时清除本阶段的逐单位炮击/逐格炮击标记
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
(:action begin-bombard-phase
    :parameters ()
    :precondition (phase-bombard-start)
    :effect (and
      (not (phase-bombard-start))
      (forall (?u - unit) (not (bombarded-unit ?u)))
      (forall (?h - hex) (not (bombarded ?h)))
    )
  )

;; 【规则】13-artillery action — 规则 r13.3.1.1
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
(:action bombard
    :parameters (?u - unit ?h ?ht - hex ?c - column ?d - roll ?res - result)
    :precondition (and
      (phase-bombard)
      (not (bombard-forbidden))
      (not (fire-bombard-forbidden ?h))
      (not (fire-bombard-forbidden ?ht))
      (artillery ?u)
      (at ?u ?h)
      (enemy-occupied ?ht)
      ; 13.2：距离 2 或 3 格（跨无桥未冻结河流的炮击例外，未展开）
      (or (= (distance ?h ?ht) 2) (= (distance ?h ?ht) 3)
          (and (river-edge ?h ?ht) (not (frozen-edge ?h ?ht)) (not (bridge-edge ?h ?ht))))
      ; 13.34：视线
      (los ?h ?ht)
      ; 13.32：炮兵在果园/树林中不能炮击
      (not (woods ?h)) (not (orchard ?h))
      ; 13.32/13.33：果园、树林、城堡不能炮击；相邻不能炮击；3 格目标不能在城镇
      (not (woods ?ht))
      (not (orchard ?ht))
      (not (castle ?ht))
      (not (and (= (distance ?h ?ht) 3) (town ?ht)))
      (not (adjacent ?h ?ht))
      ; 13.32：道路行军不能炮击
      (not (road-march ?u))
      (not (bombarded-unit ?u))
      ; 13.32：孤立于敌方控制区不能炮击
      (or (not (ezoc__artillery ?h))
          (exists (?v - unit) (stacked-with ?u ?v)))
      ; 13.33：同格一阶段只炮击一次
      (not (bombarded ?ht))
      ; 13.37：查炮击表
      (bomb-table ?c ?d ?res)
    )
    :effect (and
      (bombarded ?ht)
      (bombarded-unit ?u)
      (bomb-result ?ht ?res)
    )
  )

;; 【规则】13-artillery action — 若目标无视线或孤立于 EZOC，则不减。此处的战斗力修正折进 strength。 / 规则 r13.5.1
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
(:action counter-battery
    :parameters (?u - unit ?h ?ht - hex ?c - column ?d - roll ?res - result)
    :precondition (and
      (phase-reaction)
      (not (bombard-forbidden))
      (not (fire-bombard-forbidden ?h))
      (not (fire-bombard-forbidden ?ht))
      (artillery ?u)
      (at ?u ?h)
      (enemy-occupied ?ht)
      (or (= (distance ?h ?ht) 2) (= (distance ?h ?ht) 3))
      (los ?h ?ht)
      (not (bombarded ?ht))
      (not (bombarded-unit ?u))
      (bomb-table ?c ?d ?res)
    )
    :effect (and
      (bombarded ?ht)
      (bombarded-unit ?u)
      (bomb-result ?ht ?res)
    )
  )

;; 【规则】13-artillery action — Dr 结果可改为 1R：领军单位做主动性检定，通过则减 1 级、不撤退。 / 规则 r13.3.9.1
;; 【方言】[随机] PPDDL；[数值] PDDL2.1
;; 【代码】
(:action hold-ground
    :parameters (?u - unit ?ht - hex)
    :precondition (and
      (bomb-result ?ht Dr)
      (at ?u ?ht)
      (leader ?u)
      (not (low-morale-unit ?u))
    )
    :effect (probabilistic
      (/ (av ?u) 6)
      (and (not (bomb-result ?ht Dr)) (bomb-result ?ht R1))
      (- 1 (/ (av ?u) 6))
      (bomb-result ?ht Dr)
    )
  )

;; 【规则】13-artillery action — 21.2：低士气领军单位的坚守阵地检定 AV -1
;; 【方言】[随机] PPDDL；[数值] PDDL2.1
;; 【代码】
(:action hold-ground-low-morale
    :parameters (?u - unit ?ht - hex)
    :precondition (and
      (bomb-result ?ht Dr)
      (at ?u ?ht)
      (leader ?u)
      (low-morale-unit ?u)
    )
    :effect (probabilistic
      (/ (- (av ?u) 1) 6)
      (and (not (bomb-result ?ht Dr)) (bomb-result ?ht R1))
      (- 1 (/ (- (av ?u) 1) 6))
      (bomb-result ?ht Dr)
    )
  )
