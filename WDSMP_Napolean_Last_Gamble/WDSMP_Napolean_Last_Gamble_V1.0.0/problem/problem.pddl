; ============================================================
; 《拿破仑的孤注一掷》规则 3.0–24.0 合并问题（problem.pddl）
;
; 一个小型演示局面：法军（french）与反法同盟（allies）在 h0–h3 四格上；
; 法军有将领 l1、军官 o1、战斗单位 cu1、骑兵 cav1、炮兵 art1、侦骑 ved1、
; 车辆 veh1；同盟军有 cu2。
;
; 目标：把 cu1 从 h0 移动到 h1，同时 o1 保持接受指挥。
; 可走：move-one-hex（cu1 h0 -> h1）；may-move 由 6.2 的
; “o1 接受指挥 + 同编制 + 3 格内”派生。
; ============================================================
(define (problem napoleon-demo)
  (:domain napoleon-merged)
  (:objects
    french allies - side
    h0 h1 h2 h3 - hex
    l1 - leader
    o1 - officer
    cu1 cu2 - combat-unit
    cav1 - cavalry
    art1 - artillery
    ved1 - vedette
    veh1 - vehicle
    f1 - formation
    w-good - weather-kind
    c1 - column
    r1 - result
  )
  (:init
    ; ---- 移动环节 ----
    (phase-move)

    ; ---- 双方 ----
    (active french)
    (active allies)
    (enemy french allies)
    (enemy allies french)

    ; ---- 位置 ----
    (side-of l1 french)
    (side-of o1 french)
    (side-of cu1 french)
    (side-of cav1 french)
    (side-of art1 french)
    (side-of ved1 french)
    (side-of veh1 french)
    (side-of cu2 allies)
    (at l1 h0)
    (at o1 h0)
    (at cu1 h0)
    (at cav1 h2)
    (at art1 h2)
    (at ved1 h3)
    (at veh1 h3)
    (at cu2 h3)

    ; ---- 地图 ----
    (adjacent h0 h1) (adjacent h1 h0)
    (adjacent h1 h2) (adjacent h2 h1)
    (adjacent h2 h3) (adjacent h3 h2)
    (road-edge h1 h2) (road-edge h2 h1)
    (empty h1)

    ; ---- 6.x 指挥 ----
    (leader l1)
    (officer o1)
    (in-command o1)
    (same-org cu1 o1)
    (in-range3 o1 cu1)
    (in-range4 l1 o1)
    (in-range4 l1 cu1)

    ; ---- 数值 ----
    (= (mp cu1) 4)
    (= (mp cav1) 5)
    (= (mp art1) 3)
    (= (av cu1) 4)
    (= (av cav1) 4)
    (= (av art1) 3)
    (= (av o1) 3)
    (= (av l1) 3)
    (= (strength cu1) 4)
    (= (strength cav1) 4)
    (= (strength art1) 3)
    (= (cp l1) 3)
    (= (command-value l1) 3)
    (= (command-range l1) 4)
    (= (terrain-cost cu1 h1) 1)
    (= (terrain-cost cu1 h2) 1)
    (= (move-cost h3) 1)
    (= (attack-strength cu1) 4)
    (= (defense-strength h1 french) 2)
    (= (expelled-count cu2) 0)

    ; ---- 17.x 补给 ----
    (auto-supply l1)
    (auto-supply o1)
    (auto-supply cu1)
    (in-supply cu1 french)

    ; ---- 23.x 天气 ----
    (weather w-good)
    (weather-effect w-good los-adj)
  )
  (:goal (and
    (at cu1 h1)
    (in-command o1)
  ))
)
