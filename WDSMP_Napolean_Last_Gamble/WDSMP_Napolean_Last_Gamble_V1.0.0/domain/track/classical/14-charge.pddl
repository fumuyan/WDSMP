(define (domain napoleon-14-charge-classical)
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
    (fortified ?h - hex)
    (fortification ?h - hex)
    (fire-charge-forbidden ?h - hex)
    (charged-unit ?u - unit)
    (adjacent ?h1 ?h2 - hex)
    (also-attacked ?h - hex)
    (at ?u - unit ?h - hex)
    (bridge-edge ?h1 ?h2 - hex)
    (castle ?h - hex)
    (cavalry ?u - unit)
    (charge-table ?c - column ?d - roll ?r - result)
    (charged ?h - hex)
    (eliminated ?u - unit)
    (enemy-occupied ?h - hex)
    (light-cavalry ?u - unit)
    (low-morale-unit ?u - unit)
    (moved ?u - unit)
    (mud)
    (night)
    (orchard ?h - hex)
    (phase-charge)
    (reduced ?u - unit)
    (road-cost-doubled ?h - hex)
    (road-march ?u - unit)
    (slope-up ?h1 ?h2 - hex)
    (square-hex ?h - hex)
    (stream-edge ?h1 ?h2 - hex)
    (town ?h - hex)
    (woods ?h - hex)
    (charge-roll ?u - unit ?d - roll)
    (can-charge ?u - unit ?h1 - hex)
  )
)
