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
# 19-reinforcements 多方言规则源

;; 【规则】19-reinforcements 领域声明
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
    (accepted ?u - unit)
    (at ?u - unit ?h - hex)
    (auto-supply ?u - unit)
    (blocked-entry ?h - hex)
    (delayed ?u - unit)
    (enemy-occupied ?h - hex)
    (entry-open ?u - unit ?h - hex)
    (entry-available ?h - hex)
    (entry-unblocked ?u - unit ?h - hex)
    (entry-hex ?u - unit ?h - hex)
    (ezoc ?s - side ?h - hex)
    (formation-of ?u - unit ?f - formation)
    (hidden ?u - unit)
    (in-pool ?v - unit)
    (light-cavalry ?c - unit)
    (nearest-open-entry ?h0 - hex ?h - hex)
    (off-map ?u - unit)
    (parent ?v - unit ?c - unit)
    (phase-command-move)
    (phase-command-move-start)
    (reinforcement ?u - unit)
    (same-reinforcement-group ?u1 - unit ?u2 - unit)
    (side-of ?u - unit ?s - side)
    (vedette ?v - unit)
  )

;; 【规则】19-reinforcements 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：数值声明：本章使用的数值函数。
(:functions
    (arrival-turn ?u - unit)
    (entry-prior-cost ?h - hex)
    (entry-distance ?h1 - hex ?h2 - hex)
    (entry-surcharge ?h - hex)
    (hex-cost ?h - hex)
    (mp ?u - unit)
    (turn)
  )

;; 【规则】19-reinforcements derived — 进场格、进场回合由剧本给定。entry-surcharge 是道路行军进场的 +1 递进； / entry-prior-cost 是堆叠进场时此前每个堆叠的 hex-cost 之和（19.21）。
;; 【方言】[派生] PDDL2.2；[数值] PDDL2.1
;; 【代码】
;; 规则主干：进场格、进场回合由剧本给定。entry-surcharge 是道路行军进场的 +1 递进；entry-prior-cost 是堆叠进场时此前每个堆叠的 hex-cost 之和（19.21）。
(:derived (entry-open ?u - unit ?h - hex)
    (or (and (not (delayed ?u)) (= (turn) (arrival-turn ?u)))
        (and (delayed ?u) (>= (turn) (arrival-turn ?u)))))

;; 【规则】19-reinforcements derived — 19.32：同格存在被推迟的其他编制增援时，后续增援必须等它进场
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：19.32：同格存在被推迟的其他编制增援时，后续增援必须等它进场
(:derived (entry-unblocked ?u - unit ?h - hex)
    (not (exists (?d - unit)
           (and (delayed ?d) (off-map ?d) (entry-hex ?d ?h)
                (not (same-reinforcement-group ?d ?u))))))

;; 【规则】19-reinforcements derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：19-reinforcements derived
(:derived (same-reinforcement-group ?u1 - unit ?u2 - unit)
    (or (= ?u1 ?u2)
        (exists (?f - formation)
          (and (formation-of ?u1 ?f) (formation-of ?u2 ?f)))))

;; 【规则】19-reinforcements derived — 19.31：进场格被敌方战斗单位/己方战斗单位/敌方控制区占据
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：19.31：进场格被敌方战斗单位/己方战斗单位/敌方控制区占据
(:derived (blocked-entry ?h - hex)
    (or (exists (?c - combat-unit) (at ?c ?h))
        (exists (?s - side) (ezoc ?s ?h))))

;; 【规则】19-reinforcements derived — 19.31：无战斗单位且无敌方控制区的格；取距进场格最近的可用格
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：19.31：无战斗单位且无敌方控制区的格；取距进场格最近的可用格
(:derived (entry-available ?h - hex)
    (not (blocked-entry ?h)))

;; 【规则】19-reinforcements derived
;; 【方言】[派生] PDDL2.2；[数值] PDDL2.1
;; 【代码】
;; 规则主干：19-reinforcements derived
(:derived (nearest-open-entry ?h0 - hex ?h - hex)
    (and (entry-available ?h)
         (forall (?h2 - hex)
           (imply (entry-available ?h2)
                  (<= (entry-distance ?h0 ?h) (entry-distance ?h0 ?h2))))))

;; 【规则】19-reinforcements action — 19.1/19.22：指挥移动环节开始时，清空本回合的进场加价
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：19.1/19.22：指挥移动环节开始时，清空本回合的进场加价
(:action begin-reinforcement-phase
    :parameters ()
    :precondition (phase-command-move-start)
    :effect (and
      (not (phase-command-move-start))
      (forall (?h - hex) (assign (entry-surcharge ?h) 0))
      (forall (?h - hex) (assign (entry-prior-cost ?h) 0))
    )
  )

;; 【规则】19-reinforcements action — 规则 r19.1.1（19.22 道路行军进场）
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：规则 r19.1.1（19.22 道路行军进场）
(:action enter-reinforcement
    :parameters (?u - unit ?h - hex)
    :precondition (and
      (phase-command-move)
      (reinforcement ?u)
      (off-map ?u)
      (entry-open ?u ?h)
      (entry-unblocked ?u ?h)
      (entry-hex ?u ?h)
      (>= (mp ?u) (+ (hex-cost ?h) (entry-surcharge ?h)))
    )
    :effect (and
      (not (off-map ?u))
      (at ?u ?h)
      (decrease (mp ?u) (+ (hex-cost ?h) (entry-surcharge ?h)))
      (increase (entry-surcharge ?h) 1)
      (not (delayed ?u))
      (accepted ?u)
      (auto-supply ?u)
      (hidden ?u)
    )
  )

;; 【规则】19-reinforcements action — 19.21：非道路堆叠进场；后续堆叠支付自身 + 此前每个堆叠的进场消耗
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：19.21：非道路堆叠进场；后续堆叠支付自身 + 此前每个堆叠的进场消耗
(:action enter-reinforcement-stack
    :parameters (?u - unit ?h - hex)
    :precondition (and
      (phase-command-move)
      (reinforcement ?u)
      (off-map ?u)
      (entry-open ?u ?h)
      (entry-unblocked ?u ?h)
      (entry-hex ?u ?h)
      (>= (mp ?u) (+ (hex-cost ?h) (entry-prior-cost ?h)))
    )
    :effect (and
      (not (off-map ?u))
      (at ?u ?h)
      (decrease (mp ?u) (+ (hex-cost ?h) (entry-prior-cost ?h)))
      (increase (entry-prior-cost ?h) (hex-cost ?h))
      (not (delayed ?u))
      (accepted ?u)
      (auto-supply ?u)
      (hidden ?u)
    )
  )

;; 【规则】19-reinforcements action — 19.1：轻骑兵可作为战斗单位进场，也可拆分为侦骑进场（16.11 的变体）
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：19.1：轻骑兵可作为战斗单位进场，也可拆分为侦骑进场（16.11 的变体）
(:action enter-reinforcement-vedettes
    :parameters (?c - unit ?h - hex)
    :precondition (and
      (phase-command-move)
      (reinforcement ?c)
      (off-map ?c)
      (entry-open ?c ?h)
      (entry-unblocked ?c ?h)
      (entry-hex ?c ?h)
      (light-cavalry ?c)
      (not (delayed ?c))
      (forall (?v - unit)
        (imply (and (vedette ?v) (parent ?v ?c)) (in-pool ?v)))
      (>= (mp ?c) (+ (hex-cost ?h) (entry-surcharge ?h)))
    )
    :effect (and
      (in-pool ?c)
      (not (delayed ?c))
      (decrease (mp ?c) (+ (hex-cost ?h) (entry-surcharge ?h)))
      (increase (entry-surcharge ?h) 1)
      (forall (?v - unit)
        (when (and (vedette ?v) (parent ?v ?c))
          (and (not (in-pool ?v))
               (at ?v ?h)
               (accepted ?v)
               (auto-supply ?v)
               (hidden ?v))))
    )
  )

;; 【规则】19-reinforcements action — 19.32：主动推迟一支增援部队；同一增援部队必须全部推迟或全部不推迟
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 规则主干：19.32：主动推迟一支增援部队；同一增援部队必须全部推迟或全部不推迟
(:action delay-reinforcement-group
    :parameters (?g - formation)
    :precondition (and
      (phase-command-move)
      (exists (?u - unit)
        (and (formation-of ?u ?g) (reinforcement ?u) (off-map ?u)))
      (forall (?u - unit)
        (imply (and (formation-of ?u ?g) (reinforcement ?u))
               (off-map ?u)))
    )
    :effect (forall (?u - unit)
      (when (and (formation-of ?u ?g) (reinforcement ?u) (off-map ?u))
        (delayed ?u)))
  )

;; 【规则】19-reinforcements action — 19.31：进场格被堵时，改到问题数据给出的最近可用格
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 规则主干：19.31：进场格被堵时，改到问题数据给出的最近可用格
(:action reroute-reinforcement
    :parameters (?u - unit ?h0 ?h - hex ?s - side)
    :precondition (and
      (phase-command-move)
      (reinforcement ?u)
      (off-map ?u)
      (entry-hex ?u ?h0)
      (blocked-entry ?h0)
      (nearest-open-entry ?h0 ?h)
      (not (exists (?c - combat-unit) (at ?c ?h)))
      (side-of ?u ?s)
      (not (ezoc ?s ?h))
    )
    :effect (and
      (not (entry-hex ?u ?h0))
      (entry-hex ?u ?h)
    )
  )

;; 【规则】19-reinforcements 认知层 — 进场格/延误/受阻状态的观察与公告
;; 【方言】[认知] E-PDDL
;; 【代码】
;; 规则主干：进场格/延误/受阻状态的观察与公告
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
;   - entry-hex / reinforcement / delayed / enemy-occupied 是状态/问题数据事实；
;     本块用 sensing 观察进场格是否被占/增援是否延误，用 announcement 公告进场格。
;   - 19.21/19.23 堆叠进场与过剩堆叠需要动态堆叠集合（NOTICE §2.2 标记）。
;   - 19.31 最近可用格的最近搜索需要最短路/最近格预计算（NOTICE §2.5 标记）。
; 悬置（NOTICE §1，保守解释，不写 [不可落域]）:
;   - §1.3 19.31 最近可用格的并列与范围未规定；当前用问题数据 entry-distance 与
;     派生 nearest-open-entry 做数值比较，等距时由求解器选择（保守解释）。
;; 【不可落域】19.21 :: 堆叠进场与后续堆叠支付此前每个堆叠的进场消耗需要动态堆叠集合与聚合，E-PDDL 固定对象模型无法表达 :: NOTICE 2.2
;; 【不可落域】19.23 :: 过剩堆叠/后续堆叠的进场限制需要动态堆叠集合与基数，E-PDDL 无法表达 :: NOTICE 2.2
;; 【不可落域】19.31 :: 距进场格最近的可用格需要最近搜索/最短路，派生谓词不能递归且没有内建最近格运算 :: NOTICE 2.5
(:action announce-entry-hex
  :act_type announcement
  :parameters (?i - agent ?u - unit ?h - hex)
  :precondition (and
    (entry-hex ?u ?h)
    ([?i] (entry-hex ?u ?h)))
  :effect (entry-hex ?u ?h)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action sense-entry-obstruction
  :act_type sensing
  :parameters (?i - agent ?u - unit ?h - hex)
  :precondition (and
    (phase-command-move)
    (entry-hex ?u ?h)
    ([?i] (phase-command-move)))
  :effect (enemy-occupied ?h)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action sense-reinforcement-delayed
  :act_type sensing
  :parameters (?i - agent ?u - unit)
  :precondition (and
    (reinforcement ?u)
    ([?i] (phase-command-move)))
  :effect (delayed ?u)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
; ============================================================

;; 【规则】r19.1.1 增援进场与 19.31 改道（红蓝双方 agent 版）
;; 【方言】[多智] MA-PDDL
;; 【代码】
;; 规则主干：r19.1.1 增援进场与 19.31 改道（红蓝双方 agent 版）
; MA-PDDL 确定性档（含 :numeric-fluents）。
; NOTICE §1.3 悬置：19.31 最近可用格的等距并列/范围口径未定（沿用 entry-distance + 问题数据）。
(:agents red blue)

(:action enter-reinforcement-red
  :agent red
  :parameters (?u - unit ?h - hex)
  :precondition (and
    (phase-command-move)
    (reinforcement ?u)
    (off-map ?u)
    (entry-open ?u ?h)
    (entry-unblocked ?u ?h)
    (entry-hex ?u ?h)
    (>= (mp ?u) (+ (hex-cost ?h) (entry-surcharge ?h)))
  )
  :effect (and
    (not (off-map ?u))
    (at ?u ?h)
    (decrease (mp ?u) (+ (hex-cost ?h) (entry-surcharge ?h)))
    (increase (entry-surcharge ?h) 1)
    (not (delayed ?u))
    (accepted ?u)
    (auto-supply ?u)
    (hidden ?u)
  )
)

(:action enter-reinforcement-blue
  :agent blue
  :parameters (?u - unit ?h - hex)
  :precondition (and
    (phase-command-move)
    (reinforcement ?u)
    (off-map ?u)
    (entry-open ?u ?h)
    (entry-unblocked ?u ?h)
    (entry-hex ?u ?h)
    (>= (mp ?u) (+ (hex-cost ?h) (entry-surcharge ?h)))
  )
  :effect (and
    (not (off-map ?u))
    (at ?u ?h)
    (decrease (mp ?u) (+ (hex-cost ?h) (entry-surcharge ?h)))
    (increase (entry-surcharge ?h) 1)
    (not (delayed ?u))
    (accepted ?u)
    (auto-supply ?u)
    (hidden ?u)
  )
)

(:action reroute-reinforcement-red
  :agent red
  :parameters (?u - unit ?h0 ?h - hex ?s - side)
  :precondition (and
    (phase-command-move)
    (reinforcement ?u)
    (off-map ?u)
    (entry-hex ?u ?h0)
    (blocked-entry ?h0)
    (nearest-open-entry ?h0 ?h)
    (not (exists (?c - combat-unit) (at ?c ?h)))
    (side-of ?u ?s)
    (not (ezoc ?s ?h))
  )
  :effect (and
    (not (entry-hex ?u ?h0))
    (entry-hex ?u ?h)
  )
)

(:action reroute-reinforcement-blue
  :agent blue
  :parameters (?u - unit ?h0 ?h - hex ?s - side)
  :precondition (and
    (phase-command-move)
    (reinforcement ?u)
    (off-map ?u)
    (entry-hex ?u ?h0)
    (blocked-entry ?h0)
    (nearest-open-entry ?h0 ?h)
    (not (exists (?c - combat-unit) (at ?c ?h)))
    (side-of ?u ?s)
    (not (ezoc ?s ?h))
  )
  :effect (and
    (not (entry-hex ?u ?h0))
    (entry-hex ?u ?h)
  )
)

;; 【不可落域】19.21 :: 堆叠进场与过剩堆叠需要动态堆叠身份/集合计数（用 entry-prior-cost 问题数据近似） :: NOTICE 2.2
;; 【不可落域】19.31 :: 最近进场格/最近可用格需要最短路与最小聚合，MA-PDDL 派生谓词不递归（用 entry-distance 数据预计算） :: NOTICE 2.5

;; 【规则】19.31/19.32：每支增援只有一个进场格（reroute 重写 entry-hex）；被推迟的增援必离图；已进场的增援视为接受指挥。
;; 【方言】[约束] PDDL3
;; 【代码】
;; 规则主干：19.31/19.32：每支增援只有一个进场格（reroute 重写 entry-hex）；被推迟的增援必离图；已进场的增援视为接受指挥。
(:constraints
  (and
    (always (forall (?u - unit ?h1 ?h2 - hex)
      (imply (and (entry-hex ?u ?h1) (entry-hex ?u ?h2)) (= ?h1 ?h2))))
    (always (forall (?u - unit)
      (imply (delayed ?u) (off-map ?u))))
    (always (forall (?u - unit)
      (imply (and (reinforcement ?u) (not (off-map ?u))) (accepted ?u))))))

;; 【规则】19-reinforcements：增援进场消耗是确定性的（19.1/19.21/19.22）；PPDDL 档要求概率效果，这里登记控制层在指挥移动环节可掷的 D6 骰面（NOTICE §5.3），不改变进场与推迟规则。
;; 【方言】[随机] PPDDL
;; 【代码】
;; 规则主干：19-reinforcements：增援进场消耗是确定性的（19.1/19.21/19.22）；PPDDL 档要求概率效果，这里登记控制层在指挥移动环节可掷的 D6 骰面（NOTICE §5.3），不改变进场与推迟规则。
(:action roll-reinforcement-die
    :parameters ()
    :precondition (phase-command-move)
    :effect (probabilistic
      (/ 1 6) (roll-face r1 d1)
      (/ 1 6) (roll-face r2 d2)
      (/ 1 6) (roll-face r3 d3)
      (/ 1 6) (roll-face r4 d4)
      (/ 1 6) (roll-face r5 d5)
      (/ 1 6) (roll-face r6 d6)
    )
  )

;; 【规则】19.1/19.22 指挥移动环节开始自动清空进场加价：PDDL+ 事件消费 phase-command-move-start，把 entry-surcharge / entry-prior-cost 归零。
;; 【方言】[连续] PDDL+
;; 【代码】
;; 规则主干：19.1/19.22 指挥移动环节开始自动清空进场加价：PDDL+ 事件消费 phase-command-move-start，把 entry-surcharge；entry-prior-cost 归零。
(:event reset-reinforcement-phase
    :parameters ()
    :precondition (phase-command-move-start)
    :effect (and
      (not (phase-command-move-start))
      (forall (?h - hex) (assign (entry-surcharge ?h) 0))
      (forall (?h - hex) (assign (entry-prior-cost ?h) 0)))
  )

;; 【规则】19-reinforcements 行动层 HTN（HDDL 1.0）：增援进场、堆叠进场、侦骑进场、推迟、改道
;; 【方言】[HDDL] 层次任务
;; 【代码】
;; 规则主干：19-reinforcements 行动层 HTN（HDDL 1.0）：增援进场、堆叠进场、侦骑进场、推迟、改道
; ------------------------------------------------------------
; 19-reinforcements — HDDL 1.0（:typing :hierarchy :negative-preconditions）
; 输入谓词（问题数据/控制层预计算）：entry-open、entry-unblocked、entry-hex、
;   can-enter、can-enter-stack、can-enter-vedettes、blocked-entry、nearest-open-entry、
;   can-reroute、delay-group-ready。
; NOTICE §1.3 悬置：19.31 最近可用格并列与范围未定义，本域用 nearest-open-entry 输入谓词保守表示。
; ------------------------------------------------------------
(define (domain napoleon-reinforcements-hddl)
  (:requirements :typing :hierarchy :negative-preconditions)
  (:types
    hex side formation - object
    unit - object
  )
  (:predicates
    (phase-command-move-start)
    (phase-command-move)
    (at ?u - unit ?h - hex)
    (side-of ?u - unit ?s - side)
    (reinforcement ?u - unit)
    (off-map ?u - unit)
    (delayed ?u - unit)
    (accepted ?u - unit)
    (auto-supply ?u - unit)
    (hidden ?u - unit)
    (light-cavalry ?u - unit)
    (vedette ?v - unit)
    (parent ?v - unit ?c - unit)
    (in-pool ?v - unit)
    (formation-of ?u - unit ?g - formation)
    (entry-hex ?u - unit ?h - hex)
    (entry-open ?u - unit ?h - hex)
    (entry-unblocked ?u - unit ?h - hex)
    (can-enter ?u - unit ?h - hex)
    (can-enter-stack ?u - unit ?h - hex)
    (can-enter-vedettes ?c - unit ?h - hex)
    (blocked-entry ?h - hex)
    (nearest-open-entry ?h0 - hex ?h - hex)
    (can-reroute ?u - unit ?h0 - hex ?h - hex)
    (delay-group-ready ?g - formation ?u - unit)
    (entry-surcharge-reset)
  )
  ;; 【不可落域】19.21 :: 无一等堆叠对象与动态集合聚合，堆叠进场与过剩堆叠由问题数据给定 :: NOTICE 2.2
  (:tasks
    (reinforcement-enter ?u - unit ?h - hex)
    (reinforcement-enter-stack ?u - unit ?h - hex)
    (reinforcement-enter-vedettes ?c - unit ?h - hex ?v - unit)
    (reinforcement-delay ?u - unit ?g - formation)
    (reinforcement-reroute ?u - unit ?h0 ?h - hex)
    (reinforcement-phase ?u - unit ?h - hex)
    (reinforcement-phase-begin)
  )
  (:action begin-reinforcement-phase
    :parameters ()
    :precondition (and (phase-command-move-start))
    :effect (and (not (phase-command-move-start)) (entry-surcharge-reset))
  )
  (:action enter-reinforcement
    :parameters (?u - unit ?h - hex)
    :precondition (and
      (phase-command-move)
      (reinforcement ?u)
      (off-map ?u)
      (entry-open ?u ?h)
      (entry-unblocked ?u ?h)
      (entry-hex ?u ?h)
      (can-enter ?u ?h)
    )
    :effect (and
      (not (off-map ?u))
      (at ?u ?h)
      (not (delayed ?u))
      (accepted ?u)
      (auto-supply ?u)
      (hidden ?u)
    )
  )
  (:action enter-reinforcement-stack
    :parameters (?u - unit ?h - hex)
    :precondition (and
      (phase-command-move)
      (reinforcement ?u)
      (off-map ?u)
      (entry-open ?u ?h)
      (entry-unblocked ?u ?h)
      (entry-hex ?u ?h)
      (can-enter-stack ?u ?h)
    )
    :effect (and
      (not (off-map ?u))
      (at ?u ?h)
      (not (delayed ?u))
      (accepted ?u)
      (auto-supply ?u)
      (hidden ?u)
    )
  )
  (:action enter-reinforcement-vedettes
    :parameters (?c - unit ?v - unit ?h - hex)
    :precondition (and
      (phase-command-move)
      (reinforcement ?c)
      (off-map ?c)
      (light-cavalry ?c)
      (entry-open ?c ?h)
      (entry-unblocked ?c ?h)
      (entry-hex ?c ?h)
      (can-enter-vedettes ?c ?h)
      (vedette ?v)
      (parent ?v ?c)
      (in-pool ?v)
    )
    :effect (and
      (in-pool ?c)
      (not (delayed ?c))
      (not (in-pool ?v))
      (at ?v ?h)
      (accepted ?v)
      (auto-supply ?v)
      (hidden ?v)
    )
  )
  (:action delay-reinforcement-group
    :parameters (?u - unit ?g - formation)
    :precondition (and
      (phase-command-move)
      (formation-of ?u ?g)
      (reinforcement ?u)
      (off-map ?u)
      (delay-group-ready ?g ?u)
    )
    :effect (delayed ?u)
  )
  (:action reroute-reinforcement
    :parameters (?u - unit ?h0 ?h - hex)
    :precondition (and
      (phase-command-move)
      (reinforcement ?u)
      (off-map ?u)
      (entry-hex ?u ?h0)
      (blocked-entry ?h0)
      (nearest-open-entry ?h0 ?h)
      (can-reroute ?u ?h0 ?h)
    )
    :effect (and (not (entry-hex ?u ?h0)) (entry-hex ?u ?h))
  )
  (:method m-enter
    :parameters (?u - unit ?h - hex)
    :task (reinforcement-enter ?u ?h)
    :precondition (and
      (phase-command-move)
      (reinforcement ?u)
      (off-map ?u)
      (entry-open ?u ?h)
      (entry-unblocked ?u ?h)
      (entry-hex ?u ?h)
      (can-enter ?u ?h)
    )
    :ordered-subtasks (and (t1 (enter-reinforcement ?u ?h)))
  )
  (:method m-enter-stack
    :parameters (?u - unit ?h - hex)
    :task (reinforcement-enter-stack ?u ?h)
    :precondition (and
      (phase-command-move)
      (reinforcement ?u)
      (off-map ?u)
      (entry-open ?u ?h)
      (entry-unblocked ?u ?h)
      (entry-hex ?u ?h)
      (can-enter-stack ?u ?h)
    )
    :ordered-subtasks (and (t1 (enter-reinforcement-stack ?u ?h)))
  )
  (:method m-enter-vedettes
    :parameters (?c - unit ?v - unit ?h - hex)
    :task (reinforcement-enter-vedettes ?c ?h ?v)
    :precondition (and
      (phase-command-move)
      (reinforcement ?c)
      (off-map ?c)
      (light-cavalry ?c)
      (entry-open ?c ?h)
      (entry-unblocked ?c ?h)
      (entry-hex ?c ?h)
      (can-enter-vedettes ?c ?h)
      (vedette ?v)
      (parent ?v ?c)
      (in-pool ?v)
    )
    :ordered-subtasks (and (t1 (enter-reinforcement-vedettes ?c ?v ?h)))
  )
  (:method m-delay
    :parameters (?u - unit ?g - formation)
    :task (reinforcement-delay ?u ?g)
    :precondition (and
      (phase-command-move)
      (formation-of ?u ?g)
      (reinforcement ?u)
      (off-map ?u)
      (delay-group-ready ?g ?u)
    )
    :ordered-subtasks (and (t1 (delay-reinforcement-group ?u ?g)))
  )
  (:method m-reroute
    :parameters (?u - unit ?h0 ?h - hex)
    :task (reinforcement-reroute ?u ?h0 ?h)
    :precondition (and
      (phase-command-move)
      (reinforcement ?u)
      (off-map ?u)
      (entry-hex ?u ?h0)
      (blocked-entry ?h0)
      (nearest-open-entry ?h0 ?h)
      (can-reroute ?u ?h0 ?h)
    )
    :ordered-subtasks (and (t1 (reroute-reinforcement ?u ?h0 ?h)))
  )
  (:method m-reinforcement-phase
    :parameters (?u - unit ?h - hex)
    :task (reinforcement-phase ?u ?h)
    :precondition (and
      (phase-command-move)
      (reinforcement ?u)
      (off-map ?u)
      (entry-open ?u ?h)
      (entry-unblocked ?u ?h)
      (entry-hex ?u ?h)
      (can-enter ?u ?h)
    )
    :ordered-subtasks (and (t1 (reinforcement-enter ?u ?h)))
  )
  (:method m-begin-reinforcement-phase
    :parameters ()
    :task (reinforcement-phase-begin)
    :precondition (and (phase-command-move-start))
    :ordered-subtasks (and (t1 (begin-reinforcement-phase)))
  )
)

;; 【规则】19-reinforcements — RDDL 2.0（IPPC 2011）自包含模型：增援进场/堆叠进场/推迟/改道（19.1/19.2/19.3）
;; 【方言】[随机] RDDL
;; 【代码】
// 规则主干：RDDL 2.0（IPPC 2011）自包含模型：增援进场/堆叠进场/推迟/改道（19.1/19.2/19.3）
// 19-reinforcements — RDDL 2.0 (IPPC 2011) self-contained model
// source: domain/chapter/19-reinforcements.rules.md
// 19.1/19.22 begin-reinforcement-phase clears entry-surcharge / entry-prior-cost
// for the command-move phase.  enter-reinforcement (19.22 road march): a
// reinforcement on the off-map side enters at its entry-hex when entry-open
// (arrival turn, or delayed and not before arrival turn), entry-unblocked, and
// pays hex-cost + entry-surcharge (surcharge +1 per units that entered this
// hex); it clears delayed, sets accepted/auto-supply/hidden.
// enter-reinforcement-stack (19.21 non-road stack entry): pays hex-cost +
// entry-prior-cost (prior cost grows by hex-cost per entering unit).
// enter-reinforcement-vedettes (19.1): a light-cavalry reinforcement may enter
// as vedettes from the pool; the mother enters the pool while its vedettes
// enter the map at the hex.
// delay-reinforcement-group (19.32): an all-off-map reinforcement group may
// be delayed as a whole.  reroute-reinforcement (19.31): if the entry hex is
// blocked, move the entry-hex to the precomputed nearest-open-entry (data).
// NOTICE §5.1: entry-hex/entry-unblocked/entry-available/nearest-open-entry
// and costs are problem data. NOTICE §1.3 悬置：最近可用格的并列/范围未定；
// 本块按最近的预计算数据 entry-hex 保守表示。NOTICE §5.3: roll-d6 is the
// control-layer D6 entropy source; entry itself is deterministic.
domain reinforcements-19 {
	requirements = { reward-deterministic };

	types {
		unit : object;
		hex : object;
		formation : object;
		path : object;
		die-face : { @d1, @d2, @d3, @d4, @d5, @d6 };
	};

	pvariables {
		reinforcement(unit) : { non-fluent, bool, default = false };
		light-cavalry(unit) : { non-fluent, bool, default = false };
		vedette(unit) : { non-fluent, bool, default = false };
		parent(unit, unit) : { non-fluent, bool, default = false };
		formation-of(unit, formation) : { non-fluent, bool, default = false };
		arrival-turn(unit) : { non-fluent, int, default = 0 };
		entry-unblocked(unit, hex) : { non-fluent, bool, default = false };
		entry-available(hex) : { non-fluent, bool, default = false };
		blocked-entry(hex) : { non-fluent, bool, default = false };
		nearest-open-entry(hex, hex) : { non-fluent, bool, default = false };
		hex-cost(hex) : { non-fluent, real, default = 1.0 };

		at(unit, hex) : { state-fluent, bool, default = false };
		off-map(unit) : { state-fluent, bool, default = false };
		delayed(unit) : { state-fluent, bool, default = false };
		accepted(unit) : { state-fluent, bool, default = false };
		auto-supply(unit) : { state-fluent, bool, default = false };
		hidden(unit) : { state-fluent, bool, default = false };
		in-pool(unit) : { state-fluent, bool, default = false };
		entry-hex(unit, hex) : { state-fluent, bool, default = false };
		entry-surcharge(hex) : { state-fluent, real, default = 0.0 };
		entry-prior-cost(hex) : { state-fluent, real, default = 0.0 };
		mp(unit) : { state-fluent, real, default = 0.0 };
		turn : { state-fluent, int, default = 1 };
		phase-command-move : { state-fluent, bool, default = false };
		phase-command-move-start : { state-fluent, bool, default = false };
		die-roll : { state-fluent, die-face, default = @d1 };

		begin-reinforcement-phase : { action-fluent, bool, default = false };
		enter-reinforcement(unit, hex) : { action-fluent, bool, default = false };
		enter-reinforcement-stack(unit, hex) : { action-fluent, bool, default = false };
		enter-reinforcement-vedettes(unit, hex) : { action-fluent, bool, default = false };
		delay-reinforcement-group(formation) : { action-fluent, bool, default = false };
		reroute-reinforcement(unit, hex) : { action-fluent, bool, default = false };
		advance-turn : { action-fluent, bool, default = false };
		control-reopen-command-move : { action-fluent, bool, default = false };
		roll-d6 : { action-fluent, bool, default = false };
	};

	cpfs {
		at'(?u, ?h) =
			if ( ( exists_{?c : unit} [
			        enter-reinforcement-vedettes(?c, ?h) ^ parent(?u, ?c) ^ vedette(?u)
			      ] ) | enter-reinforcement(?u, ?h) | enter-reinforcement-stack(?u, ?h) )
			then KronDelta(true)
			else if ( at(?u, ?h) ^ ( exists_{?h2 : hex} [ enter-reinforcement(?u, ?h2) | enter-reinforcement-stack(?u, ?h2) ] ) )
			then KronDelta(false)
			else KronDelta(at(?u, ?h));

		off-map'(?u) =
			if ( ( exists_{?h : hex} [ enter-reinforcement(?u, ?h) | enter-reinforcement-stack(?u, ?h) ] ) )
			then KronDelta(false)
			else KronDelta(off-map(?u));

		delayed'(?u) =
			if ( ( exists_{?f : formation} [
			        delay-reinforcement-group(?f) ^ formation-of(?u, ?f) ^ reinforcement(?u) ^ off-map(?u)
			      ] ) )
			then KronDelta(true)
			else if ( ( exists_{?h : hex} [ enter-reinforcement(?u, ?h) | enter-reinforcement-stack(?u, ?h) ] ) )
			then KronDelta(false)
			else KronDelta(delayed(?u));

		entry-hex'(?u, ?h) =
			if ( reroute-reinforcement(?u, ?h) ) then KronDelta(true)
			else if ( ( exists_{?h0 : hex} [ reroute-reinforcement(?u, ?h0) ] ) ^ entry-hex(?u, ?h) )
			then KronDelta(false)
			else KronDelta(entry-hex(?u, ?h));

		accepted'(?u) =
			if ( ( exists_{?h : hex} [ enter-reinforcement(?u, ?h) | enter-reinforcement-stack(?u, ?h) ] ) |
			     ( exists_{?c : unit, ?h : hex} [ enter-reinforcement-vedettes(?c, ?h) ^ vedette(?u) ^ parent(?u, ?c) ] ) )
			then KronDelta(true)
			else KronDelta(accepted(?u));

		auto-supply'(?u) =
			if ( ( exists_{?h : hex} [ enter-reinforcement(?u, ?h) | enter-reinforcement-stack(?u, ?h) ] ) |
			     ( exists_{?c : unit, ?h : hex} [ enter-reinforcement-vedettes(?c, ?h) ^ vedette(?u) ^ parent(?u, ?c) ] ) )
			then KronDelta(true)
			else KronDelta(auto-supply(?u));

		hidden'(?u) =
			if ( ( exists_{?h : hex} [ enter-reinforcement(?u, ?h) | enter-reinforcement-stack(?u, ?h) ] ) |
			     ( exists_{?c : unit, ?h : hex} [ enter-reinforcement-vedettes(?c, ?h) ^ vedette(?u) ^ parent(?u, ?c) ] ) )
			then KronDelta(true)
			else KronDelta(hidden(?u));

		in-pool'(?u) =
			if ( ( exists_{?c : unit, ?h : hex} [
			        enter-reinforcement-vedettes(?c, ?h) ^ vedette(?u) ^ parent(?u, ?c) ] ) )
			then KronDelta(false)
			else if ( ( exists_{?h : hex} [ enter-reinforcement-vedettes(?u, ?h) ] ) )
			then KronDelta(true)
			else KronDelta(in-pool(?u));

		// real-valued deterministic CPFs (plain expressions)
		mp'(?u) =
			mp(?u) - (
				( sum_{?h : hex} [ if ( enter-reinforcement(?u, ?h) ) then ( hex-cost(?h) + entry-surcharge(?h) ) else 0.0 ] ) +
				( sum_{?h : hex} [ if ( enter-reinforcement-stack(?u, ?h) ) then ( hex-cost(?h) + entry-prior-cost(?h) ) else 0.0 ] ) +
				( sum_{?h : hex} [ if ( enter-reinforcement-vedettes(?u, ?h) ) then ( hex-cost(?h) + entry-surcharge(?h) ) else 0.0 ] )
			);

		entry-surcharge'(?h) =
			if ( begin-reinforcement-phase ) then 0.0
			else entry-surcharge(?h) + ( sum_{?u : unit} [
				if ( enter-reinforcement(?u, ?h) | enter-reinforcement-vedettes(?u, ?h) ) then 1.0 else 0.0
			] );

		entry-prior-cost'(?h) =
			if ( begin-reinforcement-phase ) then 0.0
			else entry-prior-cost(?h) + ( sum_{?u : unit} [
				if ( enter-reinforcement-stack(?u, ?h) ) then hex-cost(?h) else 0.0
			] );

		turn' = if ( advance-turn ) then KronDelta(turn + 1) else KronDelta(turn);

		phase-command-move' =
			if ( begin-reinforcement-phase ) then KronDelta(true)
			else if ( control-reopen-command-move ) then KronDelta(false)
			else KronDelta(phase-command-move);
		phase-command-move-start' =
			if ( control-reopen-command-move ) then KronDelta(true)
			else if ( begin-reinforcement-phase ) then KronDelta(false)
			else KronDelta(phase-command-move-start);

		die-roll' =
			if ( roll-d6 )
			then Discrete(die-face, @d1 : 1/6, @d2 : 1/6, @d3 : 1/6,
			                        @d4 : 1/6, @d5 : 1/6, @d6 : 1/6)
			else KronDelta(die-roll);
	};

	state-action-constraints {
		begin-reinforcement-phase => phase-command-move-start;

		// r19.1.1 / 19.22 enter-reinforcement
		forall_{?u : unit, ?h : hex} [
			enter-reinforcement(?u, ?h) =>
				phase-command-move ^ reinforcement(?u) ^ off-map(?u) ^
				( ( ~delayed(?u) ^ ( turn == arrival-turn(?u) ) ) |
				  ( delayed(?u) ^ ( turn >= arrival-turn(?u) ) ) ) ^
				entry-unblocked(?u, ?h) ^ entry-hex(?u, ?h) ^
				( mp(?u) >= ( hex-cost(?h) + entry-surcharge(?h) ) )
		];

		// 19.21 enter-reinforcement-stack
		forall_{?u : unit, ?h : hex} [
			enter-reinforcement-stack(?u, ?h) =>
				phase-command-move ^ reinforcement(?u) ^ off-map(?u) ^
				( ( ~delayed(?u) ^ ( turn == arrival-turn(?u) ) ) |
				  ( delayed(?u) ^ ( turn >= arrival-turn(?u) ) ) ) ^
				entry-unblocked(?u, ?h) ^ entry-hex(?u, ?h) ^
				( mp(?u) >= ( hex-cost(?h) + entry-prior-cost(?h) ) )
		];

		// 19.1 enter-reinforcement-vedettes
		forall_{?c : unit, ?h : hex} [
			enter-reinforcement-vedettes(?c, ?h) =>
				phase-command-move ^ reinforcement(?c) ^ off-map(?c) ^
				light-cavalry(?c) ^ ~delayed(?c) ^
				( ( turn == arrival-turn(?c) ) | ( delayed(?c) ^ ( turn >= arrival-turn(?c) ) ) ) ^
				entry-unblocked(?c, ?h) ^ entry-hex(?c, ?h) ^
				( forall_{?v : unit} [ ( vedette(?v) ^ parent(?v, ?c) ) => in-pool(?v) ] ) ^
				( mp(?c) >= ( hex-cost(?h) + entry-surcharge(?h) ) )
		];

		// 19.32 delay-reinforcement-group
		forall_{?f : formation} [
			delay-reinforcement-group(?f) =>
				phase-command-move ^
				( exists_{?u : unit} [ formation-of(?u, ?f) ^ reinforcement(?u) ^ off-map(?u) ] ) ^
				( forall_{?u : unit} [ ( formation-of(?u, ?f) ^ reinforcement(?u) ) => off-map(?u) ] )
		];

		// 19.31 reroute-reinforcement
		forall_{?u : unit, ?h : hex} [
			reroute-reinforcement(?u, ?h) =>
				phase-command-move ^ reinforcement(?u) ^ off-map(?u) ^
				( exists_{?h0 : hex} [ entry-hex(?u, ?h0) ^ blocked-entry(?h0) ^ nearest-open-entry(?h0, ?h) ] ) ^
				entry-available(?h)
		];

		control-reopen-command-move => phase-command-move;

		// invariants
		forall_{?u : unit} [ delayed(?u) => off-map(?u) ^ reinforcement(?u) ];
		forall_{?h : hex} [ ( entry-surcharge(?h) >= 0.0 ) ];
		forall_{?h : hex} [ ( entry-prior-cost(?h) >= 0.0 ) ];
	};

	reward =
		  ( sum_{?u : unit, ?h : hex} [ if ( enter-reinforcement(?u, ?h) | enter-reinforcement-stack(?u, ?h) ) then 1 else 0 ] )
		+ ( sum_{?u : unit, ?h : hex} [ if ( enter-reinforcement-vedettes(?u, ?h) ) then 1 else 0 ] );
}

non-fluents reinforcements-19-nf {
	domain = reinforcements-19;
	objects {
		unit : { red-reinf1, red-reinf2, red-lc, red-ved-lc };
		hex : { h1, h2, h3 };
		formation : { fr };
		path : { p-entry };
	};
	non-fluents {
		reinforcement(red-reinf1);
		reinforcement(red-reinf2);
		reinforcement(red-lc);
		light-cavalry(red-lc);
		vedette(red-ved-lc);
		parent(red-ved-lc, red-lc);
		formation-of(red-reinf1, fr);
		formation-of(red-reinf2, fr);
		formation-of(red-lc, fr);
		arrival-turn(red-reinf1) = 1;
		arrival-turn(red-reinf2) = 1;
		arrival-turn(red-lc) = 1;
		entry-unblocked(red-reinf1, h1);
		entry-unblocked(red-reinf2, h1);
		entry-unblocked(red-lc, h1);
		entry-available(h1);
		hex-cost(h1) = 1.0;
		hex-cost(h2) = 1.0;
		nearest-open-entry(h1, h2);
	};
}

instance reinforcements-19-pilot {
	domain = reinforcements-19;
	non-fluents = reinforcements-19-nf;
	init-state {
		off-map(red-reinf1) = true;
		off-map(red-reinf2) = true;
		off-map(red-lc) = true;
		entry-hex(red-reinf1, h1) = true;
		entry-hex(red-reinf2, h1) = true;
		entry-hex(red-lc, h1) = true;
		in-pool(red-ved-lc) = true;
		mp(red-reinf1) = 4.0;
		mp(red-reinf2) = 4.0;
		mp(red-lc) = 4.0;
		turn = 1;
		phase-command-move-start = true;
		phase-command-move = false;
		die-roll = @d1;
	};
	max-nondef-actions = 1;
	horizon = 6;
	discount = 1.0;
}
