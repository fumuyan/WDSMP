; ============================================================
; 卡牌 06（红色 / 反法同盟）「编制打散」最小算例（1-2 部队需要休息）
; 反法同盟编制 f1 的最强堆叠在 h1；最近己方增援进场格 h2 是道路格。
; 打出红色版卡 06（+1 分，5/7）后，掷骰结果预置为 1-2：最强堆叠
; 移出地图，从 h2 重新进场；拥有者可写下行军命令。
; 预期解：play-mode-card-06-red(c6,s1,f1,s2) → rest-reenter(f1,h2)
; ============================================================
(define (problem napoleon-card-06-coalition-scatter-p1)
  (:domain napoleon-card-06-coalition-scatter)
  (:objects
    s1 s2 - side
    c6 - card
    f1 - formation
    u1 u2 - unit
    h1 h2 - hex
    t1 - town
  )
  (:init
    (mode-card-step)
    (in-hand c6 s1)
    (card-type c6 mode)
    (= (inf-mp c6) 5)
    (= (cav-mp c6) 7)
    (= (vp c6) 1)
    (= (deck-count c6) 1)
    (= (mode-rank c6) 6)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)

    ; 目标编制为反法同盟 s1
    (formation-side f1 s1)
    (enemy-side s1 s2)
    (formation-of u1 f1) (formation-of u2 f1)
    (unit-side u1 s1) (unit-side u2 s1)

    (strongest-stack f1 h1)
    (nearest-entry f1 h2)
    (road h2)

    ; 1-2 结果（确定性算例直接置入，不跑 scatter-roll）
    (scatter-rest f1)
  )
  (:goal (and
    (played c6)
    (rest-reenter f1 h2)
    (removed-stack f1)
    (march-order f1)
    (scatter-resolved f1)
    (= (score s1) 1)
    (= (side-inf-mp s1) 5)
    (= (side-cav-mp s1) 7)
  ))
)
