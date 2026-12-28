(define (domain napoleon-11-combat-mods-classical)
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
)
