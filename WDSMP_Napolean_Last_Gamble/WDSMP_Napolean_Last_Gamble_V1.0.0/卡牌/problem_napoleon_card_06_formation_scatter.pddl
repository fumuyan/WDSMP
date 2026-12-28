; ============================================================
; 卡牌 06「编制打散」最小算例（固定 1-2「不情愿的向导」）
; 法军编制 f1 的三个单位原在 h1/h2/h5；向导结果给出一条以 h3 为头、
; h3-h4-h5 的纵队布局。目标：整编制重部署为道路行军纵队。
; 预期解：guide-redeploy(f1)
; ============================================================
(define (problem napoleon-card-06-formation-scatter-guide-p1)
  (:domain napoleon-card-06-formation-scatter)
  (:objects
    s1 s2 - side
    c6 - card
    f1 - formation
    u1 u2 u3 - unit
    h1 h2 h3 h4 h5 - hex
  )
  (:init
    ; 1-2 结果（确定性算例直接置入，不跑 scatter-roll）
    (scatter-guide f1)

    ; 目标编制是法军（s2）；s1 是反法同盟
    (formation-side f1 s2)
    (enemy-side s1 s2)
    (formation-of u1 f1) (formation-of u2 f1) (formation-of u3 f1)
    (at u1 h1) (at u2 h2) (at u3 h5)

    ; 纵队：h3 为头，h3-h4-h5 逐格无间隔
    (road h3) (road h4) (road h5)
    (strongest-hex f1 h2)
    (within-6 h2 h3)
    (guide-head f1 h3)
    (guide-target u1 h3) (guide-target u2 h4) (guide-target u3 h5)
    (guide-layout f1)

    ; 卡牌数据（本算例只演练 1-2 分支）
    (= (inf-mp c6) 5)
    (= (cav-mp c6) 7)
    (= (vp c6) 1)
    (= (deck-count c6) 1)
    (= (mode-rank c6) 6)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)
  )
  (:goal (and
    (scatter-resolved f1)
    (not (scatter-guide f1))
    (at u1 h3) (at u2 h4) (at u3 h5)
    (road-march u1) (road-march u2) (road-march u3)
  ))
)
