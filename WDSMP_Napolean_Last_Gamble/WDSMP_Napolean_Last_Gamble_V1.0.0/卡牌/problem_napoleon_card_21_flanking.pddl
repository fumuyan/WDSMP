; ============================================================
; 卡牌 21「迂回运动」最小算例
; 统帅 l1 在 h1（cp=2）；有补给的 u1 在 h2，位于 8 格内且同师。
; 打出卡 21（0 分，5/7）后，u1 接受指挥，花费 1 点 cp。
; 预期解：play-march-card-21(c21,s1) → flank-command-unit(l1,u1,h2,s1)
; ============================================================
(define (problem napoleon-card-21-flanking-p1)
  (:domain napoleon-card-21-flanking)
  (:objects
    s1 - side
    c21 - card
    l1 u1 - unit
    h1 h2 - hex
  )
  (:init
    (phase-command s1)
    (in-hand c21 s1)
    (card-type c21 march)
    (= (inf-mp c21) 5)
    (= (cav-mp c21) 7)
    (= (vp c21) 0)
    (= (deck-count c21) 1)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)
    (= (cp l1) 2)

    (leader l1)
    (unit-side l1 s1)
    (at l1 h1)

    (unit-side u1 s1)
    (at u1 h2)
    (in-supply u1 s1)
    (in-range8 l1 u1)
    (same-division-hex h2)
  )
  (:goal (and
    (played c21)
    (flank-command-turn s1)
    (in-command u1)
    (= (cp l1) 1)
    (= (score s1) 0)
    (= (side-inf-mp s1) 5)
    (= (side-cav-mp s1) 7)
  ))
)
