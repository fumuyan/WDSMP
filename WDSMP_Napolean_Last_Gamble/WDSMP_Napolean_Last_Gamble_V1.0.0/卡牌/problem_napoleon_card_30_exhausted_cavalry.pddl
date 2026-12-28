; ============================================================
; 卡牌 30「疲劳的骑兵 ★」最小算例
; 敌方 s2 的战斗步骤；防御格 h1 含己方骑兵 k1，且受到敌方骑兵进攻。
; 打出卡 30（-1 分，4/6）后，k1 的主动性检定失败：疲劳 2 回合、
; 脱离指挥、不能战后推进。
; 预期解：play-tactical-card-30(c30,s1,h1,s2) →
;         fatigue-check-fail(k1,h1,s1)
; ============================================================
(define (problem napoleon-card-30-exhausted-cavalry-p1)
  (:domain napoleon-card-30-exhausted-cavalry)
  (:objects
    s1 s2 - side
    c30 - card
    k1 - unit
    h1 h2 h3 - hex
  )
  (:init
    (phase-combat s2)
    (enemy-side s1 s2)
    (in-hand c30 s1)
    (card-type c30 tactical)
    (= (inf-mp c30) 4)
    (= (cav-mp c30) 6)
    (= (vp c30) -1)
    (= (deck-count c30) 1)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)

    (unit-side k1 s1)
    (cavalry k1)
    (at k1 h1)
    (defended-hex h1)
    (attacked-by-cavalry h1)

    ; 主动性检定结果：失败
    (initiative-result k1 fail)

    (adjacent h1 h2)
    (toward-supply h1 h2)
    (in-ezoc h3)
  )
  (:goal (and
    (played c30)
    (fatigued k1)
    (out-of-command k1)
    (no-post-advance k1)
    (= (fatigue-turns k1) 2)
    (= (score s1) -1)
    (= (side-inf-mp s1) 4)
    (= (side-cav-mp s1) 6)
  ))
)
