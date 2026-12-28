; ============================================================
; 卡牌 15「炮声 ★」最小算例
; u1 在 h1；h2 是上一回合己方炮击目标。打出卡 15 后，u1 获得向
; h2 的临时行军命令（sound-of-guns），直到与 h2 相邻或被取消。
; 本算例只演练“下临时命令 + 卡入场”。
; 预期解：play-march-card-15(c15,s1,u1,h2)
; ============================================================
(define (problem napoleon-card-15-sound-of-guns-p1)
  (:domain napoleon-card-15-sound-of-guns)
  (:objects
    s1 - side
    c15 - card
    u1 - unit
    h1 h2 - hex
  )
  (:init
    (phase-command s1)
    (in-hand c15 s1)
    (card-type c15 march)
    (long-term c15)
    (= (inf-mp c15) 4)
    (= (cav-mp c15) 6)
    (= (vp c15) -1)
    (= (deck-count c15) 1)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)

    (unit-side u1 s1)
    (at u1 h1)

    ; 上一回合己方炮击目标格
    (bombardment-target h2 s1)
  )
  (:goal (and
    (played c15)
    (march-order u1 h2)
    (sound-of-guns u1 h2)
    (sound-card c15 u1 h2)
    (= (score s1) -1)
    (= (side-inf-mp s1) 4)
    (= (side-cav-mp s1) 6)
  ))
)
