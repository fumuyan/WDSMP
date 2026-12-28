; ============================================================
; 卡牌 23「苏尔特元帅 ★」最小算例（模式 A）
; 拿破仑 n1 在场；u1 在 h2。打出卡 23 的模式 A（-2 分，4/6）后：
; 拿破仑指挥值 +1 持续 3 回合，并立即给 u1 一条额外行军命令。
; 预期解：play-leader-card-23a(c23,s1,n1) →
;         issue-soult-extra-march(u1,s1)
; ============================================================
(define (problem napoleon-card-23-soult-p1)
  (:domain napoleon-card-23-soult)
  (:objects
    s1 - side
    c23 - card
    n1 u1 - unit
    h1 h2 - hex
  )
  (:init
    (phase-command s1)
    (in-hand c23 s1)
    (card-type c23 leader-card)
    (= (inf-mp c23) 4)
    (= (cav-mp c23) 6)
    (= (vp c23) -2)
    (= (deck-count c23) 1)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)
    (= (bonus-turns s1) 0)

    (napoleon n1)
    (leader n1)
    (unit-side n1 s1)
    (at n1 h1)

    (unit-side u1 s1)
    (at u1 h2)
  )
  (:goal (and
    (played c23)
    (napoleon-cp-bonus s1)
    (= (bonus-turns s1) 3)
    (extra-march-order u1)
    (= (score s1) -2)
    (= (side-inf-mp s1) 4)
    (= (side-cav-mp s1) 6)
  ))
)
