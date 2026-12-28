(define (domain napoleon-6-command-classical)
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
    (at ?u - unit ?h - hex)
    (can-advance ?u - unit)
    (can-bridge ?u - unit)
    (checked ?o - unit)
    (effectively-in-command ?u - unit)
    (failed ?u - unit)
    (formation-of ?u - unit ?f - formation)
    (force-anchor ?f - force ?u - unit)
    (force-formation ?f - force ?fm - formation)
    (force-of ?u - unit ?f - force)
    (in-command ?x - object)
    (is-commander ?l - leader)
    (phase-command-start)
    (in-range3 ?o - officer ?u - combat-unit)
    (in-range4 ?l - leader ?x - object)
    (leader ?u - unit)
    (low-morale-unit ?u - unit)
    (march-order ?u - unit)
    (may-move ?u - unit)
    (officer ?u - unit)
    (out-of-command ?x - object)
    (passed ?u - unit)
    (phase-active-move)
    (phase-command)
    (phase-command-end)
    (reorg-ooc ?o - unit)
    (same-org ?u - combat-unit ?o - officer)
    (vehicle ?u - unit)
  )
  ;; 规则：6-command action — 6.2：新的己方指挥环节开始时重置上一回合的“接受指挥/脱离指挥/已检定”
  (:action begin-command-phase
      :parameters ()
      :precondition (phase-command-start)
      :effect (and
        (not (phase-command-start))
        (forall (?x - object) (not (in-command ?x)))
        (forall (?x - object) (not (out-of-command ?x)))
        (forall (?o - unit) (not (checked ?o)))
        (forall (?u - unit) (not (passed ?u)))
        (forall (?u - unit) (not (failed ?u)))
        (forall (?o - unit) (not (reorg-ooc ?o)))
      )
    )
  ;; 规则：6-command action — 或 HTN 方法保证。 / 规则 —（非规则动作）
  (:action settle-command-markers
      :parameters ()
      :precondition (phase-command-end)
      :effect (and
        (forall (?o - officer)
          (when (not (in-command ?o)) (out-of-command ?o)))
        (forall (?u - combat-unit)
          (when (not (in-command ?u)) (out-of-command ?u)))
        (forall (?s - stack)
          (when (not (in-command ?s)) (out-of-command ?s)))
      )
    )
)
