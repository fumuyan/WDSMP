(define (domain napoleon-17-supply-classical)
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
    (at ?u - unit ?h - hex)
    (auto-supply ?u - unit)
    (enemy-blocked ?s - side ?h - hex)
    (formation-of ?u - unit ?f - formation)
    (in-supply ?u - unit ?s - side)
    (in-supply-normal ?u - unit ?s - side)
    (on-path ?p - path ?h - hex)
    (out-of-supply ?u - unit)
    (path-clear ?s - side ?p - path)
    (path-from ?p - path ?h - hex)
    (path-terrain-ok ?p - path)
    (path-to-source ?p - path ?s - source)
    (path-to-train ?p - path ?t - train)
    (side-of ?u - unit ?s - side)
    (source-of ?s - source ?side - side)
    (phase-supply-check)
    (supply-resolved ?s - side)
    (train-formation ?t - train ?f - formation)
    (train-of ?t - train ?side - side)
    (train-serves ?t - train ?u - unit)
    (train-supplies ?t - train ?u - unit)
  )
  ;; 规则：17-supply action — 当前玩家在补给环节逐单位判定；断补标记一直保持到下一个天气/回复回合。 / phase-supply-check 由控制层在天气/回复回合的补给环节置真。
  (:action resolve-supply
      :parameters (?s - side)
      :precondition (and
        (phase-supply-check)
        (active ?s)
        (not (supply-resolved ?s))
      )
      :effect (and
        (forall (?u - combat-unit)
          (when (and (side-of ?u ?s) (in-supply-normal ?u ?s))
            (not (out-of-supply ?u))))
        (forall (?u - combat-unit)
          (when (and (side-of ?u ?s) (not (in-supply-normal ?u ?s)))
            (out-of-supply ?u)))
        (supply-resolved ?s)
      )
    )
  ;; 规则：17-supply action — 本回合先按 in-supply-normal 结算 out-of-supply，再清除 auto-supply： / 自动补给的单位到下一个天气/回复回合按正常补给线判定（17.3）。
  (:action expire-auto-supply
      :parameters (?s - side)
      :precondition (supply-resolved ?s)
      :effect (and
        (forall (?u - unit)
          (when (and (auto-supply ?u) (side-of ?u ?s))
            (not (auto-supply ?u))))
        (not (supply-resolved ?s))
      )
    )
)
