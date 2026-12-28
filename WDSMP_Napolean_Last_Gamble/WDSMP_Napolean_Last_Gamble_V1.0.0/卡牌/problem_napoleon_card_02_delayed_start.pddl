; ============================================================
; 卡牌 02「推迟开始 ★」最小算例
; 先打出卡 02：g1、g2 进入睡眠；随后敌方 e1 与 g1 10 格内的 u1
; 接触，按唤醒条件 3 叫醒 g1（g2 仍睡眠）。
; 预期解：play-mode-card-02(c2,s1) → wake-by-enemy-contact(g1,s1)
; ============================================================
(define (problem napoleon-card-02-delayed-start-p1)
  (:domain napoleon-card-02-delayed-start)
  (:objects
    s1 - side
    c2 - card
    g1 g2 - unit
    u1 - unit
    e1 - unit
    h1 h2 h3 h4 - hex
  )
  (:init
    (mode-card-step)
    (in-hand c2 s1)
    (card-type c2 mode)
    (long-term c2)
    (= (inf-mp c2) 2)
    (= (cav-mp c2) 3)
    (= (vp c2) 1)
    (= (deck-count c2) 1)
    (= (mode-rank c2) 2)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)
    (= (wake-threshold s1) 1)

    (leader g1) (leader g2)
    (unit-side g1 s1) (unit-side g2 s1) (unit-side u1 s1)
    (enemy-of e1 s1)

    (at g1 h1) (at g2 h2) (at u1 h3) (at e1 h4)
    (contact e1 u1)
    (within-10 g1 u1)

    (phase-command s1)
  )
  (:goal (and
    (delayed-start s1)
    (not (sleeping g1))
    (sleeping g2)
    (= (score s1) 1)
    (= (side-inf-mp s1) 2)
    (= (side-cav-mp s1) 3)
  ))
)
