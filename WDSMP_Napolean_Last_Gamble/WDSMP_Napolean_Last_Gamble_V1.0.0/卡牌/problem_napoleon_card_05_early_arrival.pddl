; ============================================================
; 卡牌 05「提早到达」最小算例
; 卡 #2 推迟开始仍在生效（delayed-start + g1 sleeping）；打出卡 05
; 后，u1/u2/u3（初始部队）获得 in-command，g1 被唤醒，u4（增援）
; 不获得指挥。
; 预期解：play-mode-card-05(c5,s1)
; ============================================================
(define (problem napoleon-card-05-early-arrival-p1)
  (:domain napoleon-card-05-early-arrival)
  (:objects
    s1 - side
    c5 - card
    g1 - unit
    u1 u2 u3 u4 - unit
    h1 h2 h3 h4 - hex
  )
  (:init
    (mode-card-step)
    (in-hand c5 s1)
    (card-type c5 mode)
    (= (inf-mp c5) 4)
    (= (cav-mp c5) 6)
    (= (vp c5) -1)
    (= (deck-count c5) 1)
    (= (mode-rank c5) 5)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)

    ; 卡 #2「推迟开始」仍在生效
    (delayed-start s1)
    (leader g1)
    (unit-side g1 s1)
    (sleeping g1)

    ; 初始部队
    (unit-side u1 s1) (unit-side u2 s1) (unit-side u3 s1)
    (initial-unit u1) (initial-unit u2) (initial-unit u3)
    (at u1 h1) (at u2 h2) (at u3 h3)

    ; 增援：不是初始部队
    (unit-side u4 s1)
    (at u4 h4)
  )
  (:goal (and
    (played c5)
    (not (delayed-start s1))
    (not (sleeping g1))
    (in-command u1) (in-command u2) (in-command u3)
    (not (in-command u4))
    (= (score s1) -1)
    (= (side-inf-mp s1) 4)
    (= (side-cav-mp s1) 6)
  ))
)
