(define (domain napoleon-12-combat-result-classical)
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
    (artillery ?u - unit)
    (formation-of ?u - unit ?f - formation)
    (guard-infantry ?u - unit)
    (guard-morale-exempt ?f - formation)
    (guard-morale-pending ?f - formation)
    (low-morale-unit ?u - unit)
    (can-advance ?u - unit)
    (adjacent ?h1 ?h2 - hex)
    (advance-pending ?a - unit)
    (at ?u - unit ?h - hex)
    (blocked-by-units ?u - unit)
    (blocked-edge ?h1 ?h2 - hex)
    (castle ?h - hex)
    (crt ?c - column ?r - roll ?res - result)
    (eliminated ?u - unit)
    (empty ?h - hex)
    (enemy ?s1 ?s2 - side)
    (enemy-occupied ?h - hex)
    (engaged ?a - unit ?d - unit)
    (ezoc-nonvedette ?s - side ?h - hex)
    (fortified ?h - hex)
    (frozen-edge ?h1 ?h2 - hex)
    (melee ?ra - roll ?rd - roll ?res - result)
    (melee-done ?a - unit ?d - unit)
    (melee-pending ?a - unit ?d - unit)
    (reduced ?u - unit)
    (resolved ?a - unit ?d - unit)
    (retreat-blocked ?u - unit ?to - hex)
    (retreat-pending ?d - unit)
    (river-edge ?h1 ?h2 - hex)
    (side-of ?u - unit ?s - side)
    (surrounded ?u - unit)
    (vedette ?u - unit)
    (waiting ?u - unit)
  )
  ;; 规则：12-combat-result action — 再查近战表。这里用 melee 表 + 概率效果；36 支由表生成。 / 规则 r12.2.1
  (:action resolve-melee
      :parameters (?a - unit ?d - unit ?ra ?rd - roll ?res - result)
      :precondition (and
        (melee-pending ?a ?d)
        (not (melee-done ?a ?d))
        (melee ?ra ?rd ?res)
      )
      :effect (and
        (not (melee-pending ?a ?d))
        
        
        (melee-done ?a ?d)
      )
    )
  ;; 规则：12-combat-result action — 士气低落、脱离指挥不能推进；不能超过堆叠；骑兵突破后推进等。 / 规则 r12.4.1
  (:action advance
      :parameters (?a - unit ?h ?to - hex)
      :precondition (and
        (advance-pending ?a)
        (can-advance ?a)
        (not (low-morale-unit ?a))
        (not (artillery ?a))
        (at ?a ?h)
        (adjacent ?h ?to)
        (empty ?to)
      )
      :effect (and
        (not (at ?a ?h))
        (at ?a ?to)
        (not (advance-pending ?a))
      )
    )
)
