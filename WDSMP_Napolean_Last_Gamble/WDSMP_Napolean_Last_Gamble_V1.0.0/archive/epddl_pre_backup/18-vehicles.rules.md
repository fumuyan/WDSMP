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
# 18-vehicles 多方言规则源

;; 【规则】18-vehicles 领域声明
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
    (adjacent ?h1 ?h2 - hex)
    (at ?u - unit ?h - hex)
    (blocked ?e - edge)
    (bridge-edge ?h1 ?h2 - hex)
    (captured-by ?v - unit ?s - side)
    (damaged-bridge ?h1 ?h2 - hex)
    (deployed ?p - unit ?e - edge)
    (edge ?e - edge ?h1 - hex ?h2 - hex)
    (eliminated ?u - unit)
    (enemy ?s1 ?s2 - side)
    (enemy-occupied ?h - hex)
    (ezoc__vehicles ?h - hex)
    (frost)
    (off-map ?u - unit)
    (out-of-supply ?u - unit)
    (phase-command)
    (phase-command-start)
    (phase-combat)
    (phase-move)
    (phase-move-start)
    (pontoon ?u - unit)
    (pontoon-forbidden)
    (fire-pontoon-forbidden ?h - hex)
    (pontoon-bridge ?h1 ?h2 - hex)
    (pontoon-captured ?p - unit)
    (retreat-blocked ?u - unit ?to - hex)
    (retreat-pending ?u - unit)
    (river-edge ?h1 ?h2 - hex)
    (road-edge ?h1 ?h2 - hex)
    (road-hex ?h - hex)
    (road-march ?u - unit)
    (side-of ?u - unit ?s - side)
    (slope-bottom ?h - hex)
    (snow)
    (snowstorm)
    (stream-edge ?h1 ?h2 - hex)
    (train ?u - unit)
    (train-captured ?v - unit)
    (trail-edge ?h1 ?h2 - hex)
    (vehicle ?u - unit)
    (vehicle-captured ?v - unit)
    (vehicle-destroyed ?v - unit)
    (vehicle-move-blocked ?u - unit ?to - hex)
    (vehicle-resolved ?v - unit)
    (vehicle-side ?p - unit)
    (vehicle-terrain-blocked ?u - unit ?from - hex ?to - hex)
    (waiting ?u - unit)
  )

;; 【规则】18-vehicles 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:functions
    (victory-points ?s - side)
  )

;; 【规则】18-vehicles derived — 18.12：辎重车不能穿过河流（即使冻结）或溪流，除非桥/浮桥；不能过损坏桥； / 车辆不能进坡底（除非道路/小径）。
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (vehicle-terrain-blocked ?u - unit ?from - hex ?to - hex)
    (and (vehicle ?u)
         (or
           (and (slope-bottom ?to)
                (not (road-edge ?from ?to))
                (not (trail-edge ?from ?to)))
           (and (train ?u)
                (or (river-edge ?from ?to) (stream-edge ?from ?to))
                (not (bridge-edge ?from ?to))
                (not (pontoon-bridge ?from ?to)))
           (and (train ?u) (damaged-bridge ?from ?to)))))

;; 【规则】18-vehicles derived — 18.12：车辆不能与任何单位堆叠（3.3 的阶段末约束之外，移动时也禁止进入）； / 其他单位也不能进入车辆所在格。
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (vehicle-move-blocked ?u - unit ?to - hex)
    (or
      (and (vehicle ?u)
           (exists (?v - unit)
             (and (at ?v ?to) (not (= ?v ?u)))))
      (and (not (vehicle ?u))
           (exists (?v - unit)
             (and (vehicle ?v) (at ?v ?to))))))

;; 【规则】18-vehicles derived — 18.14/18.31：浮桥架设后到下一个己方回合开始前不能通过
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (pontoon-bridge ?h1 - hex ?h2 - hex)
    (exists (?p - unit ?e - edge)
      (and (deployed ?p ?e) (not (blocked ?e)) (edge ?e ?h1 ?h2))))

;; 【规则】18-vehicles action — 18.2/18.34：下一个己方指挥环节开始时，浮桥不再阻塞
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
(:action ready-pontoons
    :parameters ()
    :precondition (phase-command-start)
    :effect (forall (?e - edge) (not (blocked ?e)))
  )

;; 【规则】18-vehicles action — 18.14：每个移动阶段清一次车辆的“本阶段已检定”标记
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
(:action begin-vehicle-phase
    :parameters ()
    :precondition (phase-move-start)
    :effect (forall (?v - unit) (not (vehicle-resolved ?v)))
  )

;; 【规则】18-vehicles action — 规则 r18.3.1.1
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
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
      ; 23.13/23.15：天气或着火格禁止架设浮桥
      (not (pontoon-forbidden))
      (not (fire-pontoon-forbidden ?h1))
      (not (fire-pontoon-forbidden ?h2))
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

;; 【规则】18-vehicles action — ---------- r18.34：收起浮桥车 ---------- / 规则 r18.3.4.1
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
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

;; 【规则】18-vehicles action — 18.35：被缴获的完好浮桥可被缴获方收为浮桥车再次使用（由 pontoon-captured / 标记，后续由控制层放入缴获方可用池）。
;; 【方言】[随机] PPDDL；[数值] PDDL2.1
;; 【代码】
(:action resolve-vehicle-fate
    :parameters (?v - unit ?hv - hex ?e - combat-unit ?he - hex ?s ?es - side)
    :precondition (and
      (or (phase-move) (phase-combat))
      (vehicle ?v)
      (at ?v ?hv)
      (side-of ?v ?s)
      (at ?e ?he)
      (side-of ?e ?es)
      (enemy ?s ?es)
      (not (side-of ?e ?s))
      (adjacent ?hv ?he)
      (not (vehicle-resolved ?v))
    )
    :effect (probabilistic
      (/ 1 2)
      (and
        (not (at ?v ?hv))
        (vehicle-resolved ?v)
        (vehicle-captured ?v)
        (captured-by ?v ?es)
        (off-map ?v)
        (when (pontoon ?v) (pontoon-captured ?v))
        (when (train ?v)
          (and
            (train-captured ?v)
            (increase (victory-points ?es) 2)
            (forall (?u - combat-unit)
              (when (and (side-of ?u ?es)
                         (exists (?hu - hex)
                           (and (at ?u ?hu)
                                (or (= ?hu ?he) (adjacent ?hu ?he)))))
                (not (out-of-supply ?u)))))))
      (/ 1 2)
      (and
        (not (at ?v ?hv))
        (vehicle-resolved ?v)
        (vehicle-destroyed ?v)
        (off-map ?v)))
  )

;; 【规则】18-vehicles action — ---------- r18.14：已架设浮桥邻敌 ---------- / 若浮桥一端被己方单位占据，1-3 视为无影响；4-6 仍摧毁。
;; 【方言】[随机] PPDDL
;; 【代码】
(:action resolve-pontoon-fate
    :parameters (?p - unit ?e - edge ?h1 ?h2 ?he - hex ?en - combat-unit ?s ?es - side)
    :precondition (and
      (or (phase-move) (phase-combat))
      (deployed ?p ?e)
      (edge ?e ?h1 ?h2)
      (side-of ?p ?s)
      (at ?en ?he)
      (side-of ?en ?es)
      (enemy ?s ?es)
      (not (side-of ?en ?s))
      (or (adjacent ?h1 ?he) (adjacent ?h2 ?he))
      (not (vehicle-resolved ?p))
    )
    :effect (probabilistic
      (/ 1 2)
      (and
        (vehicle-resolved ?p)
        (when (not (or
                     (exists (?f - unit) (and (side-of ?f ?s) (at ?f ?h1)))
                     (exists (?f - unit) (and (side-of ?f ?s) (at ?f ?h2)))))
          (and
            (not (deployed ?p ?e))
            (not (blocked ?e))
            (vehicle-captured ?p)
            (captured-by ?p ?es)
            (pontoon-captured ?p)
            (off-map ?p))))
      (/ 1 2)
      (and
        (vehicle-resolved ?p)
        (not (deployed ?p ?e))
        (not (blocked ?e))
        (vehicle-destroyed ?p)
        (off-map ?p)))
  )

;; 【规则】18-vehicles action — ---------- r18.16：撤退时唯一的可用格是己方车辆格 ---------- / 车辆被摧毁（永久），撤退单位/堆叠进等待回复栏（waiting）。
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
(:action displace-vehicle-retreat
    :parameters (?u - unit ?v - unit ?h ?to - hex ?s - side)
    :precondition (and
      (retreat-pending ?u)
      (at ?u ?h)
      (adjacent ?h ?to)
      (at ?v ?to)
      (vehicle ?v)
      (side-of ?u ?s)
      (side-of ?v ?s)
      (not (retreat-blocked ?u ?to))
      (forall (?h2 - hex)
        (imply (adjacent ?h ?h2)
               (or (= ?h2 ?to) (retreat-blocked ?u ?h2))))
    )
    :effect (and
      (vehicle-destroyed ?v)
      (not (at ?v ?to))
      (off-map ?v)
      (eliminated ?u)
      (not (retreat-pending ?u))
      (waiting ?u))
  )
