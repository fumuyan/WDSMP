; ============================================================
; 卡牌 08「接敌行军 ★」最小算例
; u1 在 h1，卡面给出一条额外行军命令，目标 h2；打出后卡放到地图上，
; 订单持续到抵达或取消。本算例只演练“下命令 + 卡入场”。
; 预期解：play-march-card-08(c8,s1,u1,h2)
; ============================================================
(define (problem napoleon-card-08-approach-march-p1)
  (:domain napoleon-card-08-approach-march)
  (:objects
    s1 - side
    c8 - card
    u1 - unit
    h1 h2 - hex
  )
  (:init
    (phase-command s1)
    (in-hand c8 s1)
    (card-type c8 march)
    (long-term c8)
    (= (inf-mp c8) 5)
    (= (cav-mp c8) 7)
    (= (vp c8) 0)
    (= (deck-count c8) 2)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)

    (unit-side u1 s1)
    (at u1 h1)
  )
  (:goal (and
    (played c8)
    (march-order u1 h2)
    (extra-march-order u1 h2)
    (card-on-map c8)
    (card-order c8 u1 h2)
    (= (score s1) 0)
    (= (side-inf-mp s1) 5)
    (= (side-cav-mp s1) 7)
  ))
)
