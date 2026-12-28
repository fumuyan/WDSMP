; ============================================================
; 卡牌 24（红色 / 反法同盟）「脱离接触」最小算例
; 普鲁士步兵 u1 与普鲁士侦骑 v1 同格。打出卡 85（-2 分，4/6）后：
; u1 可以按 10.2 战前撤退脱离接触。
; 预期解：play-tactical-card-24-red(c24,s1)
; ============================================================
(define (problem napoleon-card-24-break-contact-p1)
  (:domain napoleon-card-24-break-contact)
  (:objects
    s1 - side
    c24 - card
    u1 v1 - unit
    h1 h2 - hex
  )
  (:init
    (phase-combat s1)
    (in-hand c24 s1)
    (card-type c24 tactical)
    (= (inf-mp c24) 4)
    (= (cav-mp c24) 6)
    (= (vp c24) -2)
    (= (deck-count c24) 1)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)

    (unit-side u1 s1)
    (prussian u1)
    (infantry u1)
    (at u1 h1)

    (unit-side v1 s1)
    (vedette v1)
    (at v1 h1)
  )
  (:goal (and
    (played c24)
    (break-contact s1)
    (pre-battle-retreat-ok u1 s1)
    (= (score s1) -2)
    (= (side-inf-mp s1) 4)
    (= (side-cav-mp s1) 6)
  ))
)
