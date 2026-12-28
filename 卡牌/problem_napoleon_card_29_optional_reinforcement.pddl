; ============================================================
; 卡牌 29「候补增援 ★」最小算例
; 当前第 3 回合；候补增援 r1；掷骰结果预置为 3-4 → 2 回合。
; 全部增援尚未进场，所以打出卡 29 会扣 -3 分；r1 在第 3+2=5 回合
; 到达。
; 预期解：play-arrival-card-29(c29,s1) →
;         apply-optional-arrival(r1,s1)
; ============================================================
(define (problem napoleon-card-29-optional-reinforcement-p1)
  (:domain napoleon-card-29-optional-reinforcement)
  (:objects
    s1 - side
    c29 - card
    r1 - unit
  )
  (:init
    (phase-card s1)
    (in-hand c29 s1)
    (card-type c29 arrival)
    (= (inf-mp c29) 4)
    (= (cav-mp c29) 6)
    (= (vp c29) -3)
    (= (deck-count c29) 4)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)
    (= (current-turn s1) 3)
    (= (advance-turns s1) 2)

    (optional-reinforcement r1)
    ; all-reinforcements-entered 不成立
  )
  (:goal (and
    (played c29)
    (= (arrival-turn r1) 5)
    (arrived r1)
    (= (score s1) -3)
    (= (side-inf-mp s1) 4)
    (= (side-cav-mp s1) 6)
  ))
)
