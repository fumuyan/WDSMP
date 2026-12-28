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
# 20-march-orders 多方言规则源

;; 【规则】20-march-orders 领域声明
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
    (adjacent ?h1 ?h2 - hex)
    (adjacent-enemy ?u - unit)
    (at ?u - unit ?h - hex)
    (bridge-hex ?h - hex)
    (canceled-order ?u - unit)
    (cavalry ?u - unit)
    (enemy ?s1 ?s2 - side)
    (general-retreat ?s - side ?h - hex)
    (general-retreat-bonus ?u - unit)
    (general-retreat-exempt ?u - unit)
    (game-start)
    (in-command ?u - unit)
    (infantry ?u - unit)
    (leader-awake ?u - unit)
    (low-morale-unit ?u - unit)
    (map-edge ?h - hex)
    (march-eligible ?u - unit)
    (march-order ?u - unit)
    (march-order-reached ?u - unit)
    (march-order-target ?u - unit ?h - hex)
    (march-order__march_orders ?u - unit ?h - hex)
    (march-route-step ?h - hex ?from - hex ?to - hex)
    (march-step-allowed ?u - unit ?from - hex ?to - hex)
    (night)
    (night-move-allowed ?u - unit)
    (off-map ?u - unit)
    (passed ?u - unit)
    (pending-march-order ?u - unit ?h - hex)
    (phase-command)
    (phase-command-move)
    (phase-day-start)
    (phase-night-distribution)
    (phase-night-move-start)
    (phase-turn-end)
    (preset-order ?u - unit ?h - hex)
    (reinforcement ?u - unit)
    (retreat-target ?s - side ?h - hex)
    (side-of ?u - unit ?s - side)
    (town ?h - hex)
    (under-general-retreat ?u - unit ?h - hex)
    (used-general-retreat ?s - side)
    (used-night-order ?s - side)
    (used-start-order ?s - side)
    (vedette ?u - unit)
  )

;; 【规则】20-march-orders 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：数值声明：本章使用的数值函数。
(:functions
    (arrival-turn ?u - unit)
    (general-retreat-turn ?s - side)
    (march-speed ?u - unit)
    (mp ?u - unit)
    (turn)
  )

;; 【规则】20-march-orders derived — 20.4 夜晚：命令下步兵 2、骑兵 3，且只有命令下部队可在夜间移动； / 20.5 全体撤退：每局一次，全体视为接到命令，可逐单位释放，低士气重组 +1。
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：20.4 夜晚：命令下步兵 2、骑兵 3，且只有命令下部队可在夜间移动；20.5 全体撤退：每局一次，全体视为接到命令，可逐单位释放，低士气重组 +1。
(:derived (under-general-retreat ?u - unit ?h - hex)
    (exists (?s - side)
      (and (general-retreat ?s ?h) (side-of ?u ?s)
           (not (general-retreat-exempt ?u)))))

;; 【规则】20-march-orders derived — 20.1/6.2：行军命令（含全体撤退）下的单位视为接受指挥
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：20.1/6.2：行军命令（含全体撤退）下的单位视为接受指挥
(:derived (march-order ?u - unit)
    (or (exists (?h - hex) (march-order__march_orders ?u ?h))
        (exists (?h - hex) (under-general-retreat ?u ?h))))

;; 【规则】20-march-orders derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：20-march-orders derived
(:derived (night-move-allowed ?u - unit)
    (or (not (night)) (march-order ?u)))

;; 【规则】20-march-orders derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：20-march-orders derived
(:derived (adjacent-enemy ?u - unit)
    (exists (?e - unit ?h ?he - hex ?s - side)
      (and (at ?u ?h) (side-of ?u ?s) (at ?e ?he)
           (not (side-of ?e ?s)) (adjacent ?h ?he))))

;; 【规则】20-march-orders derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：20-march-orders derived
(:derived (march-order-reached ?u - unit)
    (exists (?h - hex)
      (and (march-order__march_orders ?u ?h) (at ?u ?h))))

;; 【规则】20-march-orders derived — 20.22：普通行军命令或全体撤退的目标；march-route-step 是问题数据预计算 / 的最短路径下一步，march-step-allowed 让 7 的移动只能沿该下一步走。
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：20.22：普通行军命令或全体撤退的目标；march-route-step 是问题数据预计算；的最短路径下一步，march-step-allowed 让 7 的移动只能沿该下一步走。
(:derived (march-order-target ?u - unit ?h - hex)
    (or (march-order__march_orders ?u ?h)
        (under-general-retreat ?u ?h)))

;; 【规则】20-march-orders derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：20-march-orders derived
(:derived (march-step-allowed ?u - unit ?from - hex ?to - hex)
    (or
      (not (exists (?h - hex) (march-order-target ?u ?h)))
      (exists (?h - hex)
        (and (march-order-target ?u ?h)
             (march-route-step ?h ?from ?to)))))

;; 【规则】20-march-orders derived — 20.51：命令下达回合，低士气部队的重组掷骰 +1
;; 【方言】[派生] PDDL2.2；[数值] PDDL2.1
;; 【代码】
;; 规则主干：20.51：命令下达回合，低士气部队的重组掷骰 +1
(:derived (general-retreat-bonus ?u - unit)
    (and (low-morale-unit ?u)
         (exists (?s - side ?h - hex)
           (and (general-retreat ?s ?h) (side-of ?u ?s)
                (not (general-retreat-exempt ?u))
                (= (turn) (general-retreat-turn ?s))))))

;; 【规则】20-march-orders action — ---------- r20.21：开局选定部队的行军命令（每方每局一次） ----------
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 规则主干：r20.21：开局选定部队的行军命令（每方每局一次）
(:action issue-march-order
    :parameters (?u - unit ?h - hex ?s - side)
    :precondition (and
      (game-start)
      (side-of ?u ?s)
      (march-eligible ?u)
      (not (used-start-order ?s))
      (or (town ?h) (bridge-hex ?h))
      (not (exists (?h2 - hex) (march-order__march_orders ?u ?h2)))
      (not (pending-march-order ?u ?h))
    )
    :effect (and
      (march-order__march_orders ?u ?h)
      (used-start-order ?s)
    )
  )

;; 【规则】20-march-orders action — ---------- r20.42：夜晚分派阶段下达/改变行军命令 ---------- / 次日的第一个白天回合生效；因此只设置 pending，由 activate-night-orders 生效。
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 规则主干：r20.42：夜晚分派阶段下达/改变行军命令；次日的第一个白天回合生效；因此只设置 pending，由 activate-night-orders 生效。
(:action issue-night-march-order
    :parameters (?u - unit ?h - hex ?s - side)
    :precondition (and
      (phase-night-distribution)
      (side-of ?u ?s)
      (march-eligible ?u)
      (not (used-night-order ?s))
      (or (town ?h) (bridge-hex ?h))
      (not (pending-march-order ?u ?h))
    )
    :effect (and
      (pending-march-order ?u ?h)
      (used-night-order ?s)
    )
  )

;; 【规则】20-march-orders action — 20.42：次日第一个白天回合开始时，夜晚命令生效，替换旧目标
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 规则主干：20.42：次日第一个白天回合开始时，夜晚命令生效，替换旧目标
(:action activate-night-orders
    :parameters ()
    :precondition (phase-day-start)
    :effect (and
      (not (night))
      ; 每个夜晚只允许一支部队接受新命令；次日起解除该限制
      (forall (?s - side) (not (used-night-order ?s)))
      (forall (?u - unit ?h - hex)
        (when (pending-march-order ?u ?h)
          (and
            (not (pending-march-order ?u ?h))
            (forall (?h2 - hex)
              (when (march-order__march_orders ?u ?h2)
                (not (march-order__march_orders ?u ?h2))))
            (march-order__march_orders ?u ?h))))
    )
  )

;; 【规则】20-march-orders action — ---------- 20.3：增援在进场回合接受行军命令 ----------
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：20.3：增援在进场回合接受行军命令
(:action issue-reinforcement-march-order
    :parameters (?u - unit ?h - hex)
    :precondition (and
      (phase-command-move)
      (reinforcement ?u)
      (off-map ?u)
      (march-eligible ?u)
      (= (turn) (arrival-turn ?u))
      (or (town ?h) (bridge-hex ?h))
      (not (pending-march-order ?u ?h))
    )
    :effect (march-order__march_orders ?u ?h)
  )

;; 【规则】20-march-orders action — ---------- r20.23：解除行军命令 ----------
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 规则主干：r20.23：解除行军命令
(:action cancel-march-order
    :parameters (?u - unit ?h - hex)
    :precondition (and
      (march-order__march_orders ?u ?h)
      (not (pending-march-order ?u ?h))
      (or (not (preset-order ?u ?h)) (leader-awake ?u))
      (or (march-order-reached ?u)
          (adjacent-enemy ?u)
          (and (phase-command) (or (in-command ?u) (passed ?u))))
    )
    :effect (and
      (not (march-order__march_orders ?u ?h))
      (canceled-order ?u)
    )
  )

;; 【规则】20-march-orders action — ---------- r20.51：下达全体撤退 ----------
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：r20.51：下达全体撤退
(:action issue-general-retreat
    :parameters (?s - side ?h - hex)
    :precondition (and
      (or (phase-command) (phase-night-distribution))
      (not (used-general-retreat ?s))
      (retreat-target ?s ?h)
    )
    :effect (and
      (general-retreat ?s ?h)
      (used-general-retreat ?s)
      (assign (general-retreat-turn ?s) (turn))
      (forall (?u - unit)
        (when (side-of ?u ?s) (not (general-retreat-exempt ?u))))
      (forall (?u - unit ?h2 - hex)
        (when (and (side-of ?u ?s) (march-order__march_orders ?u ?h2))
          (not (march-order__march_orders ?u ?h2))))
    )
  )

;; 【规则】20-march-orders action — 20.51：一个回合后（或已移动到与敌相邻），接受指挥的非低士气单位 / 可解除本部队的全体撤退命令，之后可自由移动。
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：20.51：一个回合后（或已移动到与敌相邻），接受指挥的非低士气单位；可解除本部队的全体撤退命令，之后可自由移动。
(:action release-general-retreat
    :parameters (?u - unit ?h - hex ?s - side)
    :precondition (and
      (general-retreat ?s ?h)
      (side-of ?u ?s)
      (not (low-morale-unit ?u))
      (in-command ?u)
      (not (general-retreat-exempt ?u))
      (or (adjacent-enemy ?u)
          (> (turn) (general-retreat-turn ?s)))
    )
    :effect (general-retreat-exempt ?u)
  )

;; 【规则】20-march-orders action — ---------- r20.52：到达地图边缘目标格的单位离图 ----------
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 规则主干：r20.52：到达地图边缘目标格的单位离图
(:action exit-map
    :parameters (?u - unit ?h - hex ?s - side)
    :precondition (and
      (at ?u ?h)
      (side-of ?u ?s)
      (map-edge ?h)
      (general-retreat ?s ?h)
    )
    :effect (and
      (not (at ?u ?h))
      (off-map ?u)
    )
  )

;; 【规则】20-march-orders action — 20.52：到达目标格但选择留在地图上的单位，其全体撤退命令取消
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 规则主干：20.52：到达目标格但选择留在地图上的单位，其全体撤退命令取消
(:action stay-after-general-retreat
    :parameters (?u - unit ?h - hex ?s - side)
    :precondition (and
      (at ?u ?h)
      (side-of ?u ?s)
      (map-edge ?h)
      (general-retreat ?s ?h)
    )
    :effect (general-retreat-exempt ?u)
  )

;; 【规则】20-march-orders action — 命令下的步兵 2 MP、骑兵 3 MP；非命令下单位 MP 置 0，且 7 的移动动作 / 还要通过 night-move-allowed 才能执行。
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：命令下的步兵 2 MP、骑兵 3 MP；非命令下单位 MP 置 0，且 7 的移动动作；还要通过 night-move-allowed 才能执行。
(:action begin-night-move-phase
    :parameters ()
    :precondition (phase-night-move-start)
    :effect (and
      (not (phase-night-move-start))
      (night)
      (forall (?u - unit)
        (when (and (march-order ?u) (infantry ?u)) (assign (mp ?u) 2)))
      (forall (?u - unit)
        (when (and (march-order ?u) (cavalry ?u)) (assign (mp ?u) 3)))
      (forall (?u - unit)
        (when (not (march-order ?u)) (assign (mp ?u) 0)))
    )
  )

;; 【规则】20-march-orders action — 20.23：解除行军命令造成的士气低落持续到该玩家回合结束
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：20.23：解除行军命令造成的士气低落持续到该玩家回合结束
(:action end-player-turn
    :parameters ()
    :precondition (phase-turn-end)
    :effect (forall (?u - unit) (not (canceled-order ?u)))
  )

;; 【规则】20-march-orders 认知层 — 秘密行军命令/全体撤退的知识层（隐藏语义由 [认知] 承载）
;; 【方言】[认知] E-PDDL
;; 【代码】
;; 规则主干：秘密行军命令/全体撤退的知识层（隐藏语义由 [认知] 承载）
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
;   - 20.21 行军命令目标秘密写下：完全可观察方言（经典/数值/派生/约束/PPDDL/RDDL/HDDL/多智/连续）
;     无法表达，按 NOTICE §2.1 处理；[认知] 轨道用 write-secret-march-order 承载：
;     :observers (?i) 只让执行者 fully observant；他人若 looking ?j 则只是 partial observer
;     （知道写下了命令、不知道目标）。sense-secret-march-order 让侦察者私有观察敌方命令目标；
;     announce-march-order 公开宣告命令目标（20.21 的公开化）。
;   - 20.51 全体撤退是公开事件（announce-general-retreat）；整支部队/编制的动态集合
;     属 NOTICE §2.2 天花板。
;   - 20.4 夜晚时机、20.51 时机由控制层阶段信号驱动（NOTICE §2.7 标记）。
;   - 20.22 最慢速度/最短路径：取整/比较（NOTICE §2.3）、条件化代价（§2.4）、
;     最短路径（§2.5）。
; 悬置（NOTICE §1，保守解释，不写 [不可落域]）:
;   - §1.4 20.22 最短路径、最慢速度与通行性：用 march-route-step（问题数据预计算的
;     最短路径下一步）与 march-speed（最慢速度数据）表达；等长路径、能否穿过敌方控制区等
;     由问题数据决定；
;   - §1.5 20.51 谁可以解除全体撤退：实现为逐单位 general-retreat-exempt。
;; 【不可落域】20.4 :: 夜晚回合的时机与分派/移动阶段窗口由控制层阶段信号驱动，E-PDDL 没有自动事件引擎 :: NOTICE 2.7
;; 【不可落域】20.22 :: 最慢速度与最短路径的比较/取整需要派生数值与 floor/ceil，E-PDDL 数值语言无法精确表达 :: NOTICE 2.3
;; 【不可落域】20.22 :: 最慢单位速度、通行性与道路行军的条件化代价需要按单位/地形选择数值，缺少通用条件选择 :: NOTICE 2.4
;; 【不可落域】20.22 :: 最短路径需要图搜索/最短路，派生谓词不能递归且没有内建最短路运算 :: NOTICE 2.5
;; 【不可落域】20.51 :: 全体撤退作用于整支部队/编制并逐单位释放，需要动态集合与聚合，E-PDDL 固定对象模型无法完整表达 :: NOTICE 2.2
(:action write-secret-march-order
  :act_type ontic
  :parameters (?i - agent ?u - unit ?h - hex ?s - side)
  :precondition (and
    (game-start)
    (side-of ?u ?s)
    (march-eligible ?u)
    (not (used-start-order ?s))
    (or (town ?h) (bridge-hex ?h))
    (not (exists (?h2 - hex) (march-order__march_orders ?u ?h2)))
    (not (pending-march-order ?u ?h))
    ([?i] (game-start)))
  :effect (and
    (march-order__march_orders ?u ?h)
    (used-start-order ?s))
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action sense-secret-march-order
  :act_type sensing
  :parameters (?i - agent ?u - unit ?h - hex)
  :precondition (and
    (march-order__march_orders ?u ?h)
    ([?i] (game-start)))
  :effect (march-order__march_orders ?u ?h)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action announce-march-order
  :act_type announcement
  :parameters (?i - agent ?u - unit ?h - hex)
  :precondition (and
    (march-order__march_orders ?u ?h)
    ([?i] (march-order__march_orders ?u ?h)))
  :effect (march-order__march_orders ?u ?h)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action announce-general-retreat
  :act_type announcement
  :parameters (?i - agent ?s - side ?h - hex)
  :precondition (and
    (general-retreat ?s ?h)
    ([?i] (general-retreat ?s ?h)))
  :effect (general-retreat ?s ?h)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
; ============================================================

;; 【规则】r20.21 开局行军命令与 r20.51 下达全体撤退（红蓝双方 agent 版）
;; 【方言】[多智] MA-PDDL
;; 【代码】
;; 规则主干：r20.21 开局行军命令与 r20.51 下达全体撤退（红蓝双方 agent 版）
; MA-PDDL 确定性档（含 :numeric-fluents）。
; NOTICE §1.4 悬置：20.22 最短路径/最慢速度/通行性口径未定（沿用问题数据）。
; NOTICE §1.5 悬置：20.51 谁可以解除全体撤退未定（沿用逐单位 general-retreat-exempt）。
(:agents red blue)

(:action issue-march-order-red
  :agent red
  :parameters (?u - unit ?h - hex ?s - side)
  :precondition (and
    (game-start)
    (side-of ?u ?s)
    (march-eligible ?u)
    (not (used-start-order ?s))
    (or (town ?h) (bridge-hex ?h))
    (not (exists (?h2 - hex) (march-order__march_orders ?u ?h2)))
    (not (pending-march-order ?u ?h))
  )
  :effect (and
    (march-order__march_orders ?u ?h)
    (used-start-order ?s)
  )
)

(:action issue-march-order-blue
  :agent blue
  :parameters (?u - unit ?h - hex ?s - side)
  :precondition (and
    (game-start)
    (side-of ?u ?s)
    (march-eligible ?u)
    (not (used-start-order ?s))
    (or (town ?h) (bridge-hex ?h))
    (not (exists (?h2 - hex) (march-order__march_orders ?u ?h2)))
    (not (pending-march-order ?u ?h))
  )
  :effect (and
    (march-order__march_orders ?u ?h)
    (used-start-order ?s)
  )
)

(:action issue-general-retreat-red
  :agent red
  :parameters (?s - side ?h - hex)
  :precondition (and
    (or (phase-command) (phase-night-distribution))
    (not (used-general-retreat ?s))
    (retreat-target ?s ?h)
  )
  :effect (and
    (general-retreat ?s ?h)
    (used-general-retreat ?s)
    (assign (general-retreat-turn ?s) (turn))
    (forall (?u - unit)
      (when (side-of ?u ?s) (not (general-retreat-exempt ?u))))
    (forall (?u - unit ?h2 - hex)
      (when (and (side-of ?u ?s) (march-order__march_orders ?u ?h2))
        (not (march-order__march_orders ?u ?h2))))
  )
)

(:action issue-general-retreat-blue
  :agent blue
  :parameters (?s - side ?h - hex)
  :precondition (and
    (or (phase-command) (phase-night-distribution))
    (not (used-general-retreat ?s))
    (retreat-target ?s ?h)
  )
  :effect (and
    (general-retreat ?s ?h)
    (used-general-retreat ?s)
    (assign (general-retreat-turn ?s) (turn))
    (forall (?u - unit)
      (when (side-of ?u ?s) (not (general-retreat-exempt ?u))))
    (forall (?u - unit ?h2 - hex)
      (when (and (side-of ?u ?s) (march-order__march_orders ?u ?h2))
        (not (march-order__march_orders ?u ?h2))))
  )
)

;; 【不可落域】20.21 :: 行军命令目标是秘密写下的信息，MA-PDDL 完全可观察，march-order__march_orders 只是状态谓词 :: NOTICE 2.1
;; 【不可落域】20.51 :: 全体撤退的“整支部队/编制”需要动态集合身份，MA-PDDL 无一等堆叠/编制集合对象 :: NOTICE 2.2
;; 【不可落域】20.22 :: 最慢速度与最短路径的比较需要 floor/ceil、最小聚合与路径搜索，MA-PDDL 无派生数值/最短路（用 march-speed/march-route-step 数据近似） :: NOTICE 2.3
;; 【不可落域】20.4 :: 夜晚/全体撤退的时机（命令何时生效、何时可解除）由控制层阶段驱动，MA-PDDL 无事件引擎 :: NOTICE 2.7

;; 【规则】20.5 全体撤退：下达后该方必为已用；只有本方的单位可享豁免；已用标记只在下达全体撤退后成立。
;; 【方言】[约束] PDDL3
;; 【代码】
;; 规则主干：20.5 全体撤退：下达后该方必为已用；只有本方的单位可享豁免；已用标记只在下达全体撤退后成立。
(:constraints
  (and
    (always (forall (?s - side ?h - hex)
      (imply (general-retreat ?s ?h) (used-general-retreat ?s))))
    (always (forall (?u - unit)
      (imply (general-retreat-exempt ?u) (exists (?s - side) (side-of ?u ?s)))))
    (always (forall (?s - side)
      (imply (used-general-retreat ?s) (exists (?h - hex) (general-retreat ?s ?h)))))))

;; 【规则】20.51 + 21.2：全体撤退命令下达回合，低士气部队的重组掷骰 +1（正常 5–6 消灭，+1 后 4–6 消灭）；本动作枚举原始 D6 骰面，由控制层/22 章按 +1 规则查表。
;; 【方言】[随机] PPDDL
;; 【代码】
;; 规则主干：20.51 + 21.2：全体撤退命令下达回合，低士气部队的重组掷骰 +1（正常 5–6 消灭，+1 后 4–6 消灭）；本动作枚举原始 D6 骰面，由控制层/22 章按 +1 规则查表。
(:action roll-general-retreat-reorg-die
    :parameters (?u - unit)
    :precondition (and (low-morale-unit ?u) (general-retreat-bonus ?u))
    :effect (probabilistic
      (/ 1 6) (roll-face r1 d1)
      (/ 1 6) (roll-face r2 d2)
      (/ 1 6) (roll-face r3 d3)
      (/ 1 6) (roll-face r4 d4)
      (/ 1 6) (roll-face r5 d5)
      (/ 1 6) (roll-face r6 d6)
    )
  )

;; 【规则】20.41/20.42 夜晚移动环节：PDDL+ 事件消费 phase-night-move-start，令 night 成立并按命令状态分配夜间移动力（步兵 2、骑兵 3，其余 0）。
;; 【方言】[连续] PDDL+
;; 【代码】
;; 规则主干：20.41/20.42 夜晚移动环节：PDDL+ 事件消费 phase-night-move-start，令 night 成立并按命令状态分配夜间移动力（步兵 2、骑兵 3，其余 0）。
(:event start-night-move
    :parameters ()
    :precondition (phase-night-move-start)
    :effect (and
      (not (phase-night-move-start))
      (night)
      (forall (?u - unit)
        (when (and (march-order ?u) (infantry ?u)) (assign (mp ?u) 2)))
      (forall (?u - unit)
        (when (and (march-order ?u) (cavalry ?u)) (assign (mp ?u) 3)))
      (forall (?u - unit)
        (when (not (march-order ?u)) (assign (mp ?u) 0))))
  )

;; 【规则】20-march-orders 行动层 HTN（HDDL 1.0）：行军命令下达/夜间命令/取消、全体撤退、夜间移动、回合结束
;; 【方言】[HDDL] 层次任务
;; 【代码】
;; 规则主干：20-march-orders 行动层 HTN（HDDL 1.0）：行军命令下达/夜间命令/取消、全体撤退、夜间移动、回合结束
; ------------------------------------------------------------
; 20-march-orders — HDDL 1.0（:typing :hierarchy :negative-preconditions）
; 输入谓词（问题数据/控制层预计算）：march-eligible、place-ok、march-order-now、
;   due-for-arrival、cancel-allowed、retreat-target、release-allowed、map-edge。
; 阶段谓词 game-start、phase-night-distribution、phase-day-start、phase-command、
;   phase-command-move、phase-night-move-start、phase-turn-end、night 由控制层置真。
; NOTICE §1.4 悬置：20.22 最短路径、最慢速度与通行性未完整规定，本域用 march-order-now
;   与控制层 march-step-allowed 保守表示。
; NOTICE §1.5 悬置：20.51 谁可以解除全体撤退未定义，本域按逐单位 release-allowed 保守表示。
; ------------------------------------------------------------
(define (domain napoleon-march-orders-hddl)
  (:requirements :typing :hierarchy :negative-preconditions)
  (:types
    hex side formation - object
    unit - object
  )
  (:predicates
    (game-start)
    (night)
    (phase-night-distribution)
    (phase-day-start)
    (phase-command)
    (phase-command-move)
    (phase-night-move-start)
    (phase-turn-end)
    (at ?u - unit ?h - hex)
    (side-of ?u - unit ?s - side)
    (off-map ?u - unit)
    (reinforcement ?u - unit)
    (formation-of ?u - unit ?g - formation)
    (march-eligible ?u - unit)
    (place-ok ?h - hex)
    (used-start-order ?s - side)
    (used-night-order ?s - side)
    (used-general-retreat ?s - side)
    (march-order-now ?u - unit ?h - hex)
    (pending-march-order ?u - unit ?h - hex)
    (due-for-arrival ?u - unit)
    (cancel-allowed ?u - unit ?h - hex)
    (canceled-order ?u - unit)
    (in-command ?u - unit)
    (passed ?u - unit)
    (low-morale-unit ?u - unit)
    (general-retreat ?s - side ?h - hex)
    (general-retreat-exempt ?u - unit)
    (retreat-target ?s - side ?h - hex)
    (release-allowed ?u - unit ?s - side)
    (map-edge ?h - hex)
    (retreat-turn-active ?s - side)
  )
  ;; 【不可落域】20.21 :: HDDL 完全可观察，行军命令目标的秘密信息不能表达对手不可知 :: NOTICE 2.1
  ;; 【不可落域】20.4 :: 夜晚/全体撤退的生效时机依赖控制层阶段时序，HDDL 无事件引擎 :: NOTICE 2.7
  ;; 【不可落域】20.51 :: 无一等堆叠/编制集合对象，全体撤退的整支部队范围由问题数据给定 :: NOTICE 2.2
  (:tasks
    (march-order-issue-start ?u - unit ?h - hex ?s - side)
    (march-order-issue-night ?u - unit ?h - hex ?s - side)
    (march-order-activate ?u - unit ?h - hex)
    (march-order-reinforce ?u - unit ?h - hex)
    (march-order-cancel ?u - unit ?h - hex)
    (general-retreat-issue ?s - side ?h - hex)
    (general-retreat-release ?u - unit ?h - hex ?s - side)
    (general-retreat-exit ?u - unit ?h - hex ?s - side)
    (night-move-phase-start)
    (player-turn-end ?u - unit)
    (march-orders-phase ?u - unit ?h - hex ?s - side)
  )
  (:action issue-march-order
    :parameters (?u - unit ?h - hex ?s - side)
    :precondition (and
      (game-start)
      (side-of ?u ?s)
      (march-eligible ?u)
      (not (used-start-order ?s))
      (place-ok ?h)
      (not (march-order-now ?u ?h))
      (not (pending-march-order ?u ?h))
    )
    :effect (and (march-order-now ?u ?h) (used-start-order ?s))
  )
  (:action issue-night-march-order
    :parameters (?u - unit ?h - hex ?s - side)
    :precondition (and
      (phase-night-distribution)
      (side-of ?u ?s)
      (march-eligible ?u)
      (not (used-night-order ?s))
      (place-ok ?h)
      (not (pending-march-order ?u ?h))
    )
    :effect (and (pending-march-order ?u ?h) (used-night-order ?s))
  )
  (:action activate-night-orders
    :parameters (?u - unit ?h - hex)
    :precondition (and (phase-day-start) (pending-march-order ?u ?h))
    :effect (and
      (not (pending-march-order ?u ?h))
      (march-order-now ?u ?h)
      (not (night))
    )
  )
  (:action issue-reinforcement-march-order
    :parameters (?u - unit ?h - hex)
    :precondition (and
      (phase-command-move)
      (reinforcement ?u)
      (off-map ?u)
      (march-eligible ?u)
      (due-for-arrival ?u)
      (place-ok ?h)
      (not (pending-march-order ?u ?h))
    )
    :effect (march-order-now ?u ?h)
  )
  (:action cancel-march-order
    :parameters (?u - unit ?h - hex)
    :precondition (and
      (march-order-now ?u ?h)
      (not (pending-march-order ?u ?h))
      (cancel-allowed ?u ?h)
    )
    :effect (and (not (march-order-now ?u ?h)) (canceled-order ?u))
  )
  (:action issue-general-retreat
    :parameters (?s - side ?h - hex)
    :precondition (and
      (phase-command)
      (not (used-general-retreat ?s))
      (retreat-target ?s ?h)
    )
    :effect (and
      (general-retreat ?s ?h)
      (used-general-retreat ?s)
      (retreat-turn-active ?s)
    )
  )
  (:action release-general-retreat
    :parameters (?u - unit ?h - hex ?s - side)
    :precondition (and
      (general-retreat ?s ?h)
      (side-of ?u ?s)
      (not (low-morale-unit ?u))
      (in-command ?u)
      (not (general-retreat-exempt ?u))
      (release-allowed ?u ?s)
    )
    :effect (general-retreat-exempt ?u)
  )
  (:action exit-map
    :parameters (?u - unit ?h - hex ?s - side)
    :precondition (and
      (at ?u ?h)
      (side-of ?u ?s)
      (map-edge ?h)
      (general-retreat ?s ?h)
    )
    :effect (and (not (at ?u ?h)) (off-map ?u))
  )
  (:action stay-after-general-retreat
    :parameters (?u - unit ?h - hex ?s - side)
    :precondition (and
      (at ?u ?h)
      (side-of ?u ?s)
      (map-edge ?h)
      (general-retreat ?s ?h)
    )
    :effect (general-retreat-exempt ?u)
  )
  (:action begin-night-move-phase
    :parameters ()
    :precondition (and (phase-night-move-start))
    :effect (and (not (phase-night-move-start)) (night))
  )
  (:action end-player-turn
    :parameters (?u - unit)
    :precondition (and (phase-turn-end) (canceled-order ?u))
    :effect (not (canceled-order ?u))
  )
  (:method m-issue-march-order-start
    :parameters (?u - unit ?h - hex ?s - side)
    :task (march-order-issue-start ?u ?h ?s)
    :precondition (and
      (game-start)
      (side-of ?u ?s)
      (march-eligible ?u)
      (not (used-start-order ?s))
      (place-ok ?h)
      (not (march-order-now ?u ?h))
      (not (pending-march-order ?u ?h))
    )
    :ordered-subtasks (and (t1 (issue-march-order ?u ?h ?s)))
  )
  (:method m-issue-march-order-night
    :parameters (?u - unit ?h - hex ?s - side)
    :task (march-order-issue-night ?u ?h ?s)
    :precondition (and
      (phase-night-distribution)
      (side-of ?u ?s)
      (march-eligible ?u)
      (not (used-night-order ?s))
      (place-ok ?h)
      (not (pending-march-order ?u ?h))
    )
    :ordered-subtasks (and (t1 (issue-night-march-order ?u ?h ?s)))
  )
  (:method m-activate-night-orders
    :parameters (?u - unit ?h - hex)
    :task (march-order-activate ?u ?h)
    :precondition (and (phase-day-start) (pending-march-order ?u ?h))
    :ordered-subtasks (and (t1 (activate-night-orders ?u ?h)))
  )
  (:method m-issue-reinforcement-march-order
    :parameters (?u - unit ?h - hex)
    :task (march-order-reinforce ?u ?h)
    :precondition (and
      (phase-command-move)
      (reinforcement ?u)
      (off-map ?u)
      (march-eligible ?u)
      (due-for-arrival ?u)
      (place-ok ?h)
      (not (pending-march-order ?u ?h))
    )
    :ordered-subtasks (and (t1 (issue-reinforcement-march-order ?u ?h)))
  )
  (:method m-cancel-march-order
    :parameters (?u - unit ?h - hex)
    :task (march-order-cancel ?u ?h)
    :precondition (and
      (march-order-now ?u ?h)
      (not (pending-march-order ?u ?h))
      (cancel-allowed ?u ?h)
    )
    :ordered-subtasks (and (t1 (cancel-march-order ?u ?h)))
  )
  (:method m-issue-general-retreat
    :parameters (?s - side ?h - hex)
    :task (general-retreat-issue ?s ?h)
    :precondition (and
      (phase-command)
      (not (used-general-retreat ?s))
      (retreat-target ?s ?h)
    )
    :ordered-subtasks (and (t1 (issue-general-retreat ?s ?h)))
  )
  (:method m-release-general-retreat
    :parameters (?u - unit ?h - hex ?s - side)
    :task (general-retreat-release ?u ?h ?s)
    :precondition (and
      (general-retreat ?s ?h)
      (side-of ?u ?s)
      (not (low-morale-unit ?u))
      (in-command ?u)
      (not (general-retreat-exempt ?u))
      (release-allowed ?u ?s)
    )
    :ordered-subtasks (and (t1 (release-general-retreat ?u ?h ?s)))
  )
  (:method m-exit-map
    :parameters (?u - unit ?h - hex ?s - side)
    :task (general-retreat-exit ?u ?h ?s)
    :precondition (and
      (at ?u ?h)
      (side-of ?u ?s)
      (map-edge ?h)
      (general-retreat ?s ?h)
    )
    :ordered-subtasks (and (t1 (exit-map ?u ?h ?s)))
  )
  (:method m-stay-after-general-retreat
    :parameters (?u - unit ?h - hex ?s - side)
    :task (general-retreat-exit ?u ?h ?s)
    :precondition (and
      (at ?u ?h)
      (side-of ?u ?s)
      (map-edge ?h)
      (general-retreat ?s ?h)
    )
    :ordered-subtasks (and (t1 (stay-after-general-retreat ?u ?h ?s)))
  )
  (:method m-begin-night-move-phase
    :parameters ()
    :task (night-move-phase-start)
    :precondition (and (phase-night-move-start))
    :ordered-subtasks (and (t1 (begin-night-move-phase)))
  )
  (:method m-end-player-turn
    :parameters (?u - unit)
    :task (player-turn-end ?u)
    :precondition (and (phase-turn-end) (canceled-order ?u))
    :ordered-subtasks (and (t1 (end-player-turn ?u)))
  )
  (:method m-march-orders-phase
    :parameters (?u - unit ?h - hex ?s - side)
    :task (march-orders-phase ?u ?h ?s)
    :precondition (and
      (phase-command)
      (not (used-general-retreat ?s))
      (retreat-target ?s ?h)
    )
    :ordered-subtasks (and (t1 (general-retreat-issue ?s ?h)))
  )
)

;; 【规则】20-march-orders — RDDL 2.0（IPPC 2011）自包含模型：行军命令/夜间命令/全体撤退/解除（20.2/20.4/20.5）
;; 【方言】[随机] RDDL
;; 【代码】
// 规则主干：RDDL 2.0（IPPC 2011）自包含模型：行军命令/夜间命令/全体撤退/解除（20.2/20.4/20.5）
// 20-march-orders — RDDL 2.0 (IPPC 2011) self-contained model
// source: domain/chapter/20-march-orders.rules.md
// r20.21 issue-march-order: at game start a side (once per game) gives a
// march-eligible unit a march order to a town/bridge hex; used-start-order.
// r20.42 issue-night-march-order: during night distribution a side (once per
// night) sets a pending order; activate-night-orders at the next day start
// replaces the old target and clears used-night-order.
// r20.23 cancel-march-order: remove an order when reached, adjacent to an
// enemy, or (in the command phase) in-command; sets canceled-order.
// r20.51 issue-general-retreat: once per game, in command/night distribution,
// a side starts general retreat to its retreat target: all its orders are
// removed, all its exemptions cleared, general-retreat-turn = turn.
// release-general-retreat: a non-low-morale in-command unit may be exempted
// after one turn or when adjacent to the enemy.
// NOTICE §2.1: march-order targets are hidden from the opponent in the real
// game; RDDL is fully observable, so only the public march-order state is
// modelled (the hidden order knowledge is carried by the [认知] block).
// NOTICE §1.4 悬置：20.22 最短路径/最慢速度/通行性歧义；march-route data and
// movement are in chapter 7/control layer. NOTICE §1.5 悬置：20.51 谁可以解除
// 全体撤退未定；本块按逐单位 (general-retreat-exempt) 的保守解释。
// 【不可落域】20.21 :: 行军命令目标是秘密信息；RDDL 完全可观察，本块只编码公开的 march-order/pending 状态，隐藏语义由 [认知] 承载 :: NOTICE 2.1
domain march-orders-20 {
	requirements = { reward-deterministic };

	types {
		unit : object;
		hex : object;
		side : object;
		die-face : { @d1, @d2, @d3, @d4, @d5, @d6 };
	};

	pvariables {
		side-of(unit, side) : { non-fluent, bool, default = false };
		march-eligible(unit) : { non-fluent, bool, default = false };
		town(hex) : { non-fluent, bool, default = false };
		bridge-hex(hex) : { non-fluent, bool, default = false };
		retreat-target(side, hex) : { non-fluent, bool, default = false };
		low-morale(unit) : { non-fluent, bool, default = false };
		in-command(unit) : { non-fluent, bool, default = false };
		adjacent-enemy(unit) : { non-fluent, bool, default = false };

		game-start : { state-fluent, bool, default = false };
		march-order(unit, hex) : { state-fluent, bool, default = false };
		pending-march-order(unit, hex) : { state-fluent, bool, default = false };
		used-start-order(side) : { state-fluent, bool, default = false };
		used-night-order(side) : { state-fluent, bool, default = false };
		used-general-retreat(side) : { state-fluent, bool, default = false };
		general-retreat(side, hex) : { state-fluent, bool, default = false };
		general-retreat-exempt(unit) : { state-fluent, bool, default = false };
		general-retreat-turn(side) : { state-fluent, int, default = 0 };
		canceled-order(unit) : { state-fluent, bool, default = false };
		night : { state-fluent, bool, default = false };
		phase-command : { state-fluent, bool, default = false };
		phase-night-distribution : { state-fluent, bool, default = false };
		phase-day-start : { state-fluent, bool, default = false };
		turn : { state-fluent, int, default = 1 };
		die-roll : { state-fluent, die-face, default = @d1 };

		issue-march-order(unit, hex) : { action-fluent, bool, default = false };
		issue-night-march-order(unit, hex) : { action-fluent, bool, default = false };
		activate-night-orders : { action-fluent, bool, default = false };
		cancel-march-order(unit, hex) : { action-fluent, bool, default = false };
		issue-general-retreat(side, hex) : { action-fluent, bool, default = false };
		release-general-retreat(unit) : { action-fluent, bool, default = false };
		advance-turn : { action-fluent, bool, default = false };
		control-phase-command : { action-fluent, bool, default = false };
		control-phase-night-distribution : { action-fluent, bool, default = false };
		control-phase-day-start : { action-fluent, bool, default = false };
		roll-d6 : { action-fluent, bool, default = false };
	};

	cpfs {
		game-start' = KronDelta(game-start);

		march-order'(?u, ?h) =
			if ( activate-night-orders ^ pending-march-order(?u, ?h) ) then KronDelta(true)
			else if ( issue-march-order(?u, ?h) ) then KronDelta(true)
			else if ( cancel-march-order(?u, ?h) ) then KronDelta(false)
			else if ( ( exists_{?s : side, ?hr : hex} [
			             issue-general-retreat(?s, ?hr) ^ side-of(?u, ?s) ^ march-order(?u, ?h) ] ) )
			then KronDelta(false)
			else if ( activate-night-orders ^ ( exists_{?h2 : hex} [ pending-march-order(?u, ?h2) ] ) ^ march-order(?u, ?h) )
			then KronDelta(false)
			else KronDelta(march-order(?u, ?h));

		pending-march-order'(?u, ?h) =
			if ( activate-night-orders ) then KronDelta(false)
			else if ( issue-night-march-order(?u, ?h) ) then KronDelta(true)
			else KronDelta(pending-march-order(?u, ?h));

		used-start-order'(?s) =
			if ( ( exists_{?u : unit, ?h : hex} [ issue-march-order(?u, ?h) ^ side-of(?u, ?s) ] ) )
			then KronDelta(true) else KronDelta(used-start-order(?s));

		used-night-order'(?s) =
			if ( activate-night-orders ) then KronDelta(false)
			else if ( ( exists_{?u : unit, ?h : hex} [ issue-night-march-order(?u, ?h) ^ side-of(?u, ?s) ] ) )
			then KronDelta(true) else KronDelta(used-night-order(?s));

		used-general-retreat'(?s) =
			if ( ( exists_{?h : hex} [ issue-general-retreat(?s, ?h) ] ) )
			then KronDelta(true) else KronDelta(used-general-retreat(?s));

		general-retreat'(?s, ?h) =
			if ( issue-general-retreat(?s, ?h) ) then KronDelta(true)
			else KronDelta(general-retreat(?s, ?h));

		general-retreat-exempt'(?u) =
			if ( ( exists_{?s : side, ?h : hex} [ issue-general-retreat(?s, ?h) ^ side-of(?u, ?s) ] ) )
			then KronDelta(false)
			else if ( release-general-retreat(?u) ) then KronDelta(true)
			else KronDelta(general-retreat-exempt(?u));

		general-retreat-turn'(?s) =
			if ( ( exists_{?h : hex} [ issue-general-retreat(?s, ?h) ] ) )
			then KronDelta(turn) else KronDelta(general-retreat-turn(?s));

		canceled-order'(?u) =
			if ( ( exists_{?h : hex} [ cancel-march-order(?u, ?h) ] ) )
			then KronDelta(true) else KronDelta(canceled-order(?u));

		night' =
			if ( control-phase-night-distribution ) then KronDelta(true)
			else if ( control-phase-day-start | activate-night-orders ) then KronDelta(false)
			else KronDelta(night);

		phase-command' =
			if ( control-phase-command ) then KronDelta(true)
			else if ( control-phase-night-distribution | control-phase-day-start ) then KronDelta(false)
			else KronDelta(phase-command);
		phase-night-distribution' =
			if ( control-phase-night-distribution ) then KronDelta(true)
			else if ( control-phase-command | control-phase-day-start | activate-night-orders ) then KronDelta(false)
			else KronDelta(phase-night-distribution);
		phase-day-start' =
			if ( control-phase-day-start ) then KronDelta(true)
			else if ( control-phase-command | control-phase-night-distribution ) then KronDelta(false)
			else KronDelta(phase-day-start);

		turn' = if ( advance-turn ) then KronDelta(turn + 1) else KronDelta(turn);

		die-roll' =
			if ( roll-d6 )
			then Discrete(die-face, @d1 : 1/6, @d2 : 1/6, @d3 : 1/6,
			                        @d4 : 1/6, @d5 : 1/6, @d6 : 1/6)
			else KronDelta(die-roll);
	};

	state-action-constraints {
		// r20.21 opening march order
		forall_{?u : unit, ?h : hex} [
			issue-march-order(?u, ?h) =>
				game-start ^ march-eligible(?u) ^ ( town(?h) | bridge-hex(?h) ) ^
				( forall_{?s : side} [ side-of(?u, ?s) => ~used-start-order(?s) ] ) ^
				~( exists_{?h2 : hex} [ march-order(?u, ?h2) ] ) ^ ~pending-march-order(?u, ?h)
		];

		// r20.42 night march order
		forall_{?u : unit, ?h : hex} [
			issue-night-march-order(?u, ?h) =>
				phase-night-distribution ^ march-eligible(?u) ^ ( town(?h) | bridge-hex(?h) ) ^
				( forall_{?s : side} [ side-of(?u, ?s) => ~used-night-order(?s) ] ) ^
				~pending-march-order(?u, ?h)
		];

		// activate-night-orders at the first day start
		activate-night-orders => phase-day-start;

		// r20.23 cancel march order
		forall_{?u : unit, ?h : hex} [
			cancel-march-order(?u, ?h) =>
				march-order(?u, ?h) ^ ~pending-march-order(?u, ?h) ^
				( adjacent-enemy(?u) | ( phase-command ^ in-command(?u) ) )
		];

		// r20.51 general retreat
		forall_{?s : side, ?h : hex} [
			issue-general-retreat(?s, ?h) =>
				( phase-command | phase-night-distribution ) ^ ~used-general-retreat(?s) ^
				retreat-target(?s, ?h)
		];

		// 20.51 release general retreat (per-unit conservative reading, NOTICE §1.5)
		forall_{?u : unit} [
			release-general-retreat(?u) =>
				( exists_{?s : side, ?h : hex} [
					general-retreat(?s, ?h) ^ side-of(?u, ?s) ^ ~low-morale(?u) ^
					in-command(?u) ^ ~general-retreat-exempt(?u) ^
					( adjacent-enemy(?u) | ( turn > general-retreat-turn(?s) ) )
				] )
		];

		control-phase-command => ~phase-command;
		control-phase-night-distribution => ~phase-night-distribution;
		control-phase-day-start => ~phase-day-start;

		// 20.5 invariants: used flag only after issuing; exempt units follow a retreat
		forall_{?s : side} [ used-general-retreat(?s) => ( exists_{?h : hex} [ general-retreat(?s, ?h) ] ) ];
		forall_{?u : unit} [ general-retreat-exempt(?u) =>
			( exists_{?s : side, ?h : hex} [ general-retreat(?s, ?h) ^ side-of(?u, ?s) ] ) ];
	};

	reward =
		  ( if ( ( exists_{?u : unit, ?h : hex} [ issue-march-order(?u, ?h) | issue-night-march-order(?u, ?h) ] ) ) then 1 else 0 )
		+ ( if ( activate-night-orders ) then 1 else 0 )
		+ ( if ( ( exists_{?s : side, ?h : hex} [ issue-general-retreat(?s, ?h) ] ) ) then 2 else 0 )
		+ ( if ( ( exists_{?u : unit} [ release-general-retreat(?u) ] ) ) then 1 else 0 );
}

non-fluents march-orders-20-nf {
	domain = march-orders-20;
	objects {
		unit : { red-inf, red-cav, blue-inf };
		hex : { h1, h2, h3 };
		side : { red, blue };
	};
	non-fluents {
		side-of(red-inf, red);
		side-of(red-cav, red);
		side-of(blue-inf, blue);
		march-eligible(red-inf);
		march-eligible(red-cav);
		march-eligible(blue-inf);
		town(h1);
		bridge-hex(h2);
		retreat-target(red, h3);
		retreat-target(blue, h1);
		in-command(red-inf);
		in-command(red-cav);
	};
}

instance march-orders-20-pilot {
	domain = march-orders-20;
	non-fluents = march-orders-20-nf;
	init-state {
		game-start = true;
		phase-command = true;
		phase-night-distribution = false;
		phase-day-start = false;
		night = false;
		turn = 1;
		general-retreat-turn(red) = 0;
		general-retreat-turn(blue) = 0;
		die-roll = @d1;
	};
	max-nondef-actions = 1;
	horizon = 6;
	discount = 1.0;
}
