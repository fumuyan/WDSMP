; ============================================================
; 卡牌 31「德蒙蒂翁 ★」最小算例
; 拿破仑 n1 在场；己方单位 u1 在 h2，不在敌方控制区。
; 打出卡 31（-2 分，5/7）后：拿破仑指挥值 +1 持续 4 回合；
; 下次补给检定时 u1 有补给。
; 预期解：play-game-card-31(c31,s1,n1)
; ============================================================
(define (problem napoleon-card-31-desmontion-p1)
  (:domain napoleon-card-31-desmontion)
  (:objects
    s1 - side
    c31 - card
    n1 u1 - unit
    h1 h2 - hex
  )
  (:init
    (phase-command s1)
    (in-hand c31 s1)
    (card-type c31 game)
    (= (inf-mp c31) 5)
    (= (cav-mp c31) 7)
    (= (vp c31) -2)
    (= (deck-count c31) 1)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)

    (napoleon n1)
    (leader n1)
    (unit-side n1 s1)
    (at n1 h1)

    (unit-side u1 s1)
    (at u1 h2)
    ; h2 不在敌方控制区
  )
  (:goal (and
    (played c31)
    (napoleon-cp-bonus s1)
    (= (bonus-turns s1) 4)
    (supply-all s1)
    (supplied u1 s1)
    (= (score s1) -2)
    (= (side-inf-mp s1) 5)
    (= (side-cav-mp s1) 7)
  ))
)
