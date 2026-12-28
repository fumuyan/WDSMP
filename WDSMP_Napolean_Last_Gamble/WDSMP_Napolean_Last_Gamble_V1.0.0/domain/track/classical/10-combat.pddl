(define (domain napoleon-10-combat-classical)
  (:requirements :adl)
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
  (:constants
    d1 d2 d3 d4 d5 d6 - die-face
    r1 r2 r3 r4 r5 r6 - roll
    Ae Ar Ar2 Ar3 Dr Dr2 Dr3 Dr4 De Ex Sk R1 S R2 Pr Pr1 Pr2 OR ArStar DrStar - result
    los-adj bombard-forbidden pontoon-forbidden fortification-forbidden charge-plus-1 river-frozen arstar-to-melee move-double infantry-factor-low artillery-factor-low artillery-factor-adjacent-low bombard-mod-2 bombard-mod-1 extinguishes-fire - effect-kind
    mode tactical game arrival march leader-card - card-type
  )
  (:predicates
    (roll-face ?r - roll ?d - die-face)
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
  ;; 规则：10-combat action — apply-crt 动作消费，避免把 12 的表抄进 10。 / 规则 r10.2.1.1
  (:action pre-battle-retreat
      :parameters (?u - unit ?h ?to - hex ?s - side)
      :precondition (and
        (phase-combat-start)
        (at ?u ?h)
        (adjacent ?h ?to)
        (side-of ?u ?s)
        
        (ezoc-nonvedette ?s ?h)
        
        (or (cavalry ?u) (artillery ?u) (vedette ?u))
        (not (pre-retreat-done ?u))  
        (not (ezoc-nonvedette ?s ?to)) 
      )
      :effect (and
        (not (at ?u ?h))
        (at ?u ?to)
        (pre-retreat-done ?u)
      )
    )
  ;; 规则：10-combat action — 10.21/16.26：骑兵或侦骑可一次退 1 或 2 格；这里给两格版本。 / 只能进入不在敌方（非侦骑）控制区中的格；中间格也不能在敌方控制区。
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
  ;; 规则：10-combat action — 16.26 / 12.34：必须战前撤退的侦骑若没有可退入的非敌方控制区格， / 立即被消灭（由 22.25 转入等待回复栏）。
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
  ;; 规则：10-combat action — 单位对单位的 declared，堆叠合并由 12 的战斗力聚合处理。 / 规则 r10.3.1.1
  (:action declare-attack
      :parameters (?a - unit ?d - unit ?ha ?hd - hex)
      :precondition (and
        (phase-combat)
        (at ?a ?ha)
        (at ?d ?hd)
        (in-contact ?a ?d)
        (not (road-march ?a))
        (not (charged-unit ?a))
        
        (not (vedette ?a))
        (not (vedette ?d))
        
        (not (vehicle ?a))
        (not (vehicle ?d))
        
        (or (not (river-edge ?ha ?hd))
            (frozen-edge ?ha ?hd)
            (bridge-edge ?ha ?hd))
        (not (declared ?a ?d))
      )
      :effect (and
        (declared ?a ?d)
        (engaged ?a ?d)
        
        (when (bridge-edge ?ha ?hd) (no-pursuit ?a))
      )
    )
)
