; ============================================================
; 卡牌 23（红色 / 反法同盟）「威灵顿 ★」最小算例
; 威灵顿 w1 与英盟军步兵 u1 同格。打出卡 84（-1 分，4/6）后：
; w1 与步兵同格时不会被俘；u1 近战主动值 +1；w1 指挥值 6，
; 持续本回合与下一回合（2 回合）。
; 预期解：play-leader-card-23-red(c23,s1,w1)
; ============================================================
(define (problem napoleon-card-23-wellington-p1)
  (:domain napoleon-card-23-wellington)
  (:objects
    s1 s2 - side
    c23 - card
    w1 u1 - unit
    h1 h2 - hex
  )
  (:init
    (phase-command s1)
    (in-hand c23 s1)
    (card-type c23 leader-card)
    (= (inf-mp c23) 4)
    (= (cav-mp c23) 6)
    (= (vp c23) -1)
    (= (deck-count c23) 1)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)
    (= (command-value w1) 4)
    (= (bonus-turns s1) 0)

    (wellington w1)
    (leader w1)
    (unit-side w1 s1)
    (at w1 h1)

    (unit-side u1 s1)
    (infantry u1)
    (english-allied u1)
    (at u1 h1)
  )
  (:goal (and
    (played c23)
    (wellington-active s1)
    (capture-immune w1 s1)
    (melee-initiative-plus u1 s1)
    (wellington-cp-bonus s1)
    (= (command-value w1) 6)
    (= (bonus-turns s1) 2)
    (= (score s1) -1)
    (= (side-inf-mp s1) 4)
    (= (side-cav-mp s1) 6)
  ))
)
