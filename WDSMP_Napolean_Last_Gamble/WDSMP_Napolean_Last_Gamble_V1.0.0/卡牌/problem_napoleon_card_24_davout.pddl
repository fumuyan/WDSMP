; ============================================================
; 卡牌 24「达武元帅 ★」最小算例
; 格鲁希 g1 在 h1；达武 n1 在场外；u1 与 g1 同格、在达武堆叠中。
; 打出卡 24（-2 分，5/7）后：g1 被移除，达武到 h1；u1 在战后推进
; 中额外推进一格 h1→h2（第二格相邻且空）。
; 预期解：play-leader-card-24(c24,s1,g1,n1,h1) →
;         davout-extra-advance(u1,h1,h2,s1)
; ============================================================
(define (problem napoleon-card-24-davout-p1)
  (:domain napoleon-card-24-davout)
  (:objects
    s1 - side
    c24 - card
    g1 n1 - unit
    u1 - unit
    h1 h2 - hex
  )
  (:init
    (phase-command s1)
    (in-hand c24 s1)
    (card-type c24 leader-card)
    (= (inf-mp c24) 5)
    (= (cav-mp c24) 7)
    (= (vp c24) -2)
    (= (deck-count c24) 1)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)

    ; 旧将领：格鲁希
    (unit-side g1 s1)
    (leader g1)
    (grouchy g1)
    (at g1 h1)

    ; 达武在場外
    (unit-side n1 s1)
    (leader n1)
    (davout n1)
    (off-map n1)

    ; 达武堆叠中的单位
    (unit-side u1 s1)
    (at u1 h1)
    (in-davout-stack u1)

    (adjacent h1 h2)
    ; h2 为空；h1/h2 均不在敌方控制区
  )
  (:goal (and
    (played c24)
    (davout-turn s1)
    (davout-supply s1)
    (davout-capture-plus s1)
    (off-map g1)
    (removed g1)
    (not (at g1 h1))
    (not (off-map n1))
    (at n1 h1)
    (at u1 h2)
    (extra-advance-used u1)
    (= (score s1) -2)
    (= (side-inf-mp s1) 5)
    (= (side-cav-mp s1) 7)
  ))
)
