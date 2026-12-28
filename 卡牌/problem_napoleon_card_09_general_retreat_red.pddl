; ============================================================
; 卡牌 09（红色 / 反法同盟）「全体撤退 ★」最小算例
; 与蓝方算例相同，但红色牌堆有 2 张副本（deck-count 2）。
; u1 在敌方控制区；打出卡 62（+1 分，5/7），下全体撤退命令到 h1，
; 并在本回合移动阶段开始时脱离敌方控制区。
; 预期解：play-march-card-09(c9r,s1,h1) → zoc-disengage(u1,s1)
; ============================================================
(define (problem napoleon-card-09-general-retreat-red-p1)
  (:domain napoleon-card-09-general-retreat)
  (:objects
    s1 - side
    c9r - card
    u1 - unit
    h1 h2 - hex
  )
  (:init
    (phase-command s1)
    (phase-move-start s1)
    (in-hand c9r s1)
    (card-type c9r march)
    (long-term c9r)
    (= (inf-mp c9r) 5)
    (= (cav-mp c9r) 7)
    (= (vp c9r) 1)
    (= (deck-count c9r) 2)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)

    (unit-side u1 s1)
    (at u1 h2)
    (in-ezoc u1)
  )
  (:goal (and
    (played c9r)
    (general-retreat s1 h1)
    (used-general-retreat s1)
    (retreat-closer s1)
    (low-morale-reorg-plus s1)
    (not (in-ezoc u1))
    (zoc-ignored u1)
    (= (score s1) 1)
    (= (side-inf-mp s1) 5)
    (= (side-cav-mp s1) 7)
  ))
)
