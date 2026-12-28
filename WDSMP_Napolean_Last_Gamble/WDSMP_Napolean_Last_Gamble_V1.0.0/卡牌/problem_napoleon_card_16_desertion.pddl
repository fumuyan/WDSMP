; ============================================================
; 卡牌 16（红色 / 反法同盟）「临阵脱逃 ★」最小算例
; 法军 s2 的军官 o1 与师 d1（u1/u2 属于 d1）。反法同盟 s1 打出卡 73
; （-1 分，4/6）后：o1、u1、u2 的主动值均 -1，持续 4 回合。
; 预期解：play-game-card-16-red(c16,s1,s2,o1,d1)
; ============================================================
(define (problem napoleon-card-16-desertion-p1)
  (:domain napoleon-card-16-desertion)
  (:objects
    s1 s2 - side
    c16 - card
    o1 u1 u2 - unit
    d1 - division
  )
  (:init
    (phase-card s1)
    (in-hand c16 s1)
    (card-type c16 game)
    (= (inf-mp c16) 4)
    (= (cav-mp c16) 6)
    (= (vp c16) -1)
    (= (deck-count c16) 1)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)

    ; 目标是法军 s2
    (enemy-side s1 s2)
    (officer o1) (unit-side o1 s2)
    (division d1) (officer-division o1 d1)
    (unit-side u1 s2) (division-of u1 d1)
    (unit-side u2 s2) (division-of u2 d1)
  )
  (:goal (and
    (played c16)
    (chosen-officer o1)
    (chosen-division d1)
    (penalty-active s1)
    (= (penalty-turns s1) 4)
    (initiative-penalty o1 s1)
    (initiative-penalty u1 s1)
    (initiative-penalty u2 s1)
    (= (score s1) -1)
    (= (side-inf-mp s1) 4)
    (= (side-cav-mp s1) 6)
  ))
)
