; ============================================================
; 《拿破仑的孤注一掷》按章模块：movement（从基准 domain.pddl 重新输出）
; ============================================================
(define (domain napoleon-movement)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :disjunctive-preconditions :existential-preconditions
    :universal-preconditions :conditional-effects :equality
    :derived-predicates :probabilistic-effects :constraints
  )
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
    (adjacent ?h1 ?h2 - hex)
    (at ?u - unit ?h - hex)
    (enemy-occupied ?h - hex)
    (leader ?u - unit)
    (may-move ?u - unit)
    (moved ?u - unit)
    (phase-move)
    (road-edge ?h1 ?h2 - hex)
    (road-march ?u - unit)
    (stacked__movement ?u - unit)
    (vedette ?u - unit)
  )
  (:functions
    (mp ?u - unit)
    (terrain-cost ?u - unit ?h - hex)
  )
; ============================================================
; 《拿破仑的孤注一掷》7 移动 —— PDDL 2.1（数值流）
;
; 7 的规则：
;   r1 移动          （7.1/7.2/7.3/7.4，a = <move-one-hex> 及其变体）
;   r7.5.1.1 宣告道路行军  （7.5.1，a = <declare-road-march>）
;   r3 结束道路行军  （7.5.6，a = <end-road-march>）
; 7.52/7.53/7.54/7.55/7.57/7.58 是代价、限制与接口，不另立动作。
;
; 约定：
;   - 一格一步；一步的代价由 (terrain-cost u h) 给出（7.21/7.22，问题文件按
;     通用表填）；
;   - 道路行军沿道路每格 0.5，非道路行军沿道路每格 1（7.52）；
;   - 7.3 的最小移动用 move-minimum：第一个格代价 > 移动力时，可进入并结束；
;   - 7.4 不能进入敌方单位所在格（骑兵冲锋在 14 另算）；
;   - 7.1 的“只有接受指挥/行军命令/通过主动性检定的单位才能移动”用
;     may-move（由 6.2 派生）作为前置。
; ============================================================
  ; 规则 r7.1.1
  (:action move-one-hex
    :parameters (?u - unit ?from ?to - hex)
    :precondition (and
      (phase-move)
      (at ?u ?from)
      (adjacent ?from ?to)
      (may-move ?u)
      (not (enemy-occupied ?to))
      (not (road-edge ?from ?to))        ; 道路格走 move-road-*（7.52）
      (>= (mp ?u) (terrain-cost ?u ?to))
    )
    :effect (and
      (not (at ?u ?from))
      (at ?u ?to)
      (decrease (mp ?u) (terrain-cost ?u ?to))
      (moved ?u)
    )
  )

  ; ---------- 7.52：非道路行军单位沿道路/小径，每格 1 ----------
  ; 规则 r7.1.1
  (:action move-road-normal
    :parameters (?u - unit ?from ?to - hex)
    :precondition (and
      (phase-move)
      (at ?u ?from)
      (adjacent ?from ?to)
      (road-edge ?from ?to)
      (not (road-march ?u))
      (may-move ?u)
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

  ; ---------- 7.52：道路行军单位沿道路，每格 0.5 ----------
  ; 规则 r7.1.1
  (:action move-road-march
    :parameters (?u - unit ?from ?to - hex)
    :precondition (and
      (phase-move)
      (at ?u ?from)
      (adjacent ?from ?to)
      (road-edge ?from ?to)
      (road-march ?u)
      (may-move ?u)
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

  ; ---------- 7.3：最小移动（第一个格代价 > 移动力） ----------
  ; 规则 r7.1.1
  (:action move-minimum
    :parameters (?u - unit ?from ?to - hex)
    :precondition (and
      (phase-move)
      (at ?u ?from)
      (adjacent ?from ?to)
      (may-move ?u)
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

  ; ---------- r7.5.1.1：宣告道路行军（7.5.1） ----------
  ; 规则 r7.5.1.1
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

  ; ---------- r7.5.6.1：结束道路行军（7.5.6，花 1 MP） ----------
  ; 规则 r7.5.6.1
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

; ============================================================
; 以下不是 7 的动作，而是接口：
;
; 7.1 移动顺序：一个单位/堆叠移动完成后才能动下一个——PDDL 无“手离开”概念，
;   由问题求解顺序或额外记账（moving ?u）表达，不写成动作。
; 7.2 未用移动力作废：每阶段开始时由 (assign (mp ?u) (printed-mp ?u)) 重置。
; 7.4 不能进入敌方单位所在格；骑兵冲锋（14）是例外，走 14 的动作。
; 7.53 道路行军的第三种限制（不能进入与相邻己方道路行军单位以道路相连的格）
;   需要“相邻+道路连通”的复合前置，未在 move-road-march 里展开。
; 7.54 道路行军单位不能常规进攻/炮击/冲锋：10.x/13.x/14.x 的动作前置加
;   (not (road-march ?u))；被进攻时移除标记是那些动作的效果。
;   进入敌方控制区必须尝试驱逐（9），属 9 的前置。
; 7.55 道路行军与指挥：6.4 的“2 格内同编制已接受单位”已在 6.x 的闭包里。
; 7.57 将领/侦骑：无需标记，始终按道路移动支付消耗（1/格），且忽略限制、
;   被道路行军单位忽略——用 leader/vedette 谓词在别处处理。
; ============================================================
)
