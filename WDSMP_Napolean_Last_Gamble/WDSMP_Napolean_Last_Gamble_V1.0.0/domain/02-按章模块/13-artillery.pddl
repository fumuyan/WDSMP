; ============================================================
; 《拿破仑的孤注一掷》按章模块：artillery（从基准 domain.pddl 重新输出）
; ============================================================
(define (domain napoleon-artillery)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :disjunctive-preconditions :existential-preconditions
    :universal-preconditions :conditional-effects :equality
    :derived-predicates :probabilistic-effects :constraints
  )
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
    (adjacent ?h1 ?h2 - hex)
    (artillery ?u - unit)
    (at ?u - unit ?h - hex)
    (bomb-result ?h - hex ?r - result)
    (bomb-table ?c - column ?d - roll ?r - result)
    (bombarded ?h - hex)
    (castle ?h - hex)
    (enemy-occupied ?h - hex)
    (ezoc__artillery ?h - hex)
    (los ?h1 ?h2 - hex)
    (phase-bombard)
    (phase-reaction)
    (road-march ?u - unit)
    (stacked-with ?u - unit ?v - unit)
    (woods ?h - hex)
  )
  (:functions
    (av ?u - unit)
    (distance ?h1 ?h2)
  )
; ============================================================
; 《拿破仑的孤注一掷》13 炮击 —— PDDL 2.1 + PPDDL
;
; 13 的规则：
;   r13.3 炮击（13.31–13.38，a = <bombard>，查炮击表 + 掷骰）
;   r13.5 反炮兵射击（a = <counter-battery>，反应射击，战斗力先减目标炮兵的一半）
;   13.39 坚守阵地（a = <hold-ground>，Dr 可改为 1R，做主动性检定）
;
; 13.32 的“何时不能炮击”、13.33 的目标条件、13.35 的战斗力相加/3 格减半、
; 13.36 的地形修正、13.37 的炮击表、13.38 的结果执行都在前置/效果/表里；
; 13.4 与 13.6 是约束（EZOC 中的炮兵、饱和），不另立动作。
;
; 炮击表是数据：静态谓词 (bomb-table ?column ?roll ?result)，表的内容放
; 问题文件；动作只负责“查表 + 落结果”。
; ============================================================
  ; 规则 r13.3.1.1
  (:action bombard
    :parameters (?u - unit ?h ?ht - hex ?c - column ?d - roll ?res - result)
    :precondition (and
      (phase-bombard)
      (artillery ?u)
      (at ?u ?h)
      (enemy-occupied ?ht)
      ; 13.2：距离 2 或 3 格（跨无桥未冻结河流的炮击例外，未展开）
      (or (= (distance ?h ?ht) 2) (= (distance ?h ?ht) 3))
      ; 13.34：视线
      (los ?h ?ht)
      ; 13.32/13.33：果园、树林、城堡不能炮击；相邻不能炮击
      (not (woods ?ht))
      (not (castle ?ht))
      (not (adjacent ?h ?ht))
      ; 13.32：道路行军不能炮击
      (not (road-march ?u))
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
      (bomb-result ?ht ?res)
    )
  )

  ; ---------- r13.5：反炮兵射击 ----------
  ; 有效战斗力先减去目标格炮兵战斗力的一半（向下取整），再按天气/距离/地形修正；
  ; 若目标无视线或孤立于 EZOC，则不减。此处的战斗力修正折进 strength。
  ; 规则 r13.5.1
  (:action counter-battery
    :parameters (?u - unit ?h ?ht - hex ?c - column ?d - roll ?res - result)
    :precondition (and
      (phase-reaction)
      (artillery ?u)
      (at ?u ?h)
      (enemy-occupied ?ht)
      (or (= (distance ?h ?ht) 2) (= (distance ?h ?ht) 3))
      (los ?h ?ht)
      (not (bombarded ?ht))
      (bomb-table ?c ?d ?res)
    )
    :effect (and
      (bombarded ?ht)
      (bomb-result ?ht ?res)
    )
  )

  ; ---------- 13.39：坚守阵地 ----------
  ; Dr 结果可改为 1R：领军单位做主动性检定，通过则减 1 级、不撤退。
  ; 规则 r13.3.9.1
  (:action hold-ground
    :parameters (?u - unit ?ht - hex)
    :precondition (and
      (bomb-result ?ht Dr)
      (at ?u ?ht)
    )
    :effect (probabilistic
      (/ (av ?u) 6)
      (and (not (bomb-result ?ht Dr)) (bomb-result ?ht R1))
      (- 1 (/ (av ?u) 6))
      (bomb-result ?ht Dr)
    )
  )

; ============================================================
; 表与接口：
;   炮击表每格写成 (bomb-table 列 骰点 结果)，结果取 Dr/1R/S/2R；
;   13.37 的泥泞回合 -2 骰点修正，在问题文件或查表前的修正里处理。
;   13.35：同一目标的所有炮兵战斗力相加；距离 3 格减半（向下取整）——折进
;     strength 的赋值。
;   13.36：城镇 -1/3、沼泽 -1/2、树林/城堡不能炮击/被炮击——折进 strength
;     与 bombard 的前置。
;   13.38：结果作用于目标格所有单位；Dr 为撤退 1 格、1R 为减损 1 个单位、
;     S 为压制、2R 为减损 2 个单位；由 12.1/21.1 执行，本域只落 bomb-result。
;   13.42：炮兵孤立于 EZOC 时必须常规进攻，不能炮击；常规进攻中炮兵承受
;     战斗结果的方式同其他单位——17.x/10.x 的接口。
;   13.6：同一回合被炮击过的单位视为已被进攻（饱和），在 10.31 的强制进攻
;     判定里用 bombarded 消费。
; ============================================================
)
