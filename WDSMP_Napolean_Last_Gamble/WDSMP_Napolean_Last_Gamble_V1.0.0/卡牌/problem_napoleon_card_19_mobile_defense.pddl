; ============================================================
; 卡牌 19「机动防御」最小算例
; f1 由骑兵 c1 + 步兵 u1 组成，f2 只有步兵 u2；三个单位都在敌方
; 控制区。打出卡 19（-1 分，4/6）后，f1 因含骑兵可自动脱离，f2
; 纯步兵不能脱离。
; 预期解：play-march-card-19(c19,s1) → mobile-defense-disengage(f1,s1)
; ============================================================
(define (problem napoleon-card-19-mobile-defense-p1)
  (:domain napoleon-card-19-mobile-defense)
  (:objects
    s1 - side
    c19 - card
    f1 f2 - formation
    c1 u1 u2 - unit
  )
  (:init
    (phase-command s1)
    (phase-move-start s1)
    (in-hand c19 s1)
    (card-type c19 march)
    (= (inf-mp c19) 4)
    (= (cav-mp c19) 6)
    (= (vp c19) -1)
    (= (deck-count c19) 2)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)

    (formation-side f1 s1)
    (formation-side f2 s1)

    (formation-of c1 f1)
    (formation-of u1 f1)
    (formation-of u2 f2)

    (cavalry c1)
    (unit-side c1 s1)
    (unit-side u1 s1)
    (unit-side u2 s1)

    (in-ezoc c1)
    (in-ezoc u1)
    (in-ezoc u2)
  )
  (:goal (and
    (played c19)
    (mobile-defense-turn s1)
    (not (in-ezoc c1))
    (not (in-ezoc u1))
    (zoc-ignored c1)
    (zoc-ignored u1)
    (in-ezoc u2)
    (not (zoc-ignored u2))
    (= (score s1) -1)
    (= (side-inf-mp s1) 4)
    (= (side-cav-mp s1) 6)
  ))
)
