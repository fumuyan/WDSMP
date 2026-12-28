; ============================================================
; 卡牌 27（红色 / 反法同盟）「侧翼受掩护」最小算例
; 与蓝方算例相同，但红色牌堆有 2 张副本（deck-count 2）。
; 己方堆叠 k1 已得到撤退结果，在 h1；敌方堆叠 e1 刚在本战斗阶段
; 战后推进，其控制区覆盖 h2。打出卡 90（-1 分，4/6）后，k1 可以
; 撤退进入/穿过 e1 的控制区（含 ZOC→ZOC）。
; 预期解：play-tactical-card-27(c27r,s1,k1)
; ============================================================
(define (problem napoleon-card-27-flank-covered-red-p1)
  (:domain napoleon-card-27-flank-covered)
  (:objects
    s1 s2 - side
    c27r - card
    k1 e1 - stack
    h1 h2 - hex
  )
  (:init
    (phase-combat s1)
    (in-hand c27r s1)
    (card-type c27r tactical)
    (= (inf-mp c27r) 4)
    (= (cav-mp c27r) 6)
    (= (vp c27r) -1)
    (= (deck-count c27r) 2)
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
    (played c27r)
    (flank-covered k1)
    (retreat-through-ok k1 h1 h2 s1)
    (= (score s1) -1)
    (= (side-inf-mp s1) 4)
    (= (side-cav-mp s1) 6)
  ))
)
