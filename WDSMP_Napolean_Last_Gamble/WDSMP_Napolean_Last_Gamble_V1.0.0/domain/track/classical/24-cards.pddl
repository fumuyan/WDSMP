(define (domain napoleon-24-cards-classical)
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
    (card-played ?s - side)
    (card-type ?c - card ?t - card-type)
    (combat-card-played ?s - side)
    (discarded ?c - card)
    (first-round ?s - side)
    (in-hand ?c - card ?s - side)
    (in-deck ?c - card)
    (long-term ?c - card)
    (night)
    (phase-card)
    (phase-card-end)
    (phase-card-start)
    (phase-combat)
    (phase-combat-start)
    (played ?c - card)
    (reward-card ?c - card)
    (normal-card-playable ?c - card ?s - side)
  )
  ;; 规则：24-cards action — ---------- 24.3：从牌堆顶抓牌（自动流程的非规则动作） ---------- / 牌堆顶由问题文件给出 in-deck；一次只把一张牌移入手牌。
  (:action draw-card
      :parameters (?c - card ?s - side)
      :precondition (and
        (phase-card)
        (in-deck ?c)
        (not (in-hand ?c ?s))
        (not (played ?c))
      )
      :effect (and
        (not (in-deck ?c))
        (in-hand ?c ?s)
      )
    )
  ;; 规则：24-cards action — 24.8：每个战斗阶段清空战术卡已打出标记（由控制层在阶段开始调用）
  (:action begin-combat-card-phase
      :parameters ()
      :precondition (phase-combat-start)
      :effect (forall (?s - side) (not (combat-card-played ?s)))
    )
)
