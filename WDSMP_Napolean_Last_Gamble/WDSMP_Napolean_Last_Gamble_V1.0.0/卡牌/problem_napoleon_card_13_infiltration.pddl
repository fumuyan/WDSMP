; ============================================================
; 卡牌 13「渗透」最小算例
; v1 是侦骑，位于敌方控制区 h1；h2 也在敌方控制区，h3 不在。
; 打出卡 13（-1 分，5/7）后：v1 可穿过 ZOC，但不能从 h1 直接到 h2；
; 移动阶段开始时 v1 可自动脱离控制区。
; 预期解：play-march-card-13(c13,s1) → evade(v1,s1)
; ============================================================
(define (problem napoleon-card-13-infiltration-p1)
  (:domain napoleon-card-13-infiltration)
  (:objects
    s1 - side
    c13 - card
    v1 - unit
    h1 h2 h3 - hex
  )
  (:init
    (phase-card s1)
    (phase-move-start s1)
    (in-hand c13 s1)
    (card-type c13 march)
    (= (inf-mp c13) 5)
    (= (cav-mp c13) 7)
    (= (vp c13) -1)
    (= (deck-count c13) 2)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)

    (unit-side v1 s1)
    (vedette v1)
    (at v1 h1)
    (in-ezoc v1)

    (ezoc-hex h1 s1)
    (ezoc-hex h2 s1)
    ; h3 不在敌方控制区
  )
  (:goal (and
    (played c13)
    (infiltration-turn s1)
    (evasion-turn s1)
    (not (in-ezoc v1))
    (zoc-ignored v1)
    (can-pass-ezoc v1 s1)
    (infiltration-move-ok v1 h3 h1 s1)
    (not (infiltration-move-ok v1 h1 h2 s1))
    (= (score s1) -1)
    (= (side-inf-mp s1) 5)
    (= (side-cav-mp s1) 7)
  ))
)
