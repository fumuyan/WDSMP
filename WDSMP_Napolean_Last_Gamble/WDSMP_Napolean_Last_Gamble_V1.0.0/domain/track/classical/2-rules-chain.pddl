(define (domain napoleon-2-rules-chain-classical)
  (:requirements :adl)
  (:types
      phase - object
    )
  (:constants
    d1 d2 d3 d4 d5 d6 - die-face
    r1 r2 r3 r4 r5 r6 - roll
    Ae Ar Ar2 Ar3 Dr Dr2 Dr3 Dr4 De Ex Sk R1 S R2 Pr Pr1 Pr2 OR ArStar DrStar - result
    los-adj bombard-forbidden pontoon-forbidden fortification-forbidden charge-plus-1 river-frozen arstar-to-melee move-double infantry-factor-low artillery-factor-low artillery-factor-adjacent-low bombard-mod-2 bombard-mod-1 extinguishes-fire - effect-kind
    mode tactical game arrival march leader-card - card-type
    d1-weather d1-cards d1-supply d1-recovery d1-reorg d1-command d1-move-cmd d1-move-active d1-los d1-cav-retreat d1-art-reaction d1-attack-declare d1-bombard d1-charge d1-combat d1-second-los d2-supply d2-recovery d2-reorg d2-command d2-move-cmd d2-move-active d2-los d2-cav-retreat d2-art-reaction d2-attack-declare d2-bombard d2-charge d2-combat d2-second-los n1-disengage n1-recovery n1-cards n1-order n1-move n1-end n2-disengage n2-recovery n2-cards n2-order n2-move n2-end - phase
  )
  (:predicates
    (roll-face ?r - roll ?d - die-face)
    (phase ?p - phase)
    (next ?p ?q - phase)
  )
  ;; 规则：2-rules-chain PDDL action — 规则链的推进（控制词汇，不是规则体系里的原子动作）
  (:action advance-phase
      :parameters (?p ?q - phase)
      :precondition (and
        (phase ?p)
        (next ?p ?q)
      )
      :effect (and
        (not (phase ?p))
        (phase ?q)
      )
    )
)
