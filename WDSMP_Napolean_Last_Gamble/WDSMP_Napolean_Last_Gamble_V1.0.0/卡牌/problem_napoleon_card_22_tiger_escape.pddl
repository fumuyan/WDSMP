; ============================================================
; 卡牌 22「虎口余生」最小算例
; 撤退中的含骑兵堆叠 k1，起始格 h1；h1/h2/h3 在敌方控制区，h4 不在。
; 打出卡 22（0 分，4/6）后：
;   h1(起始 ZOC)→h3(ZOC) 允许（起始 ZOC 被忽略）
;   h2(ZOC)→h3(ZOC) 不允许
;   h2(ZOC)→h4(非 ZOC) 允许
; 另外 escape-contact 允许 k1 结束撤退时保持接触。
; 预期解：play-tactical-card-22(c22,s1,k1)
; ============================================================
(define (problem napoleon-card-22-tiger-escape-p1)
  (:domain napoleon-card-22-tiger-escape)
  (:objects
    s1 - side
    c22 - card
    k1 - stack
    h1 h2 h3 h4 - hex
  )
  (:init
    (phase-combat s1)
    (in-hand c22 s1)
    (card-type c22 tactical)
    (= (inf-mp c22) 4)
    (= (cav-mp c22) 6)
    (= (vp c22) 0)
    (= (deck-count c22) 2)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)

    (stack-side k1 s1)
    (retreating k1)
    (stack-has-cavalry k1)
    (retreat-start k1 h1)

    (ezoc-hex h1)
    (ezoc-hex h2)
    (ezoc-hex h3)
    ; h4 不在敌方控制区
  )
  (:goal (and
    (played c22)
    (tiger-escape-turn s1)
    (escape-contact k1)
    (escape-move-ok k1 h1 h3 s1)
    (not (escape-move-ok k1 h2 h3 s1))
    (escape-move-ok k1 h2 h4 s1)
    (= (score s1) 0)
    (= (side-inf-mp s1) 4)
    (= (side-cav-mp s1) 6)
  ))
)
