; ============================================================
; 卡牌 04「整补」最小算例
; u1/u2 有补给，翻面增量为 3/2；u3 增量 4（三者合计 9 > 8，不能
; 全翻）；u4 无补给，不能翻。
; 预期解：play-mode-card-04(c4,s1) → replenish-unit(u1,s1)
;         → replenish-unit(u2,s1) → close-replenish(s1)
; ============================================================
(define (problem napoleon-card-04-replenishment-p1)
  (:domain napoleon-card-04-replenishment)
  (:objects
    s1 - side
    c4 - card
    u1 u2 u3 u4 - unit
  )
  (:init
    (mode-card-step)
    (in-hand c4 s1)
    (card-type c4 mode)
    (= (inf-mp c4) 4)
    (= (cav-mp c4) 6)
    (= (vp c4) -1)
    (= (deck-count c4) 2)
    (= (mode-rank c4) 4)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)
    (= (replenish-used s1) 0)

    (unit-side u1 s1) (unit-side u2 s1) (unit-side u3 s1) (unit-side u4 s1)
    (reduced u1) (reduced u2) (reduced u3) (reduced u4)
    (in-supply u1 s1) (in-supply u2 s1) (in-supply u3 s1)
    ; u4 不在补给中

    (= (strength u1) 2) (= (strength-gain u1) 3)
    (= (strength u2) 3) (= (strength-gain u2) 2)
    (= (strength u3) 3) (= (strength-gain u3) 4)
    (= (strength u4) 1) (= (strength-gain u4) 1)
  )
  (:goal (and
    (played c4)
    (not (reduced u1)) (full-strength u1) (= (strength u1) 5)
    (not (reduced u2)) (full-strength u2) (= (strength u2) 5)
    (reduced u3)
    (reduced u4)
    (= (replenish-used s1) 5)
    (not (replenish-open s1))
    (= (score s1) -1)
    (= (side-inf-mp s1) 4)
    (= (side-cav-mp s1) 6)
  ))
)
