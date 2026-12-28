; ============================================================
; 卡牌 03「炮火掩护」最小算例
; 炮兵 a1（在撤退堆叠中）掩护撤退中的 u1：打出卡 03，撤退忽略
; 敌方控制区；a1 因在撤退堆叠中被消灭（炮被丢弃）。
; 预期解：play-tactical-card-03-suppress-zoc(c3,s1,a1,u1,h1)
; ============================================================
(define (problem napoleon-card-03-artillery-cover-p1)
  (:domain napoleon-card-03-artillery-cover)
  (:objects
    s1 - side
    c3 p1 - card
    a1 u1 - unit
    h1 h2 - hex
  )
  (:init
    (phase-combat)
    (in-hand c3 s1)
    (card-type c3 tactical)
    (card-type p1 tactical)
    (= (inf-mp c3) 4)
    (= (cav-mp c3) 6)
    (= (vp c3) 0)
    (= (deck-count c3) 2)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)

    (artillery a1)
    (unit-side a1 s1)
    (at a1 h1)
    (retreating u1)
    (unit-side u1 s1)
    (at u1 h2)
    (in-range-los a1 u1)
    (in-retreat-stack a1)

    (cavalry-pursuit p1)
    (pursuit-played-this-phase p1)
  )
  (:goal (and
    (zoc-suppressed u1)
    (eliminated a1)
    (not (at a1 h1))
    (played c3)
    (= (score s1) 0)
  ))
)
