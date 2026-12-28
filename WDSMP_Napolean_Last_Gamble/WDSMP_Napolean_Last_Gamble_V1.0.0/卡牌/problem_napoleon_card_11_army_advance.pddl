; ============================================================
; 卡牌 11「全军前进」最小算例
; f1、f2 有补给，f3 的 u5 断补；卡面允许指派 2 个编制自动通过
; 主动性检定并脱离指挥。目标：指派 f1、f2；f3 因断补（且已满 2 个）
; 不能被指派；f3 的 u5 仍接受指挥。
; 预期解：play-march-card-11(c11,s1) →
;         army-advance-formation(f1,s1) →
;         army-advance-formation(f2,s1)
; ============================================================
(define (problem napoleon-card-11-army-advance-p1)
  (:domain napoleon-card-11-army-advance)
  (:objects
    s1 - side
    c11 - card
    f1 f2 f3 - formation
    u1 u2 u3 u4 u5 - unit
    o1 - unit
  )
  (:init
    (phase-command s1)
    (in-hand c11 s1)
    (card-type c11 march)
    (= (inf-mp c11) 4)
    (= (cav-mp c11) 6)
    (= (vp c11) -1)
    (= (deck-count c11) 1)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)
    (= (army-advance-used s1) 0)

    (formation-side f1 s1) (formation-side f2 s1) (formation-side f3 s1)
    (formation-of u1 f1) (formation-of u2 f1) (formation-of o1 f1)
    (formation-of u3 f2) (formation-of u4 f2)
    (formation-of u5 f3)

    (combat-unit u1) (combat-unit u2)
    (combat-unit u3) (combat-unit u4)
    (combat-unit u5)
    (officer o1)

    (in-supply u1 s1) (in-supply u2 s1)
    (in-supply u3 s1) (in-supply u4 s1)
    ; u5 断补，f3 不能被指派

    (in-command u1) (in-command u2)
    (in-command u3) (in-command u4)
    (in-command u5)
    (in-command o1)
  )
  (:goal (and
    (played c11)
    (army-advanced f1) (army-advanced f2)
    (not (army-advanced f3))
    (passed u1) (passed u2) (passed u3) (passed u4)
    (not (passed u5))
    (out-of-command u1) (out-of-command u2)
    (out-of-command u3) (out-of-command u4)
    (out-of-command o1)
    (not (out-of-command u5))
    (not (in-command u1)) (not (in-command u3)) (not (in-command o1))
    (in-command u5)
    (= (army-advance-used s1) 2)
    (= (score s1) -1)
    (= (side-inf-mp s1) 4)
    (= (side-cav-mp s1) 6)
  ))
)
