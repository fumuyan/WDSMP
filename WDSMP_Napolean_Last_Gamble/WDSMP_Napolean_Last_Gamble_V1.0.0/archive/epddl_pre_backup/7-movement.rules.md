<!--
每段规则：
  【规则】<规则原文 / 章节号>
  【方言】<所用方言>
  【代码】<PDDL 代码>
方言标签：
  [经典] PDDL1.2/ADL        [数值] PDDL2.1/3.1        [派生] PDDL2.2
  [约束] PDDL3              [HDDL] 层次任务            [随机] PPDDL/RDDL
  [多智] MA-PDDL            [认知] EPDDL              [连续] PDDL+
-->
# 7-movement 多方言规则源

;; 【规则】7-movement 领域声明
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
(:types
    object
    side hex edge formation source path card card-type result column roll
    die-face weather-kind effect-kind division round rule force
    unit - object
    command-target - unit
    blocker - command-target
    zoc-unit - blocker
    combat-unit - zoc-unit
    infantry cavalry artillery - combat-unit
    leader - unit
    officer - leader
    commander - leader
    commander-officer - officer
    vedette - zoc-unit
    vehicle - command-target
    pontoon train - vehicle
    stack - command-target
  )
(:predicates
    (active ?s - side)
    (card-mp-active ?s - side)
    (cavalry ?u - unit)
    (leader-blocked ?u - unit ?h - hex)
    (must-stop ?u - unit)
    (vehicle-blocked ?u - unit ?h - hex)
    (vehicle-move-blocked ?u - unit ?to - hex)
    (vehicle-terrain-blocked ?u - unit ?from - hex ?to - hex)
    (adjacent ?h1 ?h2 - hex)
    (at ?u - unit ?h - hex)
    (enemy-occupied ?h - hex)
    (leader ?u - unit)
    (light-cavalry ?u - unit)
    (march-order ?u - unit)
    (march-step-allowed ?u - unit ?from - hex ?to - hex)
    (may-move ?u - unit)
    (night)
    (night-move-allowed ?u - unit)
    (moved ?u - unit)
    (phase-move)
    (road-edge ?h1 ?h2 - hex)
    (road-march ?u - unit)
    (side-of ?u - unit ?s - side)
    (stacked__movement ?u - unit)
    (trail-edge ?h1 ?h2 - hex)
    (phase-move-start)
    (vedette ?u - unit)
    (infantry ?u - unit)
  )

;; 【规则】7-movement 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:functions
    (side-cav-mp ?s - side)
    (side-inf-mp ?s - side)
    (march-speed ?u - unit)
    (mp ?u - unit)
    (terrain-cost ?u - unit ?h - hex)
    (printed-mp ?u - unit)
  )

;; 【规则】7-movement action — may-move（由 6.2 派生）作为前置。 / 7.2：阶段开始时移动力重置为印刷值、moved 清零（未用移动力作废）
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:action begin-move-phase
    :parameters ()
    :precondition (phase-move-start)
    :effect (and
      (not (phase-move-start))
      (forall (?u - unit) (assign (mp ?u) (printed-mp ?u)))
      ; 24.4/24.41：卡牌移动力覆盖印刷值；将领、侦骑、乘骑侦察兵除外；
      ; 轻骑兵在卡牌骑兵移动力上再 +1；夜间由 20.41 的夜间移动力接管。
      (forall (?u - unit ?s - side)
        (when (and (card-mp-active ?s) (side-of ?u ?s) (active ?s)
                   (not (night)) (not (leader ?u)) (not (vedette ?u))
                   (infantry ?u))
          (assign (mp ?u) (side-inf-mp ?s))))
      (forall (?u - unit ?s - side)
        (when (and (card-mp-active ?s) (side-of ?u ?s) (active ?s)
                   (not (night)) (not (leader ?u)) (not (vedette ?u))
                   (cavalry ?u) (light-cavalry ?u))
          (assign (mp ?u) (+ (side-cav-mp ?s) 1))))
      (forall (?u - unit ?s - side)
        (when (and (card-mp-active ?s) (side-of ?u ?s) (active ?s)
                   (not (night)) (not (leader ?u)) (not (vedette ?u))
                   (cavalry ?u) (not (light-cavalry ?u)))
          (assign (mp ?u) (side-cav-mp ?s))))
      ; 20.22：行军命令下按最慢单位速度；问题数据给出每单位/部队的行军速度
      (forall (?u - unit)
        (when (march-order ?u)
          (assign (mp ?u) (march-speed ?u))))
      (forall (?u - unit) (not (moved ?u)))
    )
  )

;; 【规则】7-movement action — 规则 r7.1.1
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:action move-one-hex
    :parameters (?u - unit ?from ?to - hex)
    :precondition (and
      (phase-move)
      (at ?u ?from)
      (not (must-stop ?u))
      (not (leader-blocked ?u ?to))
      (not (vehicle-blocked ?u ?to))
      (not (vehicle-move-blocked ?u ?to))
      (not (vehicle-terrain-blocked ?u ?from ?to))
      (adjacent ?from ?to)
      (may-move ?u)
      (night-move-allowed ?u)
      (march-step-allowed ?u ?from ?to)
      (not (enemy-occupied ?to))
      (not (road-edge ?from ?to))        ; 道路格走 move-road-*（7.52）
      (not (trail-edge ?from ?to))
      (>= (mp ?u) (terrain-cost ?u ?to))
    )
    :effect (and
      (not (at ?u ?from))
      (at ?u ?to)
      (decrease (mp ?u) (terrain-cost ?u ?to))
      (moved ?u)
    )
  )

;; 【规则】7-movement action — ---------- 7.52：非道路行军单位沿道路/小径，每格 1 ---------- / 规则 r7.1.1
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:action move-road-normal
    :parameters (?u - unit ?from ?to - hex)
    :precondition (and
      (phase-move)
      (at ?u ?from)
      (not (must-stop ?u))
      (not (leader-blocked ?u ?to))
      (not (vehicle-blocked ?u ?to))
      (not (vehicle-move-blocked ?u ?to))
      (not (vehicle-terrain-blocked ?u ?from ?to))
      (adjacent ?from ?to)
      (or (road-edge ?from ?to) (trail-edge ?from ?to))
      (not (road-march ?u))
      (may-move ?u)
      (night-move-allowed ?u)
      (march-step-allowed ?u ?from ?to)
      (not (enemy-occupied ?to))
      (>= (mp ?u) 1)
    )
    :effect (and
      (not (at ?u ?from))
      (at ?u ?to)
      (decrease (mp ?u) 1)
      (moved ?u)
    )
  )

;; 【规则】7-movement action — ---------- 7.52：道路行军单位沿道路，每格 0.5 ---------- / 规则 r7.1.1
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:action move-road-march
    :parameters (?u - unit ?from ?to - hex)
    :precondition (and
      (phase-move)
      (at ?u ?from)
      (not (must-stop ?u))
      (not (leader-blocked ?u ?to))
      (not (vehicle-blocked ?u ?to))
      (not (vehicle-move-blocked ?u ?to))
      (not (vehicle-terrain-blocked ?u ?from ?to))
      (adjacent ?from ?to)
      (road-edge ?from ?to)
      (road-march ?u)
      (may-move ?u)
      (night-move-allowed ?u)
      (march-step-allowed ?u ?from ?to)
      (not (enemy-occupied ?to))
      (not (stacked__movement ?u))                 ; 7.53：不能堆叠或作为堆叠移动
      (not (exists (?v - unit)           ; 7.53：不能穿过其他道路行军单位
             (and (at ?v ?to) (road-march ?v))))
      (>= (mp ?u) 0.5)
    )
    :effect (and
      (not (at ?u ?from))
      (at ?u ?to)
      (decrease (mp ?u) 0.5)
      (moved ?u)
    )
  )

;; 【规则】7-movement action — ---------- 7.3：最小移动（第一个格代价 > 移动力） ---------- / 规则 r7.1.1
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:action move-minimum
    :parameters (?u - unit ?from ?to - hex)
    :precondition (and
      (phase-move)
      (at ?u ?from)
      (not (must-stop ?u))
      (not (leader-blocked ?u ?to))
      (not (vehicle-blocked ?u ?to))
      (not (vehicle-move-blocked ?u ?to))
      (not (vehicle-terrain-blocked ?u ?from ?to))
      (adjacent ?from ?to)
      (may-move ?u)
      (night-move-allowed ?u)
      (march-step-allowed ?u ?from ?to)
      (not (enemy-occupied ?to))
      (not (moved ?u))                   ; 必须是本阶段的第一次移动
      (> (terrain-cost ?u ?to) (mp ?u))
    )
    :effect (and
      (not (at ?u ?from))
      (at ?u ?to)
      (assign (mp ?u) 0)
      (moved ?u)
    )
  )

;; 【规则】7-movement action — ---------- r7.5.1.1：宣告道路行军（7.5.1） ---------- / 规则 r7.5.1.1
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
(:action declare-road-march
    :parameters (?u - unit ?h - hex)
    :precondition (and
      (phase-move)
      (at ?u ?h)
      (may-move ?u)
      (not (road-march ?u))
      (not (leader ?u))                  ; 7.57：将领与侦骑无需标记
      (not (vedette ?u))
      (exists (?h2 - hex) (road-edge ?h ?h2))
    )
    :effect (and (road-march ?u))
  )

;; 【规则】7-movement action — ---------- r7.5.6.1：结束道路行军（7.5.6，花 1 MP） ---------- / 规则 r7.5.6.1
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:action end-road-march
    :parameters (?u - unit)
    :precondition (and
      (phase-move)
      (road-march ?u)
      (>= (mp ?u) 1)
    )
    :effect (and
      (not (road-march ?u))
      (decrease (mp ?u) 1)
    )
  )
