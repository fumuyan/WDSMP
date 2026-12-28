; ============================================================
; 卡牌 20（红色 / 反法同盟）「拿破仑休息 ★」最小算例
; 法军 s2 的拿破仑 n1。反法同盟 s1 打出卡 80（-2 分，4/6）后：
; 拿破仑指挥值 -2，战斗比列移修正停用；掷骰结果预置为 3-4 → 2 回合。
; 预期解：play-game-card-20-red(c20,s1,s2,n1)
; ============================================================
(define (problem napoleon-card-20-napoleon-rest-p1)
  (:domain napoleon-card-20-napoleon-rest)
  (:objects
    s1 s2 - side
    c20 - card
    n1 - unit
  )
  (:init
    (phase-card s1)
    (in-hand c20 s1)
    (card-type c20 game)
    (= (inf-mp c20) 4)
    (= (cav-mp c20) 6)
    (= (vp c20) -2)
    (= (deck-count c20) 1)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)
    (= (napoleon-cp-modifier s2) 0)
    ; 掷骰结果预置：3-4 → 2 回合
    (= (rest-turns s1) 2)

    (enemy-side s1 s2)
    (napoleon n1)
    (unit-side n1 s2)
  )
  (:goal (and
    (played c20)
    (napoleon-rest s1)
    (= (napoleon-cp-modifier s2) -2)
    (napoleon-combat-mod-off s2)
    (= (rest-turns s1) 2)
    (= (score s1) -2)
    (= (side-inf-mp s1) 4)
    (= (side-cav-mp s1) 6)
  ))
)
