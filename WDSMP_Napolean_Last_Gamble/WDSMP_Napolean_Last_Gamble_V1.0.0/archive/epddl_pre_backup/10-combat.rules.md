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
# 10-combat 多方言规则源

;; 【规则】10-combat 领域声明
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
    (charged-unit ?a - unit)
    (bridge-edge ?h1 ?h2 - hex)
    (engaged ?a - unit ?d - unit)
    (frozen-edge ?h1 ?h2 - hex)
    (no-pursuit ?a - unit)
    (river-edge ?h1 ?h2 - hex)
    (road-march ?u - unit)
    (adjacent ?h1 ?h2 - hex)
    (artillery ?u - unit)
    (at ?u - unit ?h - hex)
    (cavalry ?u - unit)
    (declared ?a - unit ?d - unit)
    (die ?d - die-face)
    (eliminated ?u - unit)
    (ezoc ?s - side ?h - hex)
    (ezoc-nonvedette ?s - side ?h - hex)
    (in-contact ?a - unit ?d - unit)
    (must-pre-retreat ?u - unit)
    (phase-combat)
    (phase-combat-start)
    (phase-pre-retreat-end)
    (pre-retreat-done ?u - unit)
    (resolved ?a - unit ?d - unit)
    (side-of ?u - unit ?s - side)
    (vehicle ?u - unit)
    (vedette ?u - unit)
  )

;; 【规则】10-combat 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:functions
  )

;; 【规则】10-combat derived — 16.26：与敌相邻且未与己方战斗单位同格的侦骑必须战前撤退
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (must-pre-retreat ?u - unit)
    (exists (?h - hex ?s - side)
      (and
        (at ?u ?h)
        (vedette ?u)
        (side-of ?u ?s)
        (exists (?e - unit ?he - hex)
          (and (at ?e ?he) (not (side-of ?e ?s)) (adjacent ?h ?he)))
        (not (exists (?c - combat-unit)
               (and (at ?c ?h) (side-of ?c ?s) (not (= ?c ?u))))))))

;; 【规则】10-combat action — apply-crt 动作消费，避免把 12 的表抄进 10。 / 规则 r10.2.1.1
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
(:action pre-battle-retreat
    :parameters (?u - unit ?h ?to - hex ?s - side)
    :precondition (and
      (phase-combat-start)
      (at ?u ?h)
      (adjacent ?h ?to)
      (side-of ?u ?s)
      ; 16.26：敌方侦骑不能阻止敌方部队使用战前撤退，故用非侦骑控制区
      (ezoc-nonvedette ?s ?h)
      ; 10.21：骑兵、炮兵；16.26：与敌接触且未与己方战斗单位堆叠的侦骑
      (or (cavalry ?u) (artillery ?u) (vedette ?u))
      (not (pre-retreat-done ?u))  ; 同一回合只能一次
      (not (ezoc-nonvedette ?s ?to)) ; 撤退必须离开敌方控制区（10.21）
    )
    :effect (and
      (not (at ?u ?h))
      (at ?u ?to)
      (pre-retreat-done ?u)
    )
  )

;; 【规则】10-combat action — 10.21/16.26：骑兵或侦骑可一次退 1 或 2 格；这里给两格版本。 / 只能进入不在敌方（非侦骑）控制区中的格；中间格也不能在敌方控制区。
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
(:action pre-battle-retreat-2
    :parameters (?u - unit ?h ?mid ?to - hex ?s - side)
    :precondition (and
      (phase-combat-start)
      (at ?u ?h)
      (adjacent ?h ?mid)
      (adjacent ?mid ?to)
      (side-of ?u ?s)
      (ezoc-nonvedette ?s ?h)
      (or (cavalry ?u) (vedette ?u))
      (not (pre-retreat-done ?u))
      (not (ezoc-nonvedette ?s ?mid))
      (not (ezoc-nonvedette ?s ?to))
    )
    :effect (and
      (not (at ?u ?h))
      (at ?u ?to)
      (pre-retreat-done ?u)
    )
  )

;; 【规则】10-combat action — 16.26 / 12.34：必须战前撤退的侦骑若没有可退入的非敌方控制区格， / 立即被消灭（由 22.25 转入等待回复栏）。
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
(:action pre-retreat-eliminate
    :parameters (?u - unit ?h - hex ?s - side)
    :precondition (and
      (must-pre-retreat ?u)
      (at ?u ?h)
      (side-of ?u ?s)
      (not (exists (?to - hex)
             (and (adjacent ?h ?to) (not (ezoc-nonvedette ?s ?to)))))
    )
    :effect (and
      (not (at ?u ?h))
      (eliminated ?u)
      (pre-retreat-done ?u)
    )
  )

;; 【规则】10-combat action — 单位对单位的 declared，堆叠合并由 12 的战斗力聚合处理。 / 规则 r10.3.1.1
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
(:action declare-attack
    :parameters (?a - unit ?d - unit ?ha ?hd - hex)
    :precondition (and
      (phase-combat)
      (at ?a ?ha)
      (at ?d ?hd)
      (in-contact ?a ?d)
      (not (road-march ?a))
      (not (charged-unit ?a))
      ; 16.24：侦骑是非战斗单位，不能进攻或防御
      (not (vedette ?a))
      (not (vedette ?d))
      ; 18.13：车辆无战斗力，不能进攻或防御
      (not (vehicle ?a))
      (not (vehicle ?d))
      ; 10.32：无桥不能进攻未冻结河流对岸（冻结或有桥可进攻）
      (or (not (river-edge ?ha ?hd))
          (frozen-edge ?ha ?hd)
          (bridge-edge ?ha ?hd))
      (not (declared ?a ?d))
    )
    :effect (and
      (declared ?a ?d)
      (engaged ?a ?d)
      ; 10.32：有桥可进攻但不能追击
      (when (bridge-edge ?ha ?hd) (no-pursuit ?a))
    )
  )

;; 【规则】10-combat action — 本动作只掷骰，结果由 12 的 apply-crt 消费 (die ?d)。 / 规则 r10.4.1
;; 【方言】[随机] PPDDL
;; 【代码】
(:action resolve-combat
    :parameters (?a - unit ?d - unit)
    :precondition (and
      (declared ?a ?d)
      (engaged ?a ?d)
      (not (resolved ?a ?d))
    )
    :effect (probabilistic
      (/ 1 6) (and (resolved ?a ?d) (die d1))
      (/ 1 6) (and (resolved ?a ?d) (die d2))
      (/ 1 6) (and (resolved ?a ?d) (die d3))
      (/ 1 6) (and (resolved ?a ?d) (die d4))
      (/ 1 6) (and (resolved ?a ?d) (die d5))
      (/ 1 6) (and (resolved ?a ?d) (die d6))
    )
  )

;; 【规则】10-combat constraints — 12 战斗结果表：本域只掷 D6；列×骰点的查表与结果执行在 12。 / 16.26：战前撤退步骤结束时，必须撤退的侦骑只能处于已退妥或已消灭
;; 【方言】[约束] PDDL3
;; 【代码】
(:constraints
    (and
      (always
        (imply (phase-pre-retreat-end)
          (forall (?u - unit)
            (imply (must-pre-retreat ?u)
                   (or (pre-retreat-done ?u) (eliminated ?u))))))))
