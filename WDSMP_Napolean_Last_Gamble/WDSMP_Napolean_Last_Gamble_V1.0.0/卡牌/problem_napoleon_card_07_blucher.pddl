; ============================================================
; 卡牌 07（红色 / 反法同盟）「布吕歇尔」最小算例
; 布吕歇尔 b1 在 h1；普鲁士 u1/u2 在 3 格内。打出卡 59（-1 分，4/6）
; 后：布吕歇尔指挥范围降为 3；u1/u2 接受指挥（最多 3 个）；近战修正
; 条件成立。
; 预期解：play-leader-card-07-red(c7,s1,b1) →
;         blucher-command-unit(b1,u1,s1) →
;         blucher-command-unit(b1,u2,s1)
; ============================================================
(define (problem napoleon-card-07-blucher-p1)
  (:domain napoleon-card-07-blucher)
  (:objects
    s1 s2 - side
    c7 - card
    b1 u1 u2 - unit
    h1 h2 h3 - hex
  )
  (:init
    (phase-command s1)
    (in-hand c7 s1)
    (card-type c7 leader-card)
    (= (inf-mp c7) 4)
    (= (cav-mp c7) 6)
    (= (vp c7) -1)
    (= (deck-count c7) 1)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)
    (= (command-range b1) 4)
    (= (command-count s1) 0)

    (blucher b1)
    (leader b1)
    (unit-side b1 s1)
    (at b1 h1)

    (unit-side u1 s1) (prussian u1) (at u1 h2)
    (unit-side u2 s1) (prussian u2) (at u2 h3)
    (in-range3 b1 u1) (in-range3 b1 u2)
  )
  (:goal (and
    (played c7)
    (blucher-active s1)
    (= (command-range b1) 3)
    (in-command u1) (in-command u2)
    (= (command-count s1) 2)
    (blucher-melee-ready s1)
    (= (score s1) -1)
    (= (side-inf-mp s1) 4)
    (= (side-cav-mp s1) 6)
  ))
)
