; ============================================================
; 卡牌 25「增援提前到达 ★」最小算例
; 下一支增援 r1 原定第 5 回合到达；本算例把掷骰结果预置为
; “5-6 → 3 回合”。打出卡 25（-3 分，4/6）后，r1 提前 3 回合，
; 改为第 2 回合到达。
; 预期解：play-arrival-card-25(c25,s1) →
;         apply-early-arrival(r1,s1)
; ============================================================
(define (problem napoleon-card-25-early-reinforcement-p1)
  (:domain napoleon-card-25-early-reinforcement)
  (:objects
    s1 - side
    c25 - card
    r1 - unit
  )
  (:init
    (phase-card s1)
    (in-hand c25 s1)
    (card-type c25 arrival)
    (= (inf-mp c25) 4)
    (= (cav-mp c25) 6)
    (= (vp c25) -3)
    (= (deck-count c25) 2)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)

    (reinforcement r1)
    (= (arrival-turn r1) 5)

    ; 掷骰结果预置：5-6 → 3 回合
    (= (advance-turns s1) 3)
  )
  (:goal (and
    (played c25)
    (= (arrival-turn r1) 2)
    (early-arrived r1)
    (= (score s1) -3)
    (= (side-inf-mp s1) 4)
    (= (side-cav-mp s1) 6)
  ))
)
