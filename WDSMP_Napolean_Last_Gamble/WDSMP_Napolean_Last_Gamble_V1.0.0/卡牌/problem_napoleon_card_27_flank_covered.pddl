; ============================================================
; 卡牌 27「侧翼受掩护」最小算例
; 己方堆叠 k1 已得到撤退结果，在 h1；敌方堆叠 e1 刚在本战斗阶段
; 战后推进，其控制区覆盖 h2。打出卡 27（-1 分，4/6）后，k1 可以
; 撤退进入/穿过 e1 的控制区（含 ZOC→ZOC）。
; 预期解：play-tactical-card-27(c27,s1,k1)
; ============================================================
(define (problem napoleon-card-27-flank-covered-p1)
  (:domain napoleon-card-27-flank-covered)
  (:objects
    s1 s2 - side
    c27 - card
    k1 e1 - stack
    h1 h2 - hex
  )
  (:init
    (phase-combat s1)
    (in-hand c27 s1)
    (card-type c27 tactical)
    (= (inf-mp c27) 4)
    (= (cav-mp c27) 6)
    (= (vp c27) -1)
    (= (deck-count c27) 3)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)

    ; 撤退中的己方堆叠
    (stack-side k1 s1)
    (retreat-result k1)
    (at k1 h1)

    ; 刚战后推进的敌方堆叠及其控制区
    (stack-side e1 s2)
    (enemy-side e1 s1)
    (just-advanced e1)
    (ezoc-of e1 h2)
  )
  (:goal (and
    (played c27)
    (flank-covered k1)
    (retreat-through-ok k1 h1 h2 s1)
    (= (score s1) -1)
    (= (side-inf-mp s1) 4)
    (= (side-cav-mp s1) 6)
  ))
)
