(define (domain napoleon-22-recovery-classical)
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
    (adjacent ?h1 ?h2 - hex)
    (at ?u - unit ?h - hex)
    (casualty-recorded ?u - unit)
    (can-reorganize ?l - leader ?u - combat-unit)
    (can-reorganize-vedette ?l - leader ?v - vedette)
    (eliminated ?u - unit)
    (empty ?h - hex)
    (ezoc__recovery ?h - hex)
    (formation-of ?u - unit ?f - formation)
    (general-retreat-bonus ?u - unit)
    (in-range4 ?l - leader ?x - object)
    (is-commander ?l - leader)
    (low-morale-unit ?u - unit)
    (night)
    (ooc ?l - leader)
    (phase-command-start)
    (phase-recovery)
    (phase-recovery-start)
    (phase-reorg)
    (phase-reorg-start)
    (recon-eliminated ?v - vedette)
    (recovered ?u - unit)
    (recovery-tested ?u - unit)
    (reduced ?u - unit)
    (reorg-checked ?u - unit)
    (reorg-ooc ?o - unit)
    (same-org ?u - combat-unit ?o - officer)
    (same-org-vedette ?v - vedette ?o - officer)
    (side-of ?u - unit ?s - side)
    (vedette ?u - unit)
    (waiting ?u - unit)
  )
  ;; 规则：22-recovery action — ---------- 22.12 的辅助：控制层在回复环节开始时置 phase-recovery-start ----------
  (:action begin-recovery-phase
      :parameters ()
      :precondition (and (phase-recovery) (phase-recovery-start))
      :effect (and
        (not (phase-recovery-start))
        (forall (?u - combat-unit) (not (recovery-tested ?u)))
      )
    )
  ;; 规则：22-recovery action
  (:action begin-reorg-phase
      :parameters ()
      :precondition (and (phase-reorg) (phase-reorg-start))
      :effect (and (not (phase-reorg-start))
        (forall (?u - combat-unit) (not (reorg-checked ?u))))
    )
  ;; 规则：22-recovery action — ---------- r22.1.3.1：22.13 夜晚自动回复（环节开始一次性） ----------
  (:action night-auto-recovery
      :parameters (?s - side)
      :precondition (and (phase-recovery) (night) (phase-recovery-start) (active ?s))
      :effect (and
        (not (phase-recovery-start))
        (forall (?u - combat-unit)
          (when (and (waiting ?u) (side-of ?u ?s))
            (and (not (waiting ?u)) (recovered ?u) (reduced ?u) (recovery-tested ?u))))
      )
    )
  ;; 规则：22-recovery action — ---------- 22.22 堆叠超限时可移开原格单位（非规则动作） ----------
  (:action displace-unit
      :parameters (?u - unit ?h ?to - hex)
      :precondition (and (phase-reorg) (at ?u ?h) (adjacent ?h ?to) (empty ?to))
      :effect (and (not (at ?u ?h)) (at ?u ?to))
    )
  ;; 规则：22-recovery action — ---------- 22.24：下一己方指挥环节开始清除脱离指挥标记 ----------
  (:action clear-reorg-ooc
      :parameters ()
      :precondition (phase-command-start)
      :effect (and
        (forall (?o - unit) (not (reorg-ooc ?o)))
        (forall (?l - leader) (not (ooc ?l)))
      )
    )
  ;; 规则：22-recovery action — ---------- 22.25：侦骑进入等待回复栏（战斗/侦察两种来源） ----------
  (:action vedette-to-waiting
      :parameters (?v - vedette)
      :precondition (and (eliminated ?v) (not (waiting ?v)) (not (recovered ?v)))
      :effect (and (waiting ?v) (not (eliminated ?v)))
    )
  ;; 规则：22-recovery action
  (:action recon-vedette-to-waiting
      :parameters (?v - vedette)
      :precondition (recon-eliminated ?v)
      :effect (and (waiting ?v) (not (recon-eliminated ?v)))
    )
)
