(define (domain napoleon-8-hidden-classical)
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
    (adjacent ?h1 ?h2 - hex)
    (at ?u - unit ?h - hex)
    (between ?h1 ?hm ?h2 - hex)
    (blocked-edge ?h1 ?h2 - hex)
    (enemy ?s1 ?s2 - side)
    (hidden ?u - unit)
    (fire-los-blocked ?h1 - hex ?h2 - hex)
    (light-cavalry ?u - unit)
    (ezoc ?s - side ?h - hex)
    (advance-pending ?u - unit)
    (retreat-pending ?u - unit)
    (expelled ?u - unit)
    (phase-move)
    (vedette ?u - unit)
    (line ?h1 ?h2 - hex)
    (los ?h1 ?h2 - hex)
    (los-adjacent)
    (obstacle-hex ?h - hex)
    (occupied ?h - hex)
    (phase-combat-end)
    (phase-combat-start)
    (revealed ?u - unit)
    (side-of ?u - unit ?s - side)
    (visible ?u - unit)
  )
)
