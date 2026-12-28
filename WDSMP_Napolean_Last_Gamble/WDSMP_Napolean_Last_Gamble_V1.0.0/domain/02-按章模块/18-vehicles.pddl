; ============================================================
; 《拿破仑的孤注一掷》按章模块：vehicles（从基准 domain.pddl 重新输出）
; ============================================================
(define (domain napoleon-vehicles)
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
    (at ?u - unit ?h - hex)
    (blocked ?e - edge)
    (deployed ?p - unit ?e - edge)
    (edge ?e - edge ?h1 - hex ?h2 - hex)
    (enemy-occupied ?h - hex)
    (ezoc__vehicles ?h - hex)
    (frost)
    (phase-command)
    (phase-move)
    (pontoon ?u - unit)
    (road-hex ?h - hex)
    (road-march ?u - unit)
    (slope-bottom ?h - hex)
    (snow)
    (snowstorm)
    (vehicle-side ?p - unit)
  )
  (:functions
  )
; ============================================================
; 《拿破仑的孤注一掷》18 辎重车与浮桥车 —— PDDL 2.1
;
; 18 有两条动作型规则：
;   r18.31 架设浮桥（a = <deploy-pontoon>，移动环节，不花 MP）
;   r18.34 收起浮桥车（a = <restore-pontoon>，指挥环节）
; 其余是约束与修正：
;   18.11/18.12 车辆移动（MP 4、骑兵消耗、不能进坡底/不能堆叠/不能进 EZOC、
;     辎重车不能过河或溪流，除非桥/浮桥）；
;   18.13/18.14/18.15 车辆无战斗力、无控制区，邻敌即被缴获/摧毁（掷骰）；
;   18.16 不能移开车辆；18.17 辎重车属于编制；
;   18.2 辎重车补给（18.21–18.23）；
;   18.32 架设限制；18.33 过浮桥消耗；18.35 缴获浮桥。
;
; ============================================================
  ; 规则 r18.3.1.1
  (:action deploy-pontoon
    :parameters (?p - unit ?h1 ?h2 - hex ?e - edge)
    :precondition (and
      (phase-move)
      (pontoon ?p)
      (at ?p ?h1)
      (vehicle-side ?p)
      (edge ?e ?h1 ?h2)
      ; 18.32：不能延伸进敌方所在格（但可架进敌方控制区）
      (not (enemy-occupied ?h1))
      (not (enemy-occupied ?h2))
      ; 18.32：任一端不能在坡底格，除非该格有道路或小径
      (or (not (slope-bottom ?h1)) (road-hex ?h1))
      (or (not (slope-bottom ?h2)) (road-hex ?h2))
      ; 18.32：不能在雪暴、霜冻或下雪天气架设
      (not (snowstorm))
      (not (frost))
      (not (snow))
      ; 18.32：浮桥车不能带道路行军标记
      (not (road-march ?p))
    )
    :effect (and
      (not (at ?p ?h1))
      (not (vehicle-side ?p))
      (deployed ?p ?e)
      (blocked ?e)               ; 架设后到下一己方回合开始前不能通过
    )
  )

  ; ---------- r18.34：收起浮桥车 ----------
  ; 规则 r18.3.4.1
  (:action restore-pontoon
    :parameters (?p - unit ?e - edge ?h - hex ?h2 - hex)
    :precondition (and
      (phase-command)
      (deployed ?p ?e)
      (edge ?e ?h ?h2)
      ; 18.34：若一端在敌方控制区，放到另一端
      (not (ezoc__vehicles ?h))
    )
    :effect (and
      (not (deployed ?p ?e))
      (not (blocked ?e))
      (at ?p ?h)
      (vehicle-side ?p)
    )
  )

; ============================================================
; 接口与边界：
;   18.11 车辆移动：MP 4、骑兵消耗、可道路行军；泥泞/雷暴/雪暴回合全地形
;     消耗加倍——7 的接口。
;   18.12 车辆移动限制：不能进坡底（除道路/小径）、不能堆叠、不能进敌方
;     控制区、辎重车不能过河/溪流（除非桥/浮桥）、不能过损坏桥梁——7
;     的车辆版 move 前置。
;   18.13/18.14：车辆无战斗力、无控制区；与敌方战斗单位相邻时掷骰：
;     1-3 缴获（浮桥车 18.35、辎重车 18.23）、4-6 摧毁；架设浮桥一端被己方
;   18.15 被摧毁车辆移出游戏（永久消灭栏），不能重组。
;   18.16 不能移开车辆；若车辆所在格是己方单位唯一撤退格，车辆被摧毁，
;     撤退单位/堆叠消灭（等待回复栏）。
;   18.17 辎重车属于算子所印编制；浮桥车不属于任何编制。
;   18.21 辎重车补给：为本编制所有单位以及另一个编制的一个堆叠提供补给；
;     无专用辎重车的单位可追溯到任意辎重车，每个堆叠需要不同辎重车——
;     17 的接口（train-of / 分配约束）。
;   18.22 丢失辎重：该编制只有一个堆叠能追溯补给到另一辆辎重车。
;   18.23 缴获辎重：缴获方 +2 VP；若断补单位缴获敌方辎重车，缴获方及与
;     辎重车相邻的所有单位移除断补标记。
;   18.32 架设限制已写；18.33 过浮桥消耗（溪流 +1、河流 +2、已有桥/浮桥 +0）
;     是 7 的代价修正；18.35 缴获完好浮桥可收为浮桥车再次使用。
; ============================================================
)
