(define (domain napoleon-23-weather-classical)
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
    (arstar-to-melee)
    (artillery-factor-adjacent-low)
    (artillery-factor-low)
    (bombard-forbidden)
    (bombard-mod-1)
    (bombard-mod-2)
    (between ?h1 ?hm ?h2 - hex)
    (charge-plus-1)
    (fire ?h - hex)
    (fire-arstar-to-melee ?h - hex)
    (fire-bombard-forbidden ?h - hex)
    (fire-charge-forbidden ?h - hex)
    (fire-fortification-forbidden ?h - hex)
    (fire-los-blocked ?h1 - hex ?h2 - hex)
    (fire-move-plus-1 ?h - hex)
    (fire-pontoon-forbidden ?h - hex)
    (fortification-forbidden)
    (infantry-factor-low)
    (los-adjacent)
    (move-double)
    (pontoon-forbidden)
    (river-frozen)
    (weather-extinguishes-fire)
    (weather ?w - weather-kind)
    (weather-effect ?w - weather-kind ?e - effect-kind)
  )
  ;; 规则：23-weather action — 23.15：下雨/雷暴立刻熄灭火；是否熄灭由天气表的 extinguishes-fire 给出
  (:action extinguish-fire
      :parameters (?h - hex)
      :precondition (and (fire ?h) (weather-extinguishes-fire))
      :effect (not (fire ?h))
    )
)
