; ============================================================
; 卡牌 26「增援改道 ★」最小算例
; 增援 r1 原定进场格 h1。同边缘道路格 h2/h3/h4；h3 是敌方增援
; 进场格，h4 是敌方补给源格。打出卡 26（-1 分，4/6）后，r1 改道
; 到合法的 h2。
; 预期解：play-arrival-card-26(c26,s1) →
;         reroute-reinforcement(r1,h2,s1)
; ============================================================
(define (problem napoleon-card-26-reroute-reinforcement-p1)
  (:domain napoleon-card-26-reroute-reinforcement)
  (:objects
    s1 - side
    c26 - card
    r1 - unit
    h1 h2 h3 h4 - hex
  )
  (:init
    (phase-card s1)
    (in-hand c26 s1)
    (card-type c26 arrival)
    (= (inf-mp c26) 4)
    (= (cav-mp c26) 6)
    (= (vp c26) -1)
    (= (deck-count c26) 2)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)

    (reinforcement r1)
    (= (entry-hex r1) h1)

    (road-hex h2) (road-hex h3) (road-hex h4)
    (same-edge h1 h2) (same-edge h1 h3) (same-edge h1 h4)

    ; 排除格
    (enemy-rein-entry h3)
    (enemy-supply-hex h4)
  )
  (:goal (and
    (played c26)
    (reroute-active s1)
    (= (entry-hex r1) h2)
    (rerouted r1 h2)
    (= (score s1) -1)
    (= (side-inf-mp s1) 4)
    (= (side-cav-mp s1) 6)
  ))
)
