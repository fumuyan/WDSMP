; ============================================================
; 卡牌 28「强行军」最小算例
; 敌方 s2 的战斗阶段；己方 u1 有补给、在 h1（不在 ZOC）。打出卡 28
; （-1 分，4/6）后，u1 获得主动移动资格，走一格到 h2（起点/终点都
; 不在 ZOC），移动结束。
; 预期解：play-tactical-card-28(c28,s1,u1,s2) →
;         forced-march-move(u1,h1,h2,s1)
; ============================================================
(define (problem napoleon-card-28-forced-march-p1)
  (:domain napoleon-card-28-forced-march)
  (:objects
    s1 s2 - side
    c28 - card
    u1 - unit
    h1 h2 h3 - hex
  )
  (:init
    (phase-combat s2)
    (enemy-side s1 s2)
    (in-hand c28 s1)
    (card-type c28 tactical)
    (= (inf-mp c28) 4)
    (= (cav-mp c28) 6)
    (= (vp c28) -1)
    (= (deck-count c28) 3)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)

    (unit-side u1 s1)
    (at u1 h1)
    (in-supply u1 s1)
    (adjacent h1 h2)
    (in-ezoc h3)
  )
  (:goal (and
    (played c28)
    (forced-march-done u1)
    (at u1 h2)
    (not (at u1 h1))
    (= (score s1) -1)
    (= (side-inf-mp s1) 4)
    (= (side-cav-mp s1) 6)
  ))
)
