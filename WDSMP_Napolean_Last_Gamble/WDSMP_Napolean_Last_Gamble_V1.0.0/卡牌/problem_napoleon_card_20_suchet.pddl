; ============================================================
; 卡牌 20「絮歇元帅」最小算例
; 格鲁希 g1 在 h1；絮歇 n1 在场外。打出卡 20（-2 分，4/6）后：
; g1 被移除，n1 放到 h1；u1/u2 在絮歇指挥范围内，近战修正条件成立。
; 预期解：play-leader-card-20(c20,s1,g1,n1,h1)
; ============================================================
(define (problem napoleon-card-20-suchet-p1)
  (:domain napoleon-card-20-suchet)
  (:objects
    s1 - side
    c20 - card
    g1 n1 - unit
    u1 u2 - unit
    h1 h2 h3 - hex
  )
  (:init
    (phase-command s1)
    (in-hand c20 s1)
    (card-type c20 leader-card)
    (= (inf-mp c20) 4)
    (= (cav-mp c20) 6)
    (= (vp c20) -2)
    (= (deck-count c20) 1)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)

    ; 旧将领：格鲁希
    (unit-side g1 s1)
    (leader g1)
    (grouchy g1)
    (at g1 h1)

    ; 絮歇在場外
    (unit-side n1 s1)
    (leader n1)
    (suchet n1)
    (off-map n1)

    ; 絮歇指挥范围内的两个己方单位
    (unit-side u1 s1) (unit-side u2 s1)
    (at u1 h2) (at u2 h3)
    (in-command-range n1 u1)
    (in-command-range n1 u2)
  )
  (:goal (and
    (played c20)
    (suchet-turn s1)
    (off-map g1)
    (removed g1)
    (not (at g1 h1))
    (not (off-map n1))
    (at n1 h1)
    (suchet-melee-ready s1)
    (= (score s1) -2)
    (= (side-inf-mp s1) 4)
    (= (side-cav-mp s1) 6)
  ))
)
