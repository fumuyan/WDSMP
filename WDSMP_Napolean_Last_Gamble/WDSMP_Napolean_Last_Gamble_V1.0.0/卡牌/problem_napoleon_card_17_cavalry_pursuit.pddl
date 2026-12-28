; ============================================================
; 卡牌 17「骑兵追击」最小算例（突破 OR）
; 重骑兵 cav1 参与过之前战斗（attacks=1），在 h1；防御单位 def1 在 h2。
; 冲锋表结果预置为 or-result（突破）。打出卡 17 后：cav1 追击 def1，
; def1 未减损→减损并按 12.36 退到 h3；h2 空出；cav1 推进到 h2，
; 不能再第三次进攻。
; 预期解：play-tactical-card-17(c17,s1) →
;         pursuit-attack(cav1,def1,h1,h2,s1) →
;         pursuit-breakthrough(cav1,def1,def1,h2,h3,s1) →
;         pursuit-advance(cav1,h1,h2,s1)
; ============================================================
(define (problem napoleon-card-17-cavalry-pursuit-p1)
  (:domain napoleon-card-17-cavalry-pursuit)
  (:objects
    s1 s2 - side
    c17 - card
    cav1 def1 - unit
    h1 h2 h3 - hex
  )
  (:init
    (phase-combat s1)
    (in-hand c17 s1)
    (card-type c17 tactical)
    (= (inf-mp c17) 4)
    (= (cav-mp c17) 6)
    (= (vp c17) 0)
    (= (deck-count c17) 2)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)
    (= (attacks cav1) 1)

    (unit-side cav1 s1)
    (cavalry cav1)
    (heavy-cavalry cav1)
    (participated cav1)
    (at cav1 h1)

    (unit-side def1 s2)
    (at def1 h2)
    (adjacent h1 h2)
    (adjacent h2 h1)

    ; 14.0 冲锋表结果：突破（OR）
    (charge-result cav1 def1 or-result)
  )
  (:goal (and
    (played c17)
    (pursuit-turn s1)
    (pursued cav1 def1)
    (= (attacks cav1) 2)
    (reduced def1)
    (at def1 h3)
    (not (at def1 h2))
    (at cav1 h2)
    (no-third-attack cav1)
    (= (score s1) 0)
    (= (side-inf-mp s1) 4)
    (= (side-cav-mp s1) 6)
  ))
)
