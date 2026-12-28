; ============================================================
; 卡牌 07「拿破仑皇帝」最小算例
; 拿破仑 n1 的指挥范围内有 u1..u6；卡面允许最多直接指挥 5 个。
; 目标：打出卡（-1 分），指挥 u1..u5，u6 因 5 个上限不能指挥；
; 近战修正条件（范围内两个不同格的己方单位）成立；11.4 列移关闭。
; 预期解：play-leader-card-07(c7,s1,n1) →
;         napoleon-command-unit(n1,u1,s1) ... (n1,u5,s1)
; ============================================================
(define (problem napoleon-card-07-emperor-napoleon-p1)
  (:domain napoleon-card-07-emperor-napoleon)
  (:objects
    s1 - side
    c7 - card
    n1 - unit
    u1 u2 u3 u4 u5 u6 - unit
    h1 h2 h3 h4 h5 h6 h7 - hex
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
    (= (napoleon-cp-used s1) 0)

    (napoleon n1) (leader n1) (unit-side n1 s1)
    (at n1 h1)

    (unit-side u1 s1) (unit-side u2 s1) (unit-side u3 s1)
    (unit-side u4 s1) (unit-side u5 s1) (unit-side u6 s1)
    (at u1 h2) (at u2 h3) (at u3 h4)
    (at u4 h5) (at u5 h6) (at u6 h7)

    (in-command-range n1 u1) (in-command-range n1 u2)
    (in-command-range n1 u3) (in-command-range n1 u4)
    (in-command-range n1 u5) (in-command-range n1 u6)
  )
  (:goal (and
    (napoleon-command-active s1)
    (napoleon-melee-mod s1)
    (napoleon-shift-disabled s1)
    (napoleon-melee-ready s1)
    (in-command u1) (in-command u2) (in-command u3)
    (in-command u4) (in-command u5)
    (not (in-command u6))
    (= (napoleon-cp-used s1) 5)
    (= (score s1) -1)
    (= (side-inf-mp s1) 4)
    (= (side-cav-mp s1) 6)
  ))
)
