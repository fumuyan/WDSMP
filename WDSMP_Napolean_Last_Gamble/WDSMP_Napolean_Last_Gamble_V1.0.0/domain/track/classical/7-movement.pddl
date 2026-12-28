(define (domain napoleon-7-movement-classical)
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
    (active ?s - side)
    (card-mp-active ?s - side)
    (cavalry ?u - unit)
    (leader-blocked ?u - unit ?h - hex)
    (must-stop ?u - unit)
    (vehicle-blocked ?u - unit ?h - hex)
    (vehicle-move-blocked ?u - unit ?to - hex)
    (vehicle-terrain-blocked ?u - unit ?from - hex ?to - hex)
    (adjacent ?h1 ?h2 - hex)
    (at ?u - unit ?h - hex)
    (enemy-occupied ?h - hex)
    (leader ?u - unit)
    (light-cavalry ?u - unit)
    (march-order ?u - unit)
    (march-step-allowed ?u - unit ?from - hex ?to - hex)
    (may-move ?u - unit)
    (night)
    (night-move-allowed ?u - unit)
    (moved ?u - unit)
    (phase-move)
    (road-edge ?h1 ?h2 - hex)
    (road-march ?u - unit)
    (side-of ?u - unit ?s - side)
    (stacked__movement ?u - unit)
    (trail-edge ?h1 ?h2 - hex)
    (phase-move-start)
    (vedette ?u - unit)
    (infantry ?u - unit)
    (may-enter ?u - unit ?from - hex ?to - hex)
  )
  ;; 规则：7-movement action — ---------- r7.5.1.1：宣告道路行军（7.5.1） ---------- / 规则 r7.5.1.1
  (:action declare-road-march
      :parameters (?u - unit ?h - hex)
      :precondition (and
        (phase-move)
        (at ?u ?h)
        (may-move ?u)
        (not (road-march ?u))
        (not (leader ?u))                  
        (not (vedette ?u))
        (exists (?h2 - hex) (road-edge ?h ?h2))
      )
      :effect (and (road-march ?u))
    )
)
