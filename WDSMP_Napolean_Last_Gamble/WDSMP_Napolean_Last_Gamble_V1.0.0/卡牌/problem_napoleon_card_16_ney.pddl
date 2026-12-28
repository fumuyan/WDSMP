; ============================================================
; 卡牌 16「奈伊元帅」最小算例
; 奈伊 n1 在 h1；u1 与奈伊同格，u2 与奈伊相邻，u3 远离。
; 打出卡 16（-1 分，3/4）后：奈伊指挥范围降到 2；法军选择进攻
; 修正 +1；u1/u2 获得进攻修正资格，u3 没有；奈伊被俘判定 +1。
; 预期解：play-leader-card-16(c16,s1,n1) → ney-mod-plus(s1)
; ============================================================
(define (problem napoleon-card-16-ney-p1)
  (:domain napoleon-card-16-ney)
  (:objects
    s1 - side
    c16 - card
    n1 - unit
    u1 u2 u3 - unit
    h1 h2 h3 - hex
  )
  (:init
    (phase-command s1)
    (in-hand c16 s1)
    (card-type c16 leader-card)
    (= (inf-mp c16) 3)
    (= (cav-mp c16) 4)
    (= (vp c16) -1)
    (= (deck-count c16) 1)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)
    (= (command-range n1) 4)
    (= (ney-attack-mod s1) 0)

    (ney n1) (leader n1) (unit-side n1 s1)
    (at n1 h1)

    (unit-side u1 s1) (unit-side u2 s1) (unit-side u3 s1)
    (at u1 h1)
    (at u2 h2)
    (at u3 h3)
    (adjacent h1 h2)
    (adjacent h2 h1)
  )
  (:goal (and
    (played c16)
    (ney-turn s1)
    (ney-capture-plus s1)
    (= (command-range n1) 2)
    (= (ney-attack-mod s1) 1)
    (ney-attack-bonus u1 s1)
    (ney-attack-bonus u2 s1)
    (not (ney-attack-bonus u3 s1))
    (= (score s1) -1)
    (= (side-inf-mp s1) 3)
    (= (side-cav-mp s1) 4)
  ))
)
