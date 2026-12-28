(define (domain napoleon-15-fortifications-classical)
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
    (fortification-building ?h - hex)
  )
  ;; 规则：15-fortifications action — 构筑格中至少有 2 个在本移动阶段未移动的步兵；城镇中只需 2 点兵力的步兵。 / 规则 r15.3.2.1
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
        
        (not (fortification-forbidden))
        (not (fire-fortification-forbidden ?h))
      )
      :effect (and (fortification ?h))
    )
)
