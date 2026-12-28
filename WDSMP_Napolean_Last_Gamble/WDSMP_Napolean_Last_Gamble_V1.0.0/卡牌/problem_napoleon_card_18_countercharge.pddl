; ============================================================
; 卡牌 18「反冲锋」最小算例（Pr1 分支）
; 非当前玩家 s1 的反冲锋骑兵 k1 在 h1，与当前玩家 s2 的冲锋骑兵 g1
; （h2，起始格 h3）相邻；战斗力比 1:2。查表 d1 / o12 → Pr1：
; 当前玩家所有冲锋骑兵退回起始格，并减损 1 个单位；冲锋停止。
; 预期解：play-tactical-card-18(c18,s1) →
;         countercharge-resolve(k1,g1,g1,d1,o12,pr1,h1,h2,s1,s2)
; ============================================================
(define (problem napoleon-card-18-countercharge-p1)
  (:domain napoleon-card-18-countercharge)
  (:objects
    s1 s2 - side
    c18 - card
    k1 g1 - unit
    h1 h2 h3 - hex
  )
  (:init
    (phase-combat s1)
    (in-hand c18 s1)
    (card-type c18 tactical)
    (= (inf-mp c18) 4)
    (= (cav-mp c18) 6)
    (= (vp c18) 0)
    (= (deck-count c18) 2)
    (= (score s1) 0)
    (= (side-inf-mp s1) 0)
    (= (side-cav-mp s1) 0)

    (enemy-side s1 s2)

    (unit-side k1 s1)
    (cavalry k1)
    (at k1 h1)

    (unit-side g1 s2)
    (cavalry g1)
    (charging g1)
    (at g1 h2)
    (charging-start g1 h3)
    (adjacent h1 h2)
    (adjacent h2 h1)

    ; 战斗力比 1:2
    (counter-odds k1 g1 o12)

    ; 反冲锋战斗表（20 格）
    (counter-table d0 o11 pr2) (counter-table d0 o12 pr2) (counter-table d0 o13 pr1) (counter-table d0 o14 pr1)
    (counter-table d1 o11 pr2) (counter-table d1 o12 pr1) (counter-table d1 o13 pr1) (counter-table d1 o14 ae1)
    (counter-table d2 o11 pr1) (counter-table d2 o12 pr1) (counter-table d2 o13 ae1) (counter-table d2 o14 ae1)
    (counter-table d3 o11 pr1) (counter-table d3 o12 ae1) (counter-table d3 o13 ae1) (counter-table d3 o14 ae1)
    (counter-table d4 o11 ae1) (counter-table d4 o12 ae1) (counter-table d4 o13 ae1) (counter-table d4 o14 ae1)
    (counter-table d5 o11 ae1) (counter-table d5 o12 ae1) (counter-table d5 o13 ae1) (counter-table d5 o14 ae1)
    (counter-table d6 o11 ae1) (counter-table d6 o12 ae1) (counter-table d6 o13 ae1) (counter-table d6 o14 ae1)
  )
  (:goal (and
    (played c18)
    (countercharge-enabled s1)
    (counter-result k1 g1 pr1)
    (resolved k1 g1)
    (at g1 h3)
    (not (at g1 h2))
    (reduced g1)
    (charge-stopped s2)
    (= (score s1) 0)
    (= (side-inf-mp s1) 4)
    (= (side-cav-mp s1) 6)
  ))
)
