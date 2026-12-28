; ============================================================
; 卡牌 31（红色 / 反法同盟）「格奈泽瑙」最小算例
; 布吕歇尔 b1 在 h2；己方单位 u1 在 h1（h1 在 h2 的 3 格内）；
; 普鲁士单位 p1 位于等待回复单位栏。打出卡 100（-1 分，4/6）后：
; u1 可以取消并重掷战斗骰；p1 自动回复。
; 预期解：play-leader-card-31-red(c31,s1)
; ============================================================
(define (problem napoleon-card-31-gneisenau-p1)
  (:domain napoleon-card-31-gneisenau)
  (:objects
    s1 - side
    c31 - card
    b1 u1 p1 - unit
    h1 h2 - hex
  )
  (:init
    (phase-combat s1)
    (in-hand c31 s1)
    (card-type c31 leader-card)
    (= (inf-mp c31) 4)
    (= (cav-mp c31) 6)
    (= (vp c31) -1)
    (= (deck-count c31) 1)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)

    ; 布吕歇尔与 3 格内的己方单位
    (blucher b1)
    (unit-side b1 s1)
    (at b1 h2)
    (unit-side u1 s1)
    (at u1 h1)
    (within-3 h1 h2)

    ; 等待回复单位栏里的普鲁士单位
    (prussian p1)
    (unit-side p1 s1)
    (waiting-reply p1)
  )
  (:goal (and
    (played c31)
    (gneisenau-active s1)
    (reroll-ok u1 s1)
    (recover-prussian p1 s1)
    (= (score s1) -1)
    (= (side-inf-mp s1) 4)
    (= (side-cav-mp s1) 6)
  ))
)
