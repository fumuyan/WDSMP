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
;; 规则主干：域声明：本章类型、常量与谓词。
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
;; 规则主干：数值声明：本章使用的数值函数。
(:functions
    (victory-points ?s - side)
  )

;; 【规则】18-vehicles derived — 18.12：辎重车不能穿过河流（即使冻结）或溪流，除非桥/浮桥；不能过损坏桥； / 车辆不能进坡底（除非道路/小径）。
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：18.12：辎重车不能穿过河流（即使冻结）或溪流，除非桥/浮桥；不能过损坏桥；车辆不能进坡底（除非道路/小径）。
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
;; 规则主干：18.12：车辆不能与任何单位堆叠（3.3 的阶段末约束之外，移动时也禁止进入）；其他单位也不能进入车辆所在格。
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
;; 规则主干：18.14/18.31：浮桥架设后到下一个己方回合开始前不能通过
(:derived (pontoon-bridge ?h1 - hex ?h2 - hex)
    (exists (?p - unit ?e - edge)
      (and (deployed ?p ?e) (not (blocked ?e)) (edge ?e ?h1 ?h2))))

;; 【规则】18-vehicles action — 18.2/18.34：下一个己方指挥环节开始时，浮桥不再阻塞
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 规则主干：18.2/18.34：下一个己方指挥环节开始时，浮桥不再阻塞
(:action ready-pontoons
    :parameters ()
    :precondition (phase-command-start)
    :effect (forall (?e - edge) (not (blocked ?e)))
  )

;; 【规则】18-vehicles action — 18.14：每个移动阶段清一次车辆的“本阶段已检定”标记
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 规则主干：18.14：每个移动阶段清一次车辆的“本阶段已检定”标记
(:action begin-vehicle-phase
    :parameters ()
    :precondition (phase-move-start)
    :effect (forall (?v - unit) (not (vehicle-resolved ?v)))
  )

;; 【规则】18-vehicles action — 规则 r18.3.1.1
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 规则主干：18.3.1.1 架设浮桥：浮桥车满足河格、天气与道路条件时架桥，架设后该边暂时封锁。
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
;; 规则主干：r18.34：收起浮桥车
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
;; 规则主干：18.35：被缴获的完好浮桥可被缴获方收为浮桥车再次使用（由 pontoon-captured；标记，后续由控制层放入缴获方可用池）。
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
;; 规则主干：r18.14：已架设浮桥邻敌；若浮桥一端被己方单位占据，1-3 视为无影响；4-6 仍摧毁。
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
;; 规则主干：r18.16：撤退时唯一的可用格是己方车辆格；车辆被摧毁（永久），撤退单位/堆叠进等待回复栏（waiting）。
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

;; 【规则】18-vehicles 认知层 — 车辆/浮桥状态的观察与公告
;; 【方言】[认知] E-PDDL
;; 【代码】
;; 规则主干：车辆/浮桥状态的观察与公告
; ============================================================
; E-PDDL 认知层（Fabiano et al. 2021, arXiv:2107.08739；本工程 profile）
; requirements: :strips :negative-preconditions :typing :conditional-effects :mep
;   （requirements 由 epddl 轨道合成；本块不写 :requirements/:types/:predicates 声明）
; Agent: agent 为 E-PDDL 内建对象类型；agent 常量 red/blue 由问题实例 (:agent red blue) 给出。
; 模态: [?i]φ = agent ?i 知道 φ（只冻结个体知识算子；共同知识本轮不作必需项）。
; 观察层语义:
;   - [经典]/[数值]/[派生] 块中未写 :act_type 的动作在 epddl 轨道默认 ontic + public；
;   - sensing: 仅执行者 fully observant（私有地获得 effect 中的结果）；正在观察的
;     他人 (looking ?j) 为 partial observer（知道动作发生、不知道结果）；
;   - announcement: 执行者把已知命题公开，观察者据此更新知识；
;   - (looking ?i - agent) 是 E-PDDL 注意力谓词，按契约 §3 D09 的观察者公式使用。
; 本章内容:
;   - deployed / pontoon-captured / vehicle-captured / vehicle-destroyed 是状态事实；
;     本块用 sensing 观察浮桥/车辆的缴获状态，用 announcement 公告浮桥架设。
;   - 18.14 已架设浮桥邻敌的即时掷骰由控制层触发（NOTICE §2.7 标记），
;     掷骰结果本身是随机结果（NOTICE §2.8 标记）。
;   - 18.21 辎重车对另一编制堆叠的补给分配需要动态堆叠集合（NOTICE §2.2 标记）。
;   - 18.33 过浮桥 +1/+2 需要取整（NOTICE §2.3）、条件化边代价（NOTICE §2.4）、
;     桥/浮桥路径代价（NOTICE §2.5）。
; 悬置（NOTICE §1，保守解释，不写 [不可落域]）:
;   - §1.9 17.41/18.21 辎重车分配：按问题数据 train-serves 指认，缺少分配优先级；
;   - §1.12 18.16“唯一可用格”是否按 12.31 的完整 retreat-blocked 判定未展开；
;   - §1.13 24.4/24.39 车辆是否随卡牌移动力移动未单列；保守解释：车辆仍用印刷移动力。
;; 【不可落域】18.14 :: 已架设浮桥邻敌时的即时掷骰/自动触发由控制层阶段信号驱动，E-PDDL 没有自动事件引擎 :: NOTICE 2.7
;; 【不可落域】18.14 :: 浮桥邻敌的掷骰（1–3/4–6 结果）是随机结果，E-PDDL 没有概率效果 :: NOTICE 2.8
;; 【不可落域】18.21 :: 辎重车/浮桥车补给另一编制的堆叠需要动态堆叠集合与聚合，E-PDDL 固定对象模型无法表达 :: NOTICE 2.2
;; 【不可落域】18.33 :: 过浮桥的 +1/+2 需要取整，E-PDDL 数值语言没有 floor/ceil 与派生数值函数 :: NOTICE 2.3
;; 【不可落域】18.33 :: 过桥/浮桥的通行代价随边、单位类型与是否存在既有桥/浮桥而变，数值效果缺少通用条件选择 :: NOTICE 2.4
;; 【不可落域】18.33 :: 桥/浮桥路径代价与可达性需要图搜索/最短路，派生谓词不能递归且没有内建路径搜索 :: NOTICE 2.5
(:action announce-pontoon-deployed
  :act_type announcement
  :parameters (?i - agent ?p - unit ?e - edge)
  :precondition (and
    (deployed ?p ?e)
    ([?i] (deployed ?p ?e)))
  :effect (deployed ?p ?e)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action sense-pontoon-captured
  :act_type sensing
  :parameters (?i - agent ?p - unit)
  :precondition (and
    (pontoon ?p)
    (phase-move)
    ([?i] (phase-move)))
  :effect (pontoon-captured ?p)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action sense-vehicle-captured
  :act_type sensing
  :parameters (?i - agent ?v - unit)
  :precondition (and
    (vehicle ?v)
    (phase-move)
    ([?i] (phase-move)))
  :effect (vehicle-captured ?v)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
; ============================================================

;; 【规则】r18.3.1.1 架设浮桥与 r18.3.4.1 收起浮桥（红蓝双方 agent 版）；18.14/18.35 概率为 NOTICE 天花板
;; 【方言】[多智] MA-PDDL
;; 【代码】
;; 规则主干：r18.3.1.1 架设浮桥与 r18.3.4.1 收起浮桥（红蓝双方 agent 版）；18.14/18.35 概率为 NOTICE 天花板
; MA-PDDL 确定性档（含 :numeric-fluents）。[经典] deploy-pontoon / restore-pontoon 为
; agent-neutral 共享动作；下面给出红/蓝双方 agent 版。18.14/18.35 的车辆命运判定是概率效果。
; NOTICE §1.12 悬置：18.16 唯一可用格的完整判定范围未定（沿用 retreat-blocked 近似）。
(:agents red blue)

(:action deploy-pontoon-red
  :agent red
  :parameters (?p - unit ?h1 ?h2 - hex ?e - edge)
  :precondition (and
    (phase-move)
    (pontoon ?p)
    (at ?p ?h1)
    (vehicle-side ?p)
    (edge ?e ?h1 ?h2)
    (not (enemy-occupied ?h1))
    (not (enemy-occupied ?h2))
    (or (not (slope-bottom ?h1)) (road-hex ?h1))
    (or (not (slope-bottom ?h2)) (road-hex ?h2))
    (not (snowstorm))
    (not (frost))
    (not (snow))
    (not (pontoon-forbidden))
    (not (fire-pontoon-forbidden ?h1))
    (not (fire-pontoon-forbidden ?h2))
    (not (road-march ?p))
  )
  :effect (and
    (not (at ?p ?h1))
    (not (vehicle-side ?p))
    (deployed ?p ?e)
    (blocked ?e)
  )
)

(:action deploy-pontoon-blue
  :agent blue
  :parameters (?p - unit ?h1 ?h2 - hex ?e - edge)
  :precondition (and
    (phase-move)
    (pontoon ?p)
    (at ?p ?h1)
    (vehicle-side ?p)
    (edge ?e ?h1 ?h2)
    (not (enemy-occupied ?h1))
    (not (enemy-occupied ?h2))
    (or (not (slope-bottom ?h1)) (road-hex ?h1))
    (or (not (slope-bottom ?h2)) (road-hex ?h2))
    (not (snowstorm))
    (not (frost))
    (not (snow))
    (not (pontoon-forbidden))
    (not (fire-pontoon-forbidden ?h1))
    (not (fire-pontoon-forbidden ?h2))
    (not (road-march ?p))
  )
  :effect (and
    (not (at ?p ?h1))
    (not (vehicle-side ?p))
    (deployed ?p ?e)
    (blocked ?e)
  )
)

(:action restore-pontoon-red
  :agent red
  :parameters (?p - unit ?e - edge ?h - hex ?h2 - hex)
  :precondition (and
    (phase-command)
    (deployed ?p ?e)
    (edge ?e ?h ?h2)
    (not (ezoc__vehicles ?h))
  )
  :effect (and
    (not (deployed ?p ?e))
    (not (blocked ?e))
    (at ?p ?h)
    (vehicle-side ?p)
  )
)

(:action restore-pontoon-blue
  :agent blue
  :parameters (?p - unit ?e - edge ?h - hex ?h2 - hex)
  :precondition (and
    (phase-command)
    (deployed ?p ?e)
    (edge ?e ?h ?h2)
    (not (ezoc__vehicles ?h))
  )
  :effect (and
    (not (deployed ?p ?e))
    (not (blocked ?e))
    (at ?p ?h)
    (vehicle-side ?p)
  )
)

;; 【不可落域】18.14 :: 邻敌即时缴获/摧毁（1/2 概率分支）为概率效果，MA-PDDL 确定性档不能表达 :: NOTICE 2.8
;; 【不可落域】18.35 :: 被缴获的完好浮桥/车辆的命运判定同样为概率效果 :: NOTICE 2.8
;; 【不可落域】18.33 :: 过浮桥 +1/+2 是条件化边相关的数值代价，MA-PDDL 数值效果无条件 if-then-else，只能按动作变体/问题数据近似 :: NOTICE 2.4
;; 【不可落域】18.14 :: 车辆邻敌的即时检定时点由控制层在移动/战斗阶段触发，MA-PDDL 无事件引擎 :: NOTICE 2.7

;; 【规则】18.35 车辆处置互斥：缴获与摧毁不可同时成立，二者都使车辆离图；被缴获的浮桥必是已被缴获的车辆。
;; 【方言】[约束] PDDL3
;; 【代码】
;; 规则主干：18.35 车辆处置互斥：缴获与摧毁不可同时成立，二者都使车辆离图；被缴获的浮桥必是已被缴获的车辆。
(:constraints
  (and
    (always (forall (?v - unit)
      (not (and (vehicle-captured ?v) (vehicle-destroyed ?v)))))
    (always (forall (?v - unit)
      (imply (vehicle-captured ?v) (off-map ?v))))
    (always (forall (?v - unit)
      (imply (vehicle-destroyed ?v) (off-map ?v))))
    (always (forall (?p - unit)
      (imply (pontoon-captured ?p) (vehicle-captured ?p))))))


;; 【规则】18.31/18.34 下一个己方指挥环节开始时浮桥不再阻塞：PDDL+ 事件消费 phase-command-start 并把所有 blocked 边复位。
;; 【方言】[连续] PDDL+
;; 【代码】
;; 规则主干：18.31/18.34 下一个己方指挥环节开始时浮桥不再阻塞：PDDL+ 事件消费 phase-command-start 并把所有 blocked 边复位。
(:event release-pontoons
    :parameters ()
    :precondition (phase-command-start)
    :effect (and
      (not (phase-command-start))
      (forall (?e - edge) (not (blocked ?e))))
  )


;; 【规则】18-vehicles 行动层 HTN（HDDL 1.0）：浮桥架设/收起、车辆与浮桥命运、撤退弃车
;; 【方言】[HDDL] 层次任务
;; 【代码】
;; 规则主干：18-vehicles 行动层 HTN（HDDL 1.0）：浮桥架设/收起、车辆与浮桥命运、撤退弃车
; ------------------------------------------------------------
; 18-vehicles — HDDL 1.0（:typing :hierarchy :negative-preconditions）
; 输入谓词（问题数据/控制层预计算）：can-deploy-pontoon、can-restore-pontoon、
;   can-displace-retreat、fate-phase、fate-captured、fate-destroyed、captured-by。
; 18.14/18.35 的 1/2 分支由控制层随机源判定后以 fate 输入谓词 输入谓词选择。
; NOTICE §1.12 悬置：18.16/12.32/12.33 唯一撤退格与过桥掷骰口径未定，本域用
;   can-displace-retreat 输入谓词保守表示。
; ------------------------------------------------------------
(define (domain napoleon-vehicles-hddl)
  (:requirements :typing :hierarchy :negative-preconditions)
  (:types
    hex side edge - object
    unit - object
  )
  (:predicates
    (phase-command-start)
    (phase-command)
    (phase-move-start)
    (phase-move)
    (phase-combat)
    (fate-phase)
    (at ?u - unit ?h - hex)
    (adjacent ?h1 ?h2 - hex)
    (side-of ?u - unit ?s - side)
    (vehicle ?v - unit)
    (pontoon ?v - unit)
    (edge ?e - edge ?h1 - hex ?h2 - hex)
    (deployed ?p - unit ?e - edge)
    (blocked ?e - edge)
    (vehicle-side ?p - unit)
    (enemy-occupied ?h - hex)
    (vehicle-resolved ?v - unit)
    (can-deploy-pontoon ?p - unit ?e - edge ?h1 - hex ?h2 - hex)
    (can-restore-pontoon ?p - unit ?e - edge ?h - hex)
    (can-displace-retreat ?u - unit ?h - hex ?to - hex)
    (fate-captured ?v - unit)
    (fate-destroyed ?v - unit)
    (captured-by ?v - unit ?s - side)
    (vehicle-captured ?v - unit)
    (vehicle-destroyed ?v - unit)
    (pontoon-captured ?p - unit)
    (off-map ?u - unit)
    (retreat-pending ?u - unit)
    (eliminated ?u - unit)
    (waiting ?u - unit)
    (same-side ?u1 - unit ?u2 - unit)
    (road-march ?u - unit)
  )
  ;; 【不可落域】18.14 :: HDDL 无概率效果，已架设浮桥邻敌的 1–3 无影响与 4–6 摧毁由控制层随机源判定后以 fate 输入谓词 提供 :: NOTICE 2.8
  ;; 【不可落域】18.35 :: HDDL 无概率效果，车辆被缴获或被摧毁的 1/2 分支由控制层随机源判定后以 fate 输入谓词 提供 :: NOTICE 2.8
  (:tasks
    (pontoon-deploy-task ?p - unit ?h1 ?h2 - hex ?e - edge)
    (pontoon-restore-task ?p - unit ?e - edge ?h ?h2 - hex)
    (vehicle-fate-task ?v - unit ?hv - hex ?es - side)
    (pontoon-fate-task ?p - unit ?e - edge ?es - side)
    (vehicle-phase-reset ?v - unit)
    (pontoon-ready-task ?e - edge)
    (vehicle-retreat-displace ?u - unit ?v - unit ?h ?to - hex)
    (vehicle-command-phase ?p - unit ?e - edge ?h ?h2 - hex)
  )
  (:action ready-pontoon
    :parameters (?e - edge)
    :precondition (and (phase-command-start))
    :effect (not (blocked ?e))
  )
  (:action reset-vehicle
    :parameters (?v - unit)
    :precondition (and (phase-move-start))
    :effect (not (vehicle-resolved ?v))
  )
  (:action deploy-pontoon
    :parameters (?p - unit ?h1 ?h2 - hex ?e - edge)
    :precondition (and
      (phase-move)
      (pontoon ?p)
      (at ?p ?h1)
      (vehicle-side ?p)
      (edge ?e ?h1 ?h2)
      (can-deploy-pontoon ?p ?e ?h1 ?h2)
      (not (road-march ?p))
    )
    :effect (and
      (not (at ?p ?h1))
      (not (vehicle-side ?p))
      (deployed ?p ?e)
      (blocked ?e)
    )
  )
  (:action restore-pontoon
    :parameters (?p - unit ?e - edge ?h ?h2 - hex)
    :precondition (and
      (phase-command)
      (deployed ?p ?e)
      (edge ?e ?h ?h2)
      (can-restore-pontoon ?p ?e ?h)
    )
    :effect (and
      (not (deployed ?p ?e))
      (not (blocked ?e))
      (at ?p ?h)
      (vehicle-side ?p)
    )
  )
  (:action vehicle-fate-captured
    :parameters (?v - unit ?hv - hex ?es - side)
    :precondition (and
      (fate-phase)
      (vehicle ?v)
      (at ?v ?hv)
      (fate-captured ?v)
      (captured-by ?v ?es)
      (not (vehicle-resolved ?v))
    )
    :effect (and
      (not (at ?v ?hv))
      (vehicle-resolved ?v)
      (vehicle-captured ?v)
      (off-map ?v)
    )
  )
  (:action vehicle-fate-destroyed
    :parameters (?v - unit ?hv - hex)
    :precondition (and
      (fate-phase)
      (vehicle ?v)
      (at ?v ?hv)
      (fate-destroyed ?v)
      (not (vehicle-resolved ?v))
    )
    :effect (and
      (not (at ?v ?hv))
      (vehicle-resolved ?v)
      (vehicle-destroyed ?v)
      (off-map ?v)
    )
  )
  (:action pontoon-fate-captured
    :parameters (?p - unit ?e - edge ?es - side)
    :precondition (and
      (fate-phase)
      (deployed ?p ?e)
      (fate-captured ?p)
      (captured-by ?p ?es)
      (not (vehicle-resolved ?p))
    )
    :effect (and
      (not (deployed ?p ?e))
      (not (blocked ?e))
      (vehicle-resolved ?p)
      (vehicle-captured ?p)
      (pontoon-captured ?p)
      (off-map ?p)
    )
  )
  (:action pontoon-fate-destroyed
    :parameters (?p - unit ?e - edge)
    :precondition (and
      (fate-phase)
      (deployed ?p ?e)
      (fate-destroyed ?p)
      (not (vehicle-resolved ?p))
    )
    :effect (and
      (not (deployed ?p ?e))
      (not (blocked ?e))
      (vehicle-resolved ?p)
      (vehicle-destroyed ?p)
      (off-map ?p)
    )
  )
  (:action displace-vehicle-retreat
    :parameters (?u - unit ?v - unit ?h ?to - hex)
    :precondition (and
      (retreat-pending ?u)
      (at ?u ?h)
      (adjacent ?h ?to)
      (at ?v ?to)
      (vehicle ?v)
      (same-side ?u ?v)
      (can-displace-retreat ?u ?h ?to)
    )
    :effect (and
      (vehicle-destroyed ?v)
      (not (at ?v ?to))
      (off-map ?v)
      (eliminated ?u)
      (not (retreat-pending ?u))
      (waiting ?u)
    )
  )
  (:method m-pontoon-deploy
    :parameters (?p - unit ?h1 ?h2 - hex ?e - edge)
    :task (pontoon-deploy-task ?p ?h1 ?h2 ?e)
    :precondition (and
      (phase-move)
      (pontoon ?p)
      (at ?p ?h1)
      (vehicle-side ?p)
      (edge ?e ?h1 ?h2)
      (can-deploy-pontoon ?p ?e ?h1 ?h2)
      (not (road-march ?p))
    )
    :ordered-subtasks (and (t1 (deploy-pontoon ?p ?h1 ?h2 ?e)))
  )
  (:method m-pontoon-restore
    :parameters (?p - unit ?e - edge ?h ?h2 - hex)
    :task (pontoon-restore-task ?p ?e ?h ?h2)
    :precondition (and
      (phase-command)
      (deployed ?p ?e)
      (edge ?e ?h ?h2)
      (can-restore-pontoon ?p ?e ?h)
    )
    :ordered-subtasks (and (t1 (restore-pontoon ?p ?e ?h ?h2)))
  )
  (:method m-vehicle-fate-captured
    :parameters (?v - unit ?hv - hex ?es - side)
    :task (vehicle-fate-task ?v ?hv ?es)
    :precondition (and
      (fate-phase)
      (vehicle ?v)
      (at ?v ?hv)
      (fate-captured ?v)
      (captured-by ?v ?es)
      (not (vehicle-resolved ?v))
    )
    :ordered-subtasks (and (t1 (vehicle-fate-captured ?v ?hv ?es)))
  )
  (:method m-vehicle-fate-destroyed
    :parameters (?v - unit ?hv - hex ?es - side)
    :task (vehicle-fate-task ?v ?hv ?es)
    :precondition (and
      (fate-phase)
      (vehicle ?v)
      (at ?v ?hv)
      (fate-destroyed ?v)
      (not (vehicle-resolved ?v))
    )
    :ordered-subtasks (and (t1 (vehicle-fate-destroyed ?v ?hv)))
  )
  (:method m-pontoon-fate-captured
    :parameters (?p - unit ?e - edge ?es - side)
    :task (pontoon-fate-task ?p ?e ?es)
    :precondition (and
      (fate-phase)
      (deployed ?p ?e)
      (fate-captured ?p)
      (captured-by ?p ?es)
      (not (vehicle-resolved ?p))
    )
    :ordered-subtasks (and (t1 (pontoon-fate-captured ?p ?e ?es)))
  )
  (:method m-pontoon-fate-destroyed
    :parameters (?p - unit ?e - edge ?es - side)
    :task (pontoon-fate-task ?p ?e ?es)
    :precondition (and
      (fate-phase)
      (deployed ?p ?e)
      (fate-destroyed ?p)
      (not (vehicle-resolved ?p))
    )
    :ordered-subtasks (and (t1 (pontoon-fate-destroyed ?p ?e)))
  )
  (:method m-vehicle-phase-reset
    :parameters (?v - unit)
    :task (vehicle-phase-reset ?v)
    :precondition (and (phase-move-start))
    :ordered-subtasks (and (t1 (reset-vehicle ?v)))
  )
  (:method m-pontoon-ready
    :parameters (?e - edge)
    :task (pontoon-ready-task ?e)
    :precondition (and (phase-command-start))
    :ordered-subtasks (and (t1 (ready-pontoon ?e)))
  )
  (:method m-displace-retreat
    :parameters (?u - unit ?v - unit ?h ?to - hex)
    :task (vehicle-retreat-displace ?u ?v ?h ?to)
    :precondition (and
      (retreat-pending ?u)
      (at ?u ?h)
      (adjacent ?h ?to)
      (at ?v ?to)
      (vehicle ?v)
      (same-side ?u ?v)
      (can-displace-retreat ?u ?h ?to)
    )
    :ordered-subtasks (and (t1 (displace-vehicle-retreat ?u ?v ?h ?to)))
  )
  (:method m-vehicle-command-phase
    :parameters (?p - unit ?e - edge ?h ?h2 - hex)
    :task (vehicle-command-phase ?p ?e ?h ?h2)
    :precondition (and (phase-command-start) (deployed ?p ?e) (edge ?e ?h ?h2))
    :subtasks (and
      (t1 (pontoon-ready-task ?e))
      (t2 (pontoon-restore-task ?p ?e ?h ?h2))
    )
    :ordering (and (< t1 t2))
  )
)

;; 【规则】18-vehicles — RDDL 2.0（IPPC 2011）自包含模型：浮桥架设/收起/车辆处置/撤退弃车（18.2-18.35）
;; 【方言】[随机] RDDL
;; 【代码】
// 规则主干：RDDL 2.0（IPPC 2011）自包含模型：浮桥架设/收起/车辆处置/撤退弃车（18.2-18.35）
// 18-vehicles — RDDL 2.0 (IPPC 2011) self-contained model
// source: domain/chapter/18-vehicles.rules.md
// r18.3.1.1 deploy-pontoon: a pontoon vehicle in the movement phase (vehicle
// side, not road-marching) deploys on an edge from its hex; neither end may
// be enemy-occupied, a slope-bottom end needs road, and snowstorm/frost/snow,
// pontoon-forbidden and fire on either end forbid deployment.  The deployed
// bridge blocks its edge until the next friendly command phase.
// r18.3.4.1 restore-pontoon: in the command phase a deployed pontoon returns
// to the non-EZOC end of its edge (vehicle side; blocked cleared).
// 18.14/18.35 resolve-vehicle-fate: a vehicle adjacent to an enemy combat unit
// is resolved once per phase with a fair 1/2 capture vs 1/2 destruction.  A
// captured pontoon becomes pontoon-captured; a captured train train-captured
// (victory points are data, NOTICE §5.1).  resolve-pontoon-fate: a deployed
// pontoon adjacent to an enemy combat unit also resolves 1/2: destroyed, or
// captured only when no friendly unit occupies either bridge end.
// 18.16 displace-vehicle-retreat: when the only unblocked retreat hex is a
// friendly vehicle's hex, that vehicle is destroyed and the retreating unit is
// eliminated into the waiting box (the caller sets retreat-pending).
// NOTICE §5.2: phases and the vehicle/e-zoc/retreat-blocked data are control
// layer/problem data. NOTICE §1.x: no natural-language issue is decided here.
domain vehicles-18 {
	requirements = { reward-deterministic };

	types {
		unit : object;
		hex : object;
		edge : object;
	};

	pvariables {
		same-side(unit, unit) : { non-fluent, bool, default = false };
		pontoon(unit) : { non-fluent, bool, default = false };
		train(unit) : { non-fluent, bool, default = false };
		vehicle(unit) : { non-fluent, bool, default = false };
		combat-unit(unit) : { non-fluent, bool, default = false };
		edge(edge, hex, hex) : { non-fluent, bool, default = false };
		adjacent(hex, hex) : { non-fluent, bool, default = false };
		enemy-occupied(hex) : { non-fluent, bool, default = false };
		slope-bottom(hex) : { non-fluent, bool, default = false };
		road-hex(hex) : { non-fluent, bool, default = false };
		snowstorm : { non-fluent, bool, default = false };
		frost : { non-fluent, bool, default = false };
		snow : { non-fluent, bool, default = false };
		pontoon-forbidden : { non-fluent, bool, default = false };
		fire-pontoon-forbidden(hex) : { non-fluent, bool, default = false };
		road-march(unit) : { non-fluent, bool, default = false };
		ezoc__vehicles(hex) : { non-fluent, bool, default = false };
		retreat-blocked(unit, hex) : { non-fluent, bool, default = false };

		at(unit, hex) : { state-fluent, bool, default = false };
		vehicle-side(unit) : { state-fluent, bool, default = false };
		deployed(unit, edge) : { state-fluent, bool, default = false };
		blocked(edge) : { state-fluent, bool, default = false };
		vehicle-resolved(unit) : { state-fluent, bool, default = false };
		vehicle-captured(unit) : { state-fluent, bool, default = false };
		vehicle-destroyed(unit) : { state-fluent, bool, default = false };
		off-map(unit) : { state-fluent, bool, default = false };
		pontoon-captured(unit) : { state-fluent, bool, default = false };
		train-captured(unit) : { state-fluent, bool, default = false };
		waiting(unit) : { state-fluent, bool, default = false };
		retreat-pending(unit) : { state-fluent, bool, default = false };
		eliminated(unit) : { state-fluent, bool, default = false };
		phase-move : { state-fluent, bool, default = false };
		phase-combat : { state-fluent, bool, default = false };
		phase-command : { state-fluent, bool, default = false };

		fate-captured(unit) : { interm-fluent, bool, level = 1 };

		deploy-pontoon(unit, edge) : { action-fluent, bool, default = false };
		restore-pontoon(unit, edge, hex) : { action-fluent, bool, default = false };
		resolve-vehicle-fate(unit) : { action-fluent, bool, default = false };
		resolve-pontoon-fate(unit) : { action-fluent, bool, default = false };
		displace-vehicle-retreat(unit, unit, hex) : { action-fluent, bool, default = false };
		control-enter-move : { action-fluent, bool, default = false };
		control-enter-combat : { action-fluent, bool, default = false };
		control-enter-command : { action-fluent, bool, default = false };
	};

	cpfs {
		// 18.14/18.35: fair 1/2 capture vs destruction, shared by both fates
		fate-captured(?u) = Bernoulli(1/2);

		at'(?u, ?h) =
			if ( ( exists_{?e : edge} [ restore-pontoon(?u, ?e, ?h) ] ) )
			then KronDelta(true)
			else if ( at(?u, ?h) ^
			          ( ( exists_{?e : edge, ?h2 : hex} [ deploy-pontoon(?u, ?e) ^ edge(?e, ?h, ?h2) ] ) |
			            resolve-vehicle-fate(?u) |
			            ( exists_{?u2 : unit} [ displace-vehicle-retreat(?u2, ?u, ?h) ] ) ) )
			then KronDelta(false)
			else KronDelta(at(?u, ?h));

		deployed'(?u, ?e) =
			if ( deploy-pontoon(?u, ?e) ) then KronDelta(true)
			else if ( ( exists_{?h : hex} [ restore-pontoon(?u, ?e, ?h) ] ) ) then KronDelta(false)
			else if ( resolve-pontoon-fate(?u) ^ deployed(?u, ?e) ^
			          ( ~fate-captured(?u) | ~( exists_{?f : unit, ?h1 : hex, ?h2 : hex} [
					edge(?e, ?h1, ?h2) ^ same-side(?u, ?f) ^
					( at(?f, ?h1) | at(?f, ?h2) )
				] ) ) )
			then KronDelta(false)
			else KronDelta(deployed(?u, ?e));

		blocked'(?e) =
			if ( ( exists_{?u : unit} [ deploy-pontoon(?u, ?e) ] ) ) then KronDelta(true)
			else if ( ( exists_{?u : unit, ?h : hex} [ restore-pontoon(?u, ?e, ?h) ] ) ) then KronDelta(false)
			else if ( ( exists_{?u : unit} [
			             resolve-pontoon-fate(?u) ^ deployed(?u, ?e) ^
			             ( ~fate-captured(?u) | ~( exists_{?f : unit, ?h1 : hex, ?h2 : hex} [
					edge(?e, ?h1, ?h2) ^ same-side(?u, ?f) ^
					( at(?f, ?h1) | at(?f, ?h2) )
				] ) ) ] ) )
			then KronDelta(false)
			else KronDelta(blocked(?e));

		vehicle-resolved'(?u) =
			if ( resolve-vehicle-fate(?u) | resolve-pontoon-fate(?u) ) then KronDelta(true)
			else KronDelta(vehicle-resolved(?u));

		vehicle-captured'(?u) =
			if ( ( resolve-vehicle-fate(?u) ^ fate-captured(?u) ) |
			     ( resolve-pontoon-fate(?u) ^ fate-captured(?u) ^
			       ( exists_{?e : edge} [ deployed(?u, ?e) ^ ~( exists_{?f : unit, ?h1 : hex, ?h2 : hex} [
					edge(?e, ?h1, ?h2) ^ same-side(?u, ?f) ^
					( at(?f, ?h1) | at(?f, ?h2) )
				] ) ] ) ) )
			then KronDelta(true)
			else KronDelta(vehicle-captured(?u));

		vehicle-destroyed'(?u) =
			if ( ( resolve-vehicle-fate(?u) ^ ~fate-captured(?u) ) |
			     ( resolve-pontoon-fate(?u) ^
			       ( ~fate-captured(?u) |
			         ( fate-captured(?u) ^
			           ( exists_{?e : edge} [ deployed(?u, ?e) ^ ( exists_{?f : unit, ?h1 : hex, ?h2 : hex} [
					edge(?e, ?h1, ?h2) ^ same-side(?u, ?f) ^
					( at(?f, ?h1) | at(?f, ?h2) )
				] ) ] ) ) ) ) )
			then KronDelta(true)
			else KronDelta(vehicle-destroyed(?u));

		pontoon-captured'(?u) =
			if ( ( resolve-vehicle-fate(?u) ^ fate-captured(?u) ^ pontoon(?u) ) |
			     ( resolve-pontoon-fate(?u) ^ fate-captured(?u) ^ pontoon(?u) ^
			       ( exists_{?e : edge} [ deployed(?u, ?e) ^ ~( exists_{?f : unit, ?h1 : hex, ?h2 : hex} [
					edge(?e, ?h1, ?h2) ^ same-side(?u, ?f) ^
					( at(?f, ?h1) | at(?f, ?h2) )
				] ) ] ) ) )
			then KronDelta(true)
			else KronDelta(pontoon-captured(?u));

		train-captured'(?u) =
			if ( resolve-vehicle-fate(?u) ^ fate-captured(?u) ^ train(?u) ) then KronDelta(true)
			else KronDelta(train-captured(?u));

		off-map'(?u) =
			if ( resolve-vehicle-fate(?u) ) then KronDelta(true)
			else if ( resolve-pontoon-fate(?u) ^
			          ( ~fate-captured(?u) |
			            ( exists_{?e : edge} [ deployed(?u, ?e) ^ ~( exists_{?f : unit, ?h1 : hex, ?h2 : hex} [
					edge(?e, ?h1, ?h2) ^ same-side(?u, ?f) ^
					( at(?f, ?h1) | at(?f, ?h2) )
				] ) ] ) ) )
			then KronDelta(true)
			else if ( ( exists_{?u2 : unit, ?h : hex} [ displace-vehicle-retreat(?u2, ?u, ?h) ] ) )
			then KronDelta(true)
			else KronDelta(off-map(?u));

		vehicle-side'(?u) =
			if ( ( exists_{?e : edge} [ deploy-pontoon(?u, ?e) ] ) ) then KronDelta(false)
			else if ( ( exists_{?e : edge, ?h : hex} [ restore-pontoon(?u, ?e, ?h) ] ) ) then KronDelta(true)
			else KronDelta(vehicle-side(?u));

		waiting'(?u) =
			if ( ( exists_{?v : unit, ?to : hex} [ displace-vehicle-retreat(?u, ?v, ?to) ] ) ) then KronDelta(true)
			else KronDelta(waiting(?u));
		eliminated'(?u) =
			if ( ( exists_{?v : unit, ?to : hex} [ displace-vehicle-retreat(?u, ?v, ?to) ] ) ) then KronDelta(true)
			else KronDelta(eliminated(?u));
		retreat-pending'(?u) =
			if ( ( exists_{?v : unit, ?to : hex} [ displace-vehicle-retreat(?u, ?v, ?to) ] ) ) then KronDelta(false)
			else KronDelta(retreat-pending(?u));

		phase-move' =
			if ( control-enter-move ) then KronDelta(true)
			else if ( control-enter-combat | control-enter-command ) then KronDelta(false)
			else KronDelta(phase-move);
		phase-combat' =
			if ( control-enter-combat ) then KronDelta(true)
			else if ( control-enter-move | control-enter-command ) then KronDelta(false)
			else KronDelta(phase-combat);
		phase-command' =
			if ( control-enter-command ) then KronDelta(true)
			else if ( control-enter-move | control-enter-combat ) then KronDelta(false)
			else KronDelta(phase-command);
	};

	state-action-constraints {
		// r18.3.1.1 deploy-pontoon
		forall_{?p : unit, ?e : edge} [
			deploy-pontoon(?p, ?e) =>
				phase-move ^ pontoon(?p) ^ vehicle-side(?p) ^ ~road-march(?p) ^
				~snowstorm ^ ~frost ^ ~snow ^ ~pontoon-forbidden ^
				( exists_{?h1 : hex, ?h2 : hex} [
					at(?p, ?h1) ^ edge(?e, ?h1, ?h2) ^
					~enemy-occupied(?h1) ^ ~enemy-occupied(?h2) ^
					( ~slope-bottom(?h1) | road-hex(?h1) ) ^
					( ~slope-bottom(?h2) | road-hex(?h2) ) ^
					~fire-pontoon-forbidden(?h1) ^ ~fire-pontoon-forbidden(?h2)
				] )
		];

		// r18.3.4.1 restore-pontoon
		forall_{?p : unit, ?e : edge, ?h : hex} [
			restore-pontoon(?p, ?e, ?h) =>
				phase-command ^ deployed(?p, ?e) ^ ~ezoc__vehicles(?h) ^
				( exists_{?h2 : hex} [ edge(?e, ?h, ?h2) ] )
		];

		// 18.14/18.35 resolve-vehicle-fate
		forall_{?v : unit} [
			resolve-vehicle-fate(?v) =>
				( phase-move | phase-combat ) ^ vehicle(?v) ^ ~vehicle-resolved(?v) ^
				( exists_{?hv : hex, ?e : unit, ?he : hex} [
					at(?v, ?hv) ^ at(?e, ?he) ^ combat-unit(?e) ^
					adjacent(?hv, ?he) ^ ~same-side(?v, ?e)
				] )
		];

		// 18.14 deployed pontoon next to the enemy
		forall_{?p : unit} [
			resolve-pontoon-fate(?p) =>
				( phase-move | phase-combat ) ^ ~vehicle-resolved(?p) ^
				( exists_{?e : edge, ?h1 : hex, ?h2 : hex, ?en : unit, ?he : hex} [
					deployed(?p, ?e) ^ edge(?e, ?h1, ?h2) ^
					combat-unit(?en) ^ at(?en, ?he) ^
					( adjacent(?h1, ?he) | adjacent(?h2, ?he) ) ^
					~same-side(?p, ?en)
				] )
		];

		// 18.16 displace-vehicle-retreat
		forall_{?u : unit, ?v : unit, ?to : hex} [
			displace-vehicle-retreat(?u, ?v, ?to) =>
				retreat-pending(?u) ^ at(?v, ?to) ^ vehicle(?v) ^ same-side(?u, ?v) ^
				~retreat-blocked(?u, ?to) ^
				( exists_{?h : hex} [
					at(?u, ?h) ^ adjacent(?h, ?to) ^
					~( exists_{?h2 : hex} [
						adjacent(?h, ?h2) ^ ~retreat-blocked(?u, ?h2) ^ ~at(?v, ?h2)
					] )
				] )
		];

		control-enter-move => ~phase-move;
		control-enter-combat => ~phase-combat;
		control-enter-command => ~phase-command;

		// 18.35 disposition invariants: captured/destroyed exclusive and off-map
		forall_{?u : unit} [ ~( vehicle-captured(?u) ^ vehicle-destroyed(?u) ) ];
		forall_{?u : unit} [ vehicle-captured(?u) => off-map(?u) ^ vehicle-resolved(?u) ];
		forall_{?u : unit} [ vehicle-destroyed(?u) => off-map(?u) ^ vehicle-resolved(?u) ];
		forall_{?u : unit} [ pontoon-captured(?u) => vehicle-captured(?u) ];
	};

	reward = ( if ( ( exists_{?u : unit} [ resolve-vehicle-fate(?u) | resolve-pontoon-fate(?u) ] ) ) then 1 else 0 )
	       + ( if ( ( exists_{?u : unit, ?e : edge} [ deploy-pontoon(?u, ?e) ] ) ) then 2 else 0 )
	       + ( if ( ( exists_{?u : unit, ?e : edge, ?h : hex} [ restore-pontoon(?u, ?e, ?h) ] ) ) then 1 else 0 );
}

non-fluents vehicles-18-nf {
	domain = vehicles-18;
	objects {
		unit : { red-pont, red-train, blue-inf, blue-veh };
		hex : { h1, h2, h3, h4, h5 };
		edge : { e1, e2 };
	};
	non-fluents {
		pontoon(red-pont);
		train(red-train);
		vehicle(red-pont);
		vehicle(red-train);
		vehicle(blue-veh);
		combat-unit(blue-inf);
		same-side(red-pont, red-train);
		same-side(red-train, red-pont);
		same-side(blue-inf, blue-veh);
		same-side(blue-veh, blue-inf);
		same-side(red-pont, red-pont);
		same-side(red-train, red-train);
		same-side(blue-inf, blue-inf);
		same-side(blue-veh, blue-veh);
		edge(e1, h1, h2);
		edge(e2, h3, h4);
		adjacent(h1, h2);
		adjacent(h2, h1);
		adjacent(h3, h4);
		adjacent(h4, h3);
		adjacent(h4, h5);
		adjacent(h5, h4);
		enemy-occupied(h4);
		retreat-blocked(blue-inf, h3);
	};
}

instance vehicles-18-pilot {
	domain = vehicles-18;
	non-fluents = vehicles-18-nf;
	init-state {
		at(red-pont, h1);
		at(red-train, h3);
		at(blue-inf, h4);
		at(blue-veh, h5);
		vehicle-side(red-pont) = true;
		vehicle-side(red-train) = true;
		retreat-pending(blue-inf) = true;
		phase-move = true;
		phase-combat = false;
		phase-command = false;
	};
	max-nondef-actions = 1;
	horizon = 5;
	discount = 1.0;
}
