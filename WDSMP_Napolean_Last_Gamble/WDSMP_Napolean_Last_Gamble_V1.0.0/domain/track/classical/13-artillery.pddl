(define (domain napoleon-13-artillery-classical)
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
    (can-bombard ?u - unit ?ht - hex)
  )
  ;; 规则：13-artillery action — 问题文件；动作只负责“查表 + 落结果”。 / 13.1：炮击阶段开始时清除本阶段的逐单位炮击/逐格炮击标记
  (:action begin-bombard-phase
      :parameters ()
      :precondition (phase-bombard-start)
      :effect (and
        (not (phase-bombard-start))
        (forall (?u - unit) (not (bombarded-unit ?u)))
        (forall (?h - hex) (not (bombarded ?h)))
      )
    )
)
