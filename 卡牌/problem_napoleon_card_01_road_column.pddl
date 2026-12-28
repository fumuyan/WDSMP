; ============================================================
; 卡牌 01「道路纵队」最小算例
; 部队 f1 的 u1、u2 重部署到纵队格 h3、h5（中间 h4 为空一格），
; 侦骑 u3 留在距纵队 ≤5 格的 h7。
; 预期解：play-mode-card-01(c1, s1, f1)
; ============================================================
(define (problem napoleon-card-01-road-column-p1)
  (:domain napoleon-card-01-road-column)
  (:objects
    s1 - side
    c1 - card
    f1 - force
    u1 u2 u3 - unit
    h1 h2 h3 h4 h5 h6 h7 - hex
  )
  (:init
    (mode-card-step)
    (in-hand c1 s1)
    (card-type c1 mode)
    (= (inf-mp c1) 4)
    (= (cav-mp c1) 6)
    (= (vp c1) 1)
    (= (deck-count c1) 1)
    (= (mode-rank c1) 1)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)

    (force-side f1 s1)
    (force-of u1 f1) (force-of u2 f1) (force-of u3 f1)
    (vedette u3)

    (at u1 h2) (at u2 h4) (at u3 h7)

    ; 一条道路 h1—h7（双向相邻）
    (road h1) (road h2) (road h3) (road h4) (road h5) (road h6) (road h7)
    (adjacent h1 h2) (adjacent h2 h1)
    (adjacent h2 h3) (adjacent h3 h2)
    (adjacent h3 h4) (adjacent h4 h3)
    (adjacent h4 h5) (adjacent h5 h4)
    (adjacent h5 h6) (adjacent h6 h5)
    (adjacent h6 h7) (adjacent h7 h6)

    ; 7.5 预计算：纵队占用 h3、h5（h4 为空一格）；u1/u2 各占一格
    (column-hex f1 h3) (column-hex f1 h5)
    (column-assign u1 h3)
    (column-assign u2 h5)
    ; 侦骑可离开纵队 ≤5 格：h7 距 h5 两格、距 h3 四格
    (vedette-zone f1 h7)
    (column-assign u3 h7)
  )
  (:goal (and
    (column f1)
    (at u1 h3)
    (at u2 h5)
    (at u3 h7)
    (redeployed u1) (redeployed u2) (redeployed u3)
    (road-march u1)
    (road-march u2)
    (not (road-march u3))
    (= (score s1) 1)
    (= (side-inf-mp s1) 4)
    (= (side-cav-mp s1) 6)
  ))
)
