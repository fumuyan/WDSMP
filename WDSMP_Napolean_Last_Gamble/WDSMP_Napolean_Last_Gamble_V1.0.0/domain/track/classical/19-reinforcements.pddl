(define (domain napoleon-19-reinforcements-classical)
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
    (accepted ?u - unit)
    (at ?u - unit ?h - hex)
    (auto-supply ?u - unit)
    (blocked-entry ?h - hex)
    (delayed ?u - unit)
    (enemy-occupied ?h - hex)
    (entry-open ?u - unit ?h - hex)
    (entry-available ?h - hex)
    (entry-unblocked ?u - unit ?h - hex)
    (entry-hex ?u - unit ?h - hex)
    (ezoc ?s - side ?h - hex)
    (formation-of ?u - unit ?f - formation)
    (hidden ?u - unit)
    (in-pool ?v - unit)
    (light-cavalry ?c - unit)
    (nearest-open-entry ?h0 - hex ?h - hex)
    (off-map ?u - unit)
    (parent ?v - unit ?c - unit)
    (phase-command-move)
    (phase-command-move-start)
    (reinforcement ?u - unit)
    (same-reinforcement-group ?u1 - unit ?u2 - unit)
    (side-of ?u - unit ?s - side)
    (vedette ?v - unit)
  )
  ;; 规则：19-reinforcements action — 19.32：主动推迟一支增援部队；同一增援部队必须全部推迟或全部不推迟
  (:action delay-reinforcement-group
      :parameters (?g - formation)
      :precondition (and
        (phase-command-move)
        (exists (?u - unit)
          (and (formation-of ?u ?g) (reinforcement ?u) (off-map ?u)))
        (forall (?u - unit)
          (imply (and (formation-of ?u ?g) (reinforcement ?u))
                 (off-map ?u)))
      )
      :effect (forall (?u - unit)
        (when (and (formation-of ?u ?g) (reinforcement ?u) (off-map ?u))
          (delayed ?u)))
    )
  ;; 规则：19-reinforcements action — 19.31：进场格被堵时，改到问题数据给出的最近可用格
  (:action reroute-reinforcement
      :parameters (?u - unit ?h0 ?h - hex ?s - side)
      :precondition (and
        (phase-command-move)
        (reinforcement ?u)
        (off-map ?u)
        (entry-hex ?u ?h0)
        (blocked-entry ?h0)
        (nearest-open-entry ?h0 ?h)
        (not (exists (?c - combat-unit) (at ?c ?h)))
        (side-of ?u ?s)
        (not (ezoc ?s ?h))
      )
      :effect (and
        (not (entry-hex ?u ?h0))
        (entry-hex ?u ?h)
      )
    )
)
