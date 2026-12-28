; ============================================================
; 卡牌 14「大炮群 ★」最小算例
; 6 个炮兵 a1..a6；卡面允许最多 5 个。目标：组建 a1..a5（a6 因
; 5 个上限不能加入），全部自动接受指挥；收拢后 a1 用队形奖励干扰
; h7 的敌方控制区，a2 取消骑兵追击卡 p1。
; 预期解：play-tactical-card-14(c14,s1) → 加入 a1..a5 →
;         battery-close(s1) → battery-disrupt-zoc(a1,h7,s1) →
;         battery-cancel-pursuit(a2,p1,s1)
; ============================================================
(define (problem napoleon-card-14-grand-battery-p1)
  (:domain napoleon-card-14-grand-battery)
  (:objects
    s1 - side
    c14 p1 - card
    a1 a2 a3 a4 a5 a6 - unit
    h1 h2 h3 h4 h5 h6 h7 - hex
  )
  (:init
    (phase-combat s1)
    (in-hand c14 s1)
    (card-type c14 tactical)
    (long-term c14)
    (= (inf-mp c14) 4)
    (= (cav-mp c14) 6)
    (= (vp c14) -1)
    (= (deck-count c14) 1)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)
    (= (battery-count s1) 0)

    (unit-side a1 s1) (unit-side a2 s1) (unit-side a3 s1)
    (unit-side a4 s1) (unit-side a5 s1) (unit-side a6 s1)
    (artillery a1) (artillery a2) (artillery a3)
    (artillery a4) (artillery a5) (artillery a6)
    (at a1 h1) (at a2 h2) (at a3 h3)
    (at a4 h4) (at a5 h5) (at a6 h6)

    ; 队形：相邻格两两在 2 格内（双向）
    (within-2 h1 h2) (within-2 h2 h1)
    (within-2 h2 h3) (within-2 h3 h2)
    (within-2 h3 h4) (within-2 h4 h3)
    (within-2 h4 h5) (within-2 h5 h4)
    (within-2 h5 h6) (within-2 h6 h5)

    ; a1 的射程覆盖 h7；h7 是敌方控制区格
    (in-artillery-range a1 h7)
    (enemy-zoc-hex h7)

    ; 本战斗阶段打出的骑兵追击卡
    (cavalry-pursuit p1)
    (pursuit-this-phase p1)
  )
  (:goal (and
    (played c14)
    (battery-formed s1)
    (battery-closed s1)
    (in-battery a1) (in-battery a2) (in-battery a3)
    (in-battery a4) (in-battery a5)
    (not (in-battery a6))
    (in-command a1) (in-command a2) (in-command a3)
    (in-command a4) (in-command a5)
    (battery-bonus-ok a1)
    (disrupted-zoc h7)
    (cancelled p1)
    (= (battery-count s1) 5)
    (= (score s1) -1)
    (= (side-inf-mp s1) 4)
    (= (side-cav-mp s1) 6)
  ))
)
