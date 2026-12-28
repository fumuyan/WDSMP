; ============================================================
; 卡牌 12「试探」最小算例
; 侦骑 v1 在敌方控制区、与敌方堆叠 h2 相邻；h2 含轻骑兵。
; 打出卡 12 后，v1 试探并展示 h2；只要 v1 仍与 h2 相邻，h2 保持
; 正面朝上；v1 获得 8.3 的试探风险标记。
; 预期解：play-march-card-12(c12,s1) → probe-reveal(v1,h1,h2,s1,s2)
; ============================================================
(define (problem napoleon-card-12-probe-p1)
  (:domain napoleon-card-12-probe)
  (:objects
    s1 s2 - side
    c12 - card
    v1 - unit
    h1 h2 - hex
  )
  (:init
    (phase-card s1)
    (in-hand c12 s1)
    (card-type c12 march)
    (= (inf-mp c12) 4)
    (= (cav-mp c12) 6)
    (= (vp c12) 0)
    (= (deck-count c12) 3)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)

    (unit-side v1 s1)
    (vedette v1)
    (at v1 h1)
    (in-ezoc v1)

    (adjacent h1 h2)
    (enemy-stack h2 s2)
    (light-cavalry-hex h2)
  )
  (:goal (and
    (played c12)
    (revealed h2)
    (face-up h2)
    (vedette-probe-risk v1)
    (= (score s1) 0)
    (= (side-inf-mp s1) 4)
    (= (side-cav-mp s1) 6)
  ))
)
