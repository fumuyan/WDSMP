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
# 16-vedettes 多方言规则源

;; 【规则】16-vedettes 领域声明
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
    (ezoc__vedettes ?h - hex)
    (full-strength ?u - unit)
    (in-pool ?u - unit)
    (light-cavalry ?u - unit)
    (mixed-vedette ?c - unit)
    (parent ?v - unit ?c - unit)
    (phase-move)
    (phase-reorg)
    (reduced ?u - unit)
    (vedette ?u - unit)
      (can-reassemble ?c - unit ?h - hex)
)

;; 【规则】16-vedettes 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：数值声明：本章使用的数值函数。
(:functions
    (mp ?u - unit)
  )

;; 【规则】16-vedettes action — 守卫单位在池中，创建时把其所属侦骑从池中放到地图，再集结时相反。 / 规则 r16.1.1.1
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：守卫单位在池中，创建时把其所属侦骑从池中放到地图，再集结时相反。
(:action create-vedettes
    :parameters (?c - unit ?h - hex)
    :precondition (and
      (phase-reorg)
      (light-cavalry ?c)
      (not (mixed-vedette ?c))
      (full-strength ?c)
      (not (reduced ?c))
      (at ?c ?h)
    )
    :effect (and
      ; 轻骑兵单位移出地图，放入完整战斗力放置栏
      (not (at ?c ?h))
      (in-pool ?c)
      ; 其所属侦骑从池中放到原位置（数量 = 侦骑值）
      (forall (?v - unit)
        (when (and (vedette ?v) (parent ?v ?c) (in-pool ?v))
          (and (not (in-pool ?v)) (at ?v ?h))))
    )
  )

;; 【规则】16-vedettes action — 移动点数继续移动；不在敌方控制区；任一侦骑接受指挥则母单位接受指挥。 / 规则 r16.1.2.1
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：移动点数继续移动；不在敌方控制区；任一侦骑接受指挥则母单位接受指挥。
(:action reassemble
    :parameters (?c - unit ?h - hex ?v0 - vedette)
    :precondition (and
      (phase-move)
      (not (mixed-vedette ?c))
      (in-pool ?c)
      (at ?v0 ?h)
      (vedette ?v0)
      (parent ?v0 ?c)
      (>= (mp ?v0) 1)                     ; 整堆 +1 MP
      (not (ezoc__vedettes ?h))           ; 不能在敌方控制区中
      ; 同一母单位仍在地图上的侦骑必须都在这一格，才构成“整堆”
      (forall (?v - unit)
        (imply (and (vedette ?v) (parent ?v ?c) (not (in-pool ?v)))
               (at ?v ?h)))
    )
    :effect (and
      (not (in-pool ?c))
      (at ?c ?h)
      ; 母单位继承侦骑堆叠的剩余移动点数（整堆共花 1 MP）
      (assign (mp ?c) (- (mp ?v0) 1))
      ; 侦骑移出地图、回到池中
      (forall (?v - unit)
        (when (and (vedette ?v) (parent ?v ?c) (at ?v ?h))
          (and (not (at ?v ?h)) (in-pool ?v))))
      ; 任一侦骑接受指挥，则再集结后的轻骑兵接受指挥
      (when (exists (?v - unit)
              (and (vedette ?v) (parent ?v ?c) (accepted ?v)))
            (accepted ?c))
    )
  )

;; 【规则】16-vedettes action — 混合类型单位是“完整面/减损面”双面单位：完整面阶段有侦骑值； / 在重组环节把完整面翻到减损面，并把相应数量侦骑放到原格。
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：混合类型单位是“完整面/减损面”双面单位：完整面阶段有侦骑值；在重组环节把完整面翻到减损面，并把相应数量侦骑放到原格。
(:action create-mixed-vedettes
    :parameters (?c - unit ?h - hex)
    :precondition (and
      (phase-reorg)
      (mixed-vedette ?c)
      (full-strength ?c)
      (not (reduced ?c))
      (at ?c ?h)
    )
    :effect (and
      (not (full-strength ?c))
      (reduced ?c)
      (forall (?v - unit)
        (when (and (vedette ?v) (parent ?v ?c) (in-pool ?v))
          (and (not (in-pool ?v)) (at ?v ?h))))
    )
  )

;; 【规则】16-vedettes action — 移动阶段中，与相应数量侦骑堆叠在同一格且不在敌方控制区时，翻回 / 完整面，并把侦骑移出地图。
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：移动阶段中，与相应数量侦骑堆叠在同一格且不在敌方控制区时，翻回；完整面，并把侦骑移出地图。
(:action reassemble-mixed-vedettes
    :parameters (?c - unit ?h - hex ?v0 - vedette)
    :precondition (and
      (phase-move)
      (mixed-vedette ?c)
      (reduced ?c)
      (at ?c ?h)
      (at ?v0 ?h)
      (vedette ?v0)
      (parent ?v0 ?c)
      (not (ezoc__vedettes ?h))
      ; 仍在地图上的同母侦骑必须全部位于该格
      (forall (?v - unit)
        (imply (and (vedette ?v) (parent ?v ?c) (not (in-pool ?v)))
               (at ?v ?h)))
    )
    :effect (and
      (not (reduced ?c))
      (full-strength ?c)
      (forall (?v - unit)
        (when (and (vedette ?v) (parent ?v ?c) (at ?v ?h))
          (and (not (at ?v ?h)) (in-pool ?v))))
      (when (exists (?v - unit)
              (and (vedette ?v) (parent ?v ?c) (accepted ?v)))
            (accepted ?c))
    )
  )

;; 【规则】16-vedettes 认知层 — 侦骑位置/接受指挥/池状态的观察与公告
;; 【方言】[认知] E-PDDL
;; 【代码】
;; 规则主干：侦骑位置/接受指挥/池状态的观察与公告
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
;   - accepted / in-pool / at / full-strength / reduced 是状态事实；侦骑是双方的侦察单位，
;     本块用 sensing 观察侦骑位置与是否在池中，用 announcement 公告接受指挥。
;   - 16.22/16.24 的侦骑堆叠与结果传播依赖动态堆叠身份（NOTICE §2.2 标记）。
;   - 16.12 与 16.22 的暂态超堆叠窗口未定义（NOTICE §1.1 悬置，保守解释：
;     允许 16.12 整堆再集结时处理 4 个以上侦骑，3-stacking 在阶段末检查上限；不写 [不可落域]）。
;   - 16.26 与 12.34 的“无法撤退”处置口径未定（NOTICE §1.2 悬置，保守解释：
;     先 eliminated，再由 22.25 vedette-to-waiting 转入等待回复栏；不写 [不可落域]）。
;; 【不可落域】16.22 :: 侦骑同格最多 3 个与“整堆”需要动态堆叠集合与基数，E-PDDL 固定对象模型没有一等堆叠对象 :: NOTICE 2.2
;; 【不可落域】16.24 :: 与参战战斗单位同格的侦骑承受同一战斗结果（同格传播）需要动态堆叠身份与集合聚合，E-PDDL 无法完整表达 :: NOTICE 2.2
(:action announce-vedette-accepted
  :act_type announcement
  :parameters (?i - agent ?c - unit)
  :precondition (and
    (accepted ?c)
    ([?i] (accepted ?c)))
  :effect (accepted ?c)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action sense-vedette-position
  :act_type sensing
  :parameters (?i - agent ?v - vedette ?h - hex)
  :precondition (and
    (vedette ?v)
    (at ?v ?h)
    ([?i] (phase-move)))
  :effect (at ?v ?h)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action sense-vedette-pool
  :act_type sensing
  :parameters (?i - agent ?v - unit)
  :precondition (and
    (vedette ?v)
    ([?i] (phase-reorg)))
  :effect (in-pool ?v)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
; ============================================================

;; 【规则】r16.1.1.1 创建侦骑与 r16.1.2.1 再集结（红蓝双方 agent 版）
;; 【方言】[多智] MA-PDDL
;; 【代码】
;; 规则主干：r16.1.1.1 创建侦骑与 r16.1.2.1 再集结（红蓝双方 agent 版）
; MA-PDDL 确定性档（含 :numeric-fluents）。
; NOTICE §1.1 悬置：16.12/16.22 的 4 个以上侦骑暂态超堆叠窗口未定义（沿用保守解释）。
; NOTICE §1.2 悬置：16.26/12.34 无法撤退的处置口径未定（沿用保守解释）。
(:agents red blue)

(:action create-vedettes-red
  :agent red
  :parameters (?c - unit ?h - hex)
  :precondition (and
    (phase-reorg)
    (light-cavalry ?c)
    (not (mixed-vedette ?c))
    (full-strength ?c)
    (not (reduced ?c))
    (at ?c ?h)
  )
  :effect (and
    (not (at ?c ?h))
    (in-pool ?c)
    (forall (?v - unit)
      (when (and (vedette ?v) (parent ?v ?c) (in-pool ?v))
        (and (not (in-pool ?v)) (at ?v ?h))))
  )
)

(:action create-vedettes-blue
  :agent blue
  :parameters (?c - unit ?h - hex)
  :precondition (and
    (phase-reorg)
    (light-cavalry ?c)
    (not (mixed-vedette ?c))
    (full-strength ?c)
    (not (reduced ?c))
    (at ?c ?h)
  )
  :effect (and
    (not (at ?c ?h))
    (in-pool ?c)
    (forall (?v - unit)
      (when (and (vedette ?v) (parent ?v ?c) (in-pool ?v))
        (and (not (in-pool ?v)) (at ?v ?h))))
  )
)

(:action reassemble-red
  :agent red
  :parameters (?c - unit ?h - hex ?v0 - vedette)
  :precondition (and
    (phase-move)
    (not (mixed-vedette ?c))
    (in-pool ?c)
    (at ?v0 ?h)
    (vedette ?v0)
    (parent ?v0 ?c)
    (>= (mp ?v0) 1)
    (not (ezoc__vedettes ?h))
    (forall (?v - unit)
      (imply (and (vedette ?v) (parent ?v ?c) (not (in-pool ?v)))
             (at ?v ?h)))
  )
  :effect (and
    (not (in-pool ?c))
    (at ?c ?h)
    (assign (mp ?c) (- (mp ?v0) 1))
    (forall (?v - unit)
      (when (and (vedette ?v) (parent ?v ?c) (at ?v ?h))
        (and (not (at ?v ?h)) (in-pool ?v))))
    (when (exists (?v - unit)
            (and (vedette ?v) (parent ?v ?c) (accepted ?v)))
          (accepted ?c))
  )
)

(:action reassemble-blue
  :agent blue
  :parameters (?c - unit ?h - hex ?v0 - vedette)
  :precondition (and
    (phase-move)
    (not (mixed-vedette ?c))
    (in-pool ?c)
    (at ?v0 ?h)
    (vedette ?v0)
    (parent ?v0 ?c)
    (>= (mp ?v0) 1)
    (not (ezoc__vedettes ?h))
    (forall (?v - unit)
      (imply (and (vedette ?v) (parent ?v ?c) (not (in-pool ?v)))
             (at ?v ?h)))
  )
  :effect (and
    (not (in-pool ?c))
    (at ?c ?h)
    (assign (mp ?c) (- (mp ?v0) 1))
    (forall (?v - unit)
      (when (and (vedette ?v) (parent ?v ?c) (at ?v ?h))
        (and (not (at ?v ?h)) (in-pool ?v))))
    (when (exists (?v - unit)
            (and (vedette ?v) (parent ?v ?c) (accepted ?v)))
          (accepted ?c))
  )
)

;; 【不可落域】16.22 :: 侦骑堆叠上限与同格结果传播依赖动态堆叠身份/集合聚合，MA-PDDL 只能用 parent/in-pool 谓词近似 :: NOTICE 2.2
;; 【不可落域】16.24 :: 侦骑承受同格战斗结果（12 的结果传播）依赖同格堆叠身份 :: NOTICE 2.2

;; 【规则】16.12/16.21/16.24 再集结准入：can-reassemble 要求母单位在池中、非混合单位、所在格无敌方控制区，且地图上的同母侦骑全部聚集在该格。
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：16.12/16.21/16.24 再集结准入：can-reassemble 要求母单位在池中、非混合单位、所在格无敌方控制区，且地图上的同母侦骑全部聚集在该格。
(:derived (can-reassemble ?c - unit ?h - hex)
    (and
      (in-pool ?c)
      (light-cavalry ?c)
      (not (mixed-vedette ?c))
      (not (ezoc__vedettes ?h))
      (exists (?v - unit)
        (and (vedette ?v) (parent ?v ?c) (at ?v ?h) (not (in-pool ?v))))))

;; 【规则】16.2 侦骑池与地图互斥；地图上的侦骑必有位置；减损面的混合单位不处于完整面。16.22 的三骑上限与 16.12 暂态例外属阶段末控制层检查（NOTICE §1.1 悬置）。
;; 【方言】[约束] PDDL3
;; 【代码】
;; 规则主干：16.2 侦骑池与地图互斥；地图上的侦骑必有位置；减损面的混合单位不处于完整面。16.22 的三骑上限与 16.12 暂态例外属阶段末控制层检查（NOTICE §1.1 悬置）。
(:constraints
  (and
    (always (forall (?v - unit)
      (imply (in-pool ?v) (not (exists (?h - hex) (at ?v ?h))))))
    (always (forall (?v - unit)
      (imply (and (vedette ?v) (not (in-pool ?v))) (exists (?h - hex) (at ?v ?h)))))
    (always (forall (?c - unit)
      (imply (reduced ?c) (not (full-strength ?c)))))))

;; 【规则】16 侦骑相关检定（8.3 侦察表/16.24 结果传播）的随机性由控制层掷 D6：本动作在地图上的侦骑上枚举骰面；具体查表与结果由控制层消费（NOTICE §2.8/§5.3）。
;; 【方言】[随机] PPDDL
;; 【代码】
;; 规则主干：16 侦骑相关检定（8.3 侦察表/16.24 结果传播）的随机性由控制层掷 D6：本动作在地图上的侦骑上枚举骰面；具体查表与结果由控制层消费（NOTICE §2.8/§5.3）。
(:action roll-vedette-die
    :parameters (?v - unit)
    :precondition (and (phase-move) (vedette ?v) (not (in-pool ?v)))
    :effect (probabilistic
      (/ 1 6) (roll-face r1 d1)
      (/ 1 6) (roll-face r2 d2)
      (/ 1 6) (roll-face r3 d3)
      (/ 1 6) (roll-face r4 d4)
      (/ 1 6) (roll-face r5 d5)
      (/ 1 6) (roll-face r6 d6)
    )
  )

;; 【规则】16.12 再集结：PDDL+ 用 1 时间单位的 durative-action 表示整堆再集结，条件/效果与数值版 reassemble 一致（MP 继承在结束时结算）。
;; 【方言】[连续] PDDL+
;; 【代码】
;; 规则主干：16.12 再集结：PDDL+ 用 1 时间单位的 durative-action 表示整堆再集结，条件/效果与数值版 reassemble 一致（MP 继承在结束时结算）。
(:durative-action timed-reassemble
    :parameters (?c - unit ?h - hex ?v0 - vedette)
    :duration (= ?duration 1)
    :condition (and
      (at start (phase-move))
      (at start (not (mixed-vedette ?c)))
      (at start (in-pool ?c))
      (at start (at ?v0 ?h))
      (at start (vedette ?v0))
      (at start (parent ?v0 ?c))
      (at start (>= (mp ?v0) 1))
      (at start (not (ezoc__vedettes ?h)))
      (at start (forall (?v - unit)
        (imply (and (vedette ?v) (parent ?v ?c) (not (in-pool ?v)))
               (at ?v ?h))))
      (over all (phase-move)))
    :effect (and
      (at end (not (in-pool ?c)))
      (at end (at ?c ?h))
      (at end (assign (mp ?c) (- (mp ?v0) 1)))
      (at end (forall (?v - unit)
        (when (and (vedette ?v) (parent ?v ?c) (at ?v ?h))
          (and (not (at ?v ?h)) (in-pool ?v)))))
      (at end (when
        (exists (?v - unit) (and (vedette ?v) (parent ?v ?c) (accepted ?v)))
        (accepted ?c))))
  )

;; 【规则】16-vedettes 行动层 HTN（HDDL 1.0）：侦骑创建/再集结、混合类型翻面与再集结
;; 【方言】[HDDL] 层次任务
;; 【代码】
;; 规则主干：16-vedettes 行动层 HTN（HDDL 1.0）：侦骑创建/再集结、混合类型翻面与再集结
; ------------------------------------------------------------
; 16-vedettes — HDDL 1.0（:typing :hierarchy :negative-preconditions）
; 输入谓词（问题数据/控制层预计算）：mp-ready、ezoc__vedettes、can-reassemble、
;   can-reassemble-mixed（同母侦骑是否全部位于该格的判定）。
; NOTICE §1.1 悬置：16.12/16.22 暂态超堆叠窗口未定义，本域按整堆再集结处理。
; ------------------------------------------------------------
(define (domain napoleon-vedettes-hddl)
  (:requirements :typing :hierarchy :negative-preconditions)
  (:types
    hex - object
    unit - object
  )
  (:predicates
    (phase-reorg)
    (phase-move)
    (at ?u - unit ?h - hex)
    (light-cavalry ?u - unit)
    (mixed-vedette ?u - unit)
    (full-strength ?u - unit)
    (reduced ?u - unit)
    (in-pool ?u - unit)
    (vedette ?u - unit)
    (parent ?v - unit ?c - unit)
    (accepted ?u - unit)
    (mp-ready ?v - unit)
    (ezoc__vedettes ?h - hex)
    (can-reassemble ?c - unit ?h - hex)
    (can-reassemble-mixed ?c - unit ?h - hex)
  )
  ;; 【不可落域】16.22 :: 无一等堆叠对象与动态集合聚合，侦骑堆叠上限与同格判定由问题数据/控制层预计算 :: NOTICE 2.2
  ;; 【不可落域】16.24 :: 无一等堆叠对象与动态集合聚合，侦骑结果传播依赖动态堆叠身份，由控制层给定 :: NOTICE 2.2
  (:tasks
    (create-vedettes-task ?c - unit ?v - unit ?h - hex)
    (reassemble-task ?c - unit ?h - hex ?v0 - unit)
    (create-mixed-task ?c - unit ?v - unit ?h - hex)
    (reassemble-mixed-task ?c - unit ?h - hex ?v0 - unit)
    (accepted-inherit-task ?c - unit ?v - unit)
    (vedette-reorg-phase ?c - unit ?h - hex)
    (vedette-move-phase ?c - unit ?h - hex)
  )
  (:action create-vedettes
    :parameters (?c - unit ?v - unit ?h - hex)
    :precondition (and
      (phase-reorg)
      (light-cavalry ?c)
      (not (mixed-vedette ?c))
      (full-strength ?c)
      (not (reduced ?c))
      (at ?c ?h)
      (vedette ?v)
      (parent ?v ?c)
      (in-pool ?v)
    )
    :effect (and
      (not (at ?c ?h))
      (in-pool ?c)
      (not (in-pool ?v))
      (at ?v ?h)
    )
  )
  (:action reassemble
    :parameters (?c - unit ?v0 - unit ?h - hex)
    :precondition (and
      (phase-move)
      (not (mixed-vedette ?c))
      (in-pool ?c)
      (at ?v0 ?h)
      (vedette ?v0)
      (parent ?v0 ?c)
      (mp-ready ?v0)
      (not (ezoc__vedettes ?h))
      (can-reassemble ?c ?h)
    )
    :effect (and
      (not (in-pool ?c))
      (at ?c ?h)
      (not (at ?v0 ?h))
      (in-pool ?v0)
    )
  )
  (:action create-mixed-vedettes
    :parameters (?c - unit ?v - unit ?h - hex)
    :precondition (and
      (phase-reorg)
      (mixed-vedette ?c)
      (full-strength ?c)
      (not (reduced ?c))
      (at ?c ?h)
      (vedette ?v)
      (parent ?v ?c)
      (in-pool ?v)
    )
    :effect (and
      (not (full-strength ?c))
      (reduced ?c)
      (not (in-pool ?v))
      (at ?v ?h)
    )
  )
  (:action reassemble-mixed-vedettes
    :parameters (?c - unit ?v0 - unit ?h - hex)
    :precondition (and
      (phase-move)
      (mixed-vedette ?c)
      (reduced ?c)
      (at ?c ?h)
      (at ?v0 ?h)
      (vedette ?v0)
      (parent ?v0 ?c)
      (not (ezoc__vedettes ?h))
      (can-reassemble-mixed ?c ?h)
    )
    :effect (and
      (not (reduced ?c))
      (full-strength ?c)
      (not (at ?v0 ?h))
      (in-pool ?v0)
    )
  )
  (:action inherit-accepted
    :parameters (?c - unit ?v - unit)
    :precondition (and (accepted ?v) (vedette ?v) (parent ?v ?c))
    :effect (accepted ?c)
  )
  (:method m-create-vedettes
    :parameters (?c - unit ?v - unit ?h - hex)
    :task (create-vedettes-task ?c ?v ?h)
    :precondition (and
      (phase-reorg)
      (light-cavalry ?c)
      (not (mixed-vedette ?c))
      (full-strength ?c)
      (not (reduced ?c))
      (at ?c ?h)
      (vedette ?v)
      (parent ?v ?c)
      (in-pool ?v)
    )
    :ordered-subtasks (and (t1 (create-vedettes ?c ?v ?h)))
  )
  (:method m-reassemble
    :parameters (?c - unit ?v0 - unit ?h - hex)
    :task (reassemble-task ?c ?h ?v0)
    :precondition (and
      (phase-move)
      (not (mixed-vedette ?c))
      (in-pool ?c)
      (at ?v0 ?h)
      (vedette ?v0)
      (parent ?v0 ?c)
      (mp-ready ?v0)
      (not (ezoc__vedettes ?h))
      (can-reassemble ?c ?h)
    )
    :ordered-subtasks (and (t1 (reassemble ?c ?v0 ?h)))
  )
  (:method m-create-mixed
    :parameters (?c - unit ?v - unit ?h - hex)
    :task (create-mixed-task ?c ?v ?h)
    :precondition (and
      (phase-reorg)
      (mixed-vedette ?c)
      (full-strength ?c)
      (not (reduced ?c))
      (at ?c ?h)
      (vedette ?v)
      (parent ?v ?c)
      (in-pool ?v)
    )
    :ordered-subtasks (and (t1 (create-mixed-vedettes ?c ?v ?h)))
  )
  (:method m-reassemble-mixed
    :parameters (?c - unit ?v0 - unit ?h - hex)
    :task (reassemble-mixed-task ?c ?h ?v0)
    :precondition (and
      (phase-move)
      (mixed-vedette ?c)
      (reduced ?c)
      (at ?c ?h)
      (at ?v0 ?h)
      (vedette ?v0)
      (parent ?v0 ?c)
      (not (ezoc__vedettes ?h))
      (can-reassemble-mixed ?c ?h)
    )
    :ordered-subtasks (and (t1 (reassemble-mixed-vedettes ?c ?v0 ?h)))
  )
  (:method m-accepted-inherit
    :parameters (?c - unit ?v - unit)
    :task (accepted-inherit-task ?c ?v)
    :precondition (and (accepted ?v) (vedette ?v) (parent ?v ?c))
    :ordered-subtasks (and (t1 (inherit-accepted ?c ?v)))
  )
  (:method m-vedette-reorg-phase
    :parameters (?c - unit ?v - unit ?h - hex)
    :task (vedette-reorg-phase ?c ?h)
    :precondition (and
      (phase-reorg)
      (light-cavalry ?c)
      (full-strength ?c)
      (at ?c ?h)
      (vedette ?v)
      (parent ?v ?c)
      (in-pool ?v)
    )
    :subtasks (and
      (t1 (create-vedettes-task ?c ?v ?h))
      (t2 (accepted-inherit-task ?c ?v))
    )
    :ordering (and (< t1 t2))
  )
  (:method m-vedette-move-phase
    :parameters (?c - unit ?v0 - unit ?h - hex)
    :task (vedette-move-phase ?c ?h)
    :precondition (and
      (phase-move)
      (in-pool ?c)
      (at ?v0 ?h)
      (vedette ?v0)
      (parent ?v0 ?c)
    )
    :ordered-subtasks (and (t1 (reassemble-task ?c ?h ?v0)))
  )
)

;; 【规则】16-vedettes — RDDL 2.0（IPPC 2011）自包含模型：创建/再集结/混合类型翻面（16.1/16.12）
;; 【方言】[随机] RDDL
;; 【代码】
// 规则主干：RDDL 2.0（IPPC 2011）自包含模型：创建/再集结/混合类型翻面（16.1/16.12）
// 16-vedettes — RDDL 2.0 (IPPC 2011) self-contained model
// source: domain/chapter/16-vedettes.rules.md
// r16.1.1.1 create-vedettes: in the reorganization phase a full-strength,
// non-mixed light-cavalry unit leaves the map into the pool and its vedettes
// leave the pool onto the map at the same hex (16.11/16.12).
// create-mixed-vedettes flips a full-strength mixed unit to its reduced side
// and releases its pooled vedettes at the hex.
// r16.1.2.1 reassemble: in the movement phase a pooled mother unit (non-mixed)
// reassembles with all of its on-map vedettes gathered at one hex (not in an
// enemy EZOC); the mother returns to that hex, inherits the vedette stack's
// remaining MP minus 1 (16.12), and the vedettes return to the pool.  If any
// vedette had accepted command, the reassembled mother accepts too.
// reassemble-mixed-vedettes flips a reduced mixed unit back to full strength.
// NOTICE §1.1 悬置：16.12/16.22 暂态超堆叠窗口未定；本模型不额外检查 16.22 的
// 3 骑上限（由 3-stacking / 控制层在阶段末检查）。
// NOTICE §5.1: EZOC (ezoc__vedettes) and parent relations are problem data.
// NOTICE §5.3: roll-vedette-die is the control-layer D6 entropy source used by
// the reconnaissance/result tables (8.3/16.24).
domain vedettes-16 {
	requirements = { reward-deterministic };

	types {
		unit : object;
		hex : object;
		die-face : { @d1, @d2, @d3, @d4, @d5, @d6 };
	};

	pvariables {
		light-cavalry(unit) : { non-fluent, bool, default = false };
		mixed-vedette(unit) : { non-fluent, bool, default = false };
		vedette(unit) : { non-fluent, bool, default = false };
		parent(unit, unit) : { non-fluent, bool, default = false };
		ezoc__vedettes(hex) : { non-fluent, bool, default = false };

		at(unit, hex) : { state-fluent, bool, default = false };
		in-pool(unit) : { state-fluent, bool, default = false };
		reduced(unit) : { state-fluent, bool, default = false };
		full-strength(unit) : { state-fluent, bool, default = false };
		accepted(unit) : { state-fluent, bool, default = false };
		mp(unit) : { state-fluent, real, default = 0.0 };
		phase-reorg : { state-fluent, bool, default = false };
		phase-move : { state-fluent, bool, default = false };
		die-roll : { state-fluent, die-face, default = @d1 };

		create-vedettes(unit, hex) : { action-fluent, bool, default = false };
		create-mixed-vedettes(unit, hex) : { action-fluent, bool, default = false };
		reassemble(unit, hex, unit) : { action-fluent, bool, default = false };
		reassemble-mixed-vedettes(unit, hex, unit) : { action-fluent, bool, default = false };
		control-begin-reorg : { action-fluent, bool, default = false };
		control-begin-move : { action-fluent, bool, default = false };
		roll-vedette-die : { action-fluent, bool, default = false };
	};

	cpfs {
		at'(?u, ?h) =
			if (
				( exists_{?v0 : unit} [ reassemble(?u, ?h, ?v0) | reassemble-mixed-vedettes(?u, ?h, ?v0) ] ) |
				( exists_{?c : unit} [
					( create-vedettes(?c, ?h) | create-mixed-vedettes(?c, ?h) ) ^
					parent(?u, ?c) ^ vedette(?u) ^ in-pool(?u)
				] )
			)
			then KronDelta(true)
			else if (
				create-vedettes(?u, ?h) |
				( at(?u, ?h) ^ ( exists_{?c : unit, ?v0 : unit} [
					( reassemble(?c, ?h, ?v0) | reassemble-mixed-vedettes(?c, ?h, ?v0) ) ^
					parent(?u, ?c) ^ vedette(?u)
				] ) )
			)
			then KronDelta(false)
			else KronDelta(at(?u, ?h));

		in-pool'(?u) =
			if ( ( exists_{?h : hex} [ create-vedettes(?u, ?h) ] ) ) then KronDelta(true)
			else if ( ( exists_{?h : hex, ?v0 : unit} [ reassemble(?u, ?h, ?v0) | reassemble-mixed-vedettes(?u, ?h, ?v0) ] ) ) then KronDelta(false)
			else if ( ( exists_{?c : unit, ?h : hex} [
			             ( create-vedettes(?c, ?h) | create-mixed-vedettes(?c, ?h) ) ^
			             parent(?u, ?c) ^ vedette(?u) ^ in-pool(?u) ] ) ) then KronDelta(false)
			else if ( ( exists_{?c : unit, ?h : hex, ?v0 : unit} [
			             ( reassemble(?c, ?h, ?v0) | reassemble-mixed-vedettes(?c, ?h, ?v0) ) ^
			             parent(?u, ?c) ^ vedette(?u) ^ at(?u, ?h) ] ) ) then KronDelta(true)
			else KronDelta(in-pool(?u));

		full-strength'(?u) =
			if ( ( exists_{?h : hex} [ create-mixed-vedettes(?u, ?h) ] ) ) then KronDelta(false)
			else if ( ( exists_{?h : hex, ?v0 : unit} [ reassemble-mixed-vedettes(?u, ?h, ?v0) ] ) ) then KronDelta(true)
			else KronDelta(full-strength(?u));

		reduced'(?u) =
			if ( ( exists_{?h : hex} [ create-mixed-vedettes(?u, ?h) ] ) ) then KronDelta(true)
			else if ( ( exists_{?h : hex, ?v0 : unit} [ reassemble-mixed-vedettes(?u, ?h, ?v0) ] ) ) then KronDelta(false)
			else KronDelta(reduced(?u));

		accepted'(?u) =
			if ( ( ( exists_{?h : hex, ?v0 : unit} [ reassemble(?u, ?h, ?v0) | reassemble-mixed-vedettes(?u, ?h, ?v0) ] ) ) ^
			     ( exists_{?v : unit} [ vedette(?v) ^ parent(?v, ?u) ^ accepted(?v) ] ) )
			then KronDelta(true)
			else KronDelta(accepted(?u));

		// real-valued deterministic CPF: inherits the vedette stack's MP minus 1
		mp'(?u) =
			if ( ( exists_{?h : hex, ?v0 : unit} [ reassemble(?u, ?h, ?v0) ] ) )
			then ( sum_{?h : hex} [ sum_{?v0 : unit} [
				if ( reassemble(?u, ?h, ?v0) ) then ( mp(?v0) - 1.0 ) else 0.0
			] ] )
			else mp(?u);

		phase-reorg' =
			if ( control-begin-reorg ) then KronDelta(true)
			else if ( control-begin-move ) then KronDelta(false)
			else KronDelta(phase-reorg);
		phase-move' =
			if ( control-begin-move ) then KronDelta(true)
			else if ( control-begin-reorg ) then KronDelta(false)
			else KronDelta(phase-move);

		die-roll' =
			if ( roll-vedette-die )
			then Discrete(die-face, @d1 : 1/6, @d2 : 1/6, @d3 : 1/6,
			                        @d4 : 1/6, @d5 : 1/6, @d6 : 1/6)
			else KronDelta(die-roll);
	};

	state-action-constraints {
		// r16.1.1.1 create-vedettes (non-mixed light cavalry leaves the map)
		forall_{?c : unit, ?h : hex} [
			create-vedettes(?c, ?h) =>
				phase-reorg ^ light-cavalry(?c) ^ ~mixed-vedette(?c) ^
				full-strength(?c) ^ ~reduced(?c) ^ at(?c, ?h)
		];
		forall_{?c : unit, ?h : hex} [
			create-mixed-vedettes(?c, ?h) =>
				phase-reorg ^ mixed-vedette(?c) ^ full-strength(?c) ^ ~reduced(?c) ^ at(?c, ?h)
		];

		// r16.1.2.1 reassemble: pooled mother, all on-map vedettes gathered, no EZOC
		forall_{?c : unit, ?h : hex, ?v0 : unit} [
			reassemble(?c, ?h, ?v0) =>
				phase-move ^ ~mixed-vedette(?c) ^ in-pool(?c) ^
				at(?v0, ?h) ^ vedette(?v0) ^ parent(?v0, ?c) ^ ( mp(?v0) >= 1.0 ) ^
				~ezoc__vedettes(?h) ^
				( forall_{?v : unit} [
					( vedette(?v) ^ parent(?v, ?c) ^ ~in-pool(?v) ) => at(?v, ?h)
				] )
		];
		forall_{?c : unit, ?h : hex, ?v0 : unit} [
			reassemble-mixed-vedettes(?c, ?h, ?v0) =>
				phase-move ^ mixed-vedette(?c) ^ reduced(?c) ^ at(?c, ?h) ^
				at(?v0, ?h) ^ vedette(?v0) ^ parent(?v0, ?c) ^
				~ezoc__vedettes(?h) ^
				( forall_{?v : unit} [
					( vedette(?v) ^ parent(?v, ?c) ^ ~in-pool(?v) ) => at(?v, ?h)
				] )
		];

		control-begin-reorg => ~phase-reorg;
		control-begin-move => ~phase-move;
		roll-vedette-die =>
			phase-move ^ ( exists_{?v : unit, ?h : hex} [ vedette(?v) ^ at(?v, ?h) ^ ~in-pool(?v) ] );

		// 16.2 invariants: pool and map are exclusive; mixed reduced implies not full-strength
		forall_{?u : unit} [ in-pool(?u) => ~( exists_{?h : hex} [ at(?u, ?h) ] ) ];
		forall_{?u : unit} [ reduced(?u) => ~full-strength(?u) ];
	};

	reward = ( if ( ( exists_{?c : unit, ?h : hex} [
		create-vedettes(?c, ?h) | create-mixed-vedettes(?c, ?h) |
		( exists_{?v0 : unit} [ reassemble(?c, ?h, ?v0) | reassemble-mixed-vedettes(?c, ?h, ?v0) ] )
	] ) ) then 1 else 0 );
}

non-fluents vedettes-16-nf {
	domain = vedettes-16;
	objects {
		unit : { red-lc1, red-lc2, red-ved1, red-ved2 };
		hex : { h1, h2 };
	};
	non-fluents {
		light-cavalry(red-lc1);
		light-cavalry(red-lc2);
		vedette(red-ved1);
		vedette(red-ved2);
		parent(red-ved1, red-lc1);
		parent(red-ved2, red-lc2);
	};
}

instance vedettes-16-pilot {
	domain = vedettes-16;
	non-fluents = vedettes-16-nf;
	init-state {
		at(red-lc1, h1);
		in-pool(red-ved1) = true;
		in-pool(red-lc2) = true;
		at(red-ved2, h2);
		full-strength(red-lc1) = true;
		full-strength(red-lc2) = true;
		mp(red-ved2) = 2.0;
		phase-reorg = true;
		phase-move = false;
		die-roll = @d1;
	};
	max-nondef-actions = 1;
	horizon = 5;
	discount = 1.0;
}
