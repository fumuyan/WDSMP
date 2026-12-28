; ============================================================
; 卡牌 10「间谍带回敌营的消息」最小算例（卡牌模式）
; 敌方 s2 手上有 e1/e2/e3；打出卡 10（牌模式），三张全部面朝下，
; 然后查看 e1、e2；e3 因 2 张上限不能查看。
; 预期解：play-game-card-10-cards(c10,s1,s2) →
;         inspect-enemy-card(e1,s1,s2) → inspect-enemy-card(e2,s1,s2)
; ============================================================
(define (problem napoleon-card-10-spy-message-p1)
  (:domain napoleon-card-10-spy-message)
  (:objects
    s1 s2 - side
    c10 e1 e2 e3 - card
  )
  (:init
    (phase-card s1)
    (in-hand c10 s1)
    (card-type c10 game)
    (= (inf-mp c10) 4)
    (= (cav-mp c10) 6)
    (= (vp c10) 0)
    (= (deck-count c10) 1)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)

    (enemy-side s1 s2)
    (in-hand e1 s2) (in-hand e2 s2) (in-hand e3 s2)
  )
  (:goal (and
    (played c10)
    (face-down e1) (face-down e2) (face-down e3)
    (revealed-to e1 s1) (revealed-to e2 s1)
    (not (revealed-to e3 s1))
    (= (spy-cards-used s1) 2)
    (= (score s1) 0)
    (= (side-inf-mp s1) 4)
    (= (side-cav-mp s1) 6)
  ))
)
