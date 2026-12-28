; ============================================================
; 卡牌 21（红色 / 反法同盟）「矛盾的命令 ★」最小算例
; 法军 s2 的 u1 当前处于行军命令下；反法同盟 s1 打出卡 81（-2 分，
; 5/7）后：u1 被延迟；掷骰结果预置为 3-4 → 3 回合。
; 预期解：play-march-card-21-red(c21,s1,s2,u1,h2)
; ============================================================
(define (problem napoleon-card-21-contradictory-orders-p1)
  (:domain napoleon-card-21-contradictory-orders)
  (:objects
    s1 s2 - side
    c21 - card
    u1 - unit
    h1 h2 - hex
  )
  (:init
    (phase-card s1)
    (in-hand c21 s1)
    (card-type c21 march)
    (= (inf-mp c21) 5)
    (= (cav-mp c21) 7)
    (= (vp c21) -2)
    (= (deck-count c21) 1)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)
    ; 掷骰结果预置：3-4 → 3 回合
    (= (delay-turns s1) 3)

    (enemy-side s1 s2)
    (unit-side u1 s2)
    (march-order u1 h2)
    (initial-pos u1 h1)
  )
  (:goal (and
    (played c21)
    (delayed u1)
    (= (delay-turns s1) 3)
    (= (score s1) -2)
    (= (side-inf-mp s1) 5)
    (= (side-cav-mp s1) 7)
  ))
)
