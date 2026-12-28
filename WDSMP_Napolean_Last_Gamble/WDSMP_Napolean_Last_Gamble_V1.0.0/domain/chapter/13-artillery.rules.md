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
# 13-artillery 多方言规则源

;; 【规则】13-artillery 领域声明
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
    (bridge-edge ?h1 ?h2 - hex)
    (frozen-edge ?h1 ?h2 - hex)
    (river-edge ?h1 ?h2 - hex)
    (orchard ?h - hex)
    (town ?h - hex)
    (leader ?u - unit)
    (low-morale-unit ?u - unit)
    (bombarded-unit ?u - unit)
    (phase-bombard-start)
    (adjacent ?h1 ?h2 - hex)
    (artillery ?u - unit)
    (at ?u - unit ?h - hex)
    (bomb-result ?h - hex ?r - result)
    (bomb-table ?c - column ?d - roll ?r - result)
    (bombarded ?h - hex)
    (castle ?h - hex)
    (enemy-occupied ?h - hex)
    (bombard-forbidden)
    (fire-bombard-forbidden ?h - hex)
    (ezoc__artillery ?h - hex)
    (los ?h1 ?h2 - hex)
    (phase-bombard)
    (phase-reaction)
    (road-march ?u - unit)
    (stacked-with ?u - unit ?v - unit)
    (woods ?h - hex)
      (can-bombard ?u - unit ?ht - hex)
)

;; 【规则】13-artillery 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：数值声明：本章使用的数值函数。
(:functions
    (av ?u - unit)
    (distance ?h1 ?h2)
  )

;; 【规则】13-artillery action — 问题文件；动作只负责“查表 + 落结果”。 / 13.1：炮击阶段开始时清除本阶段的逐单位炮击/逐格炮击标记
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 规则主干：问题文件；动作只负责“查表 + 落结果”。13.1：炮击阶段开始时清除本阶段的逐单位炮击/逐格炮击标记
(:action begin-bombard-phase
    :parameters ()
    :precondition (phase-bombard-start)
    :effect (and
      (not (phase-bombard-start))
      (forall (?u - unit) (not (bombarded-unit ?u)))
      (forall (?h - hex) (not (bombarded ?h)))
    )
  )

;; 【规则】13-artillery action — 规则 r13.3.1.1
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：13.3.1.1 炮击：判定距离、视线与射界，查炮击表后落结果。
(:action bombard
    :parameters (?u - unit ?h ?ht - hex ?c - column ?d - roll ?res - result)
    :precondition (and
      (phase-bombard)
      (not (bombard-forbidden))
      (not (fire-bombard-forbidden ?h))
      (not (fire-bombard-forbidden ?ht))
      (artillery ?u)
      (at ?u ?h)
      (enemy-occupied ?ht)
      ; 13.2：距离 2 或 3 格（跨无桥未冻结河流的炮击例外，未展开）
      (or (= (distance ?h ?ht) 2) (= (distance ?h ?ht) 3)
          (and (river-edge ?h ?ht) (not (frozen-edge ?h ?ht)) (not (bridge-edge ?h ?ht))))
      ; 13.34：视线
      (los ?h ?ht)
      ; 13.32：炮兵在果园/树林中不能炮击
      (not (woods ?h)) (not (orchard ?h))
      ; 13.32/13.33：果园、树林、城堡不能炮击；相邻不能炮击；3 格目标不能在城镇
      (not (woods ?ht))
      (not (orchard ?ht))
      (not (castle ?ht))
      (not (and (= (distance ?h ?ht) 3) (town ?ht)))
      (not (adjacent ?h ?ht))
      ; 13.32：道路行军不能炮击
      (not (road-march ?u))
      (not (bombarded-unit ?u))
      ; 13.32：孤立于敌方控制区不能炮击
      (or (not (ezoc__artillery ?h))
          (exists (?v - unit) (stacked-with ?u ?v)))
      ; 13.33：同格一阶段只炮击一次
      (not (bombarded ?ht))
      ; 13.37：查炮击表
      (bomb-table ?c ?d ?res)
    )
    :effect (and
      (bombarded ?ht)
      (bombarded-unit ?u)
      (bomb-result ?ht ?res)
    )
  )

;; 【规则】13-artillery action — 若目标无视线或孤立于 EZOC，则不减。此处的战斗力修正折进 strength。 / 规则 r13.5.1
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：若目标无视线或孤立于 EZOC，则不减。此处的战斗力修正折进 strength。
(:action counter-battery
    :parameters (?u - unit ?h ?ht - hex ?c - column ?d - roll ?res - result)
    :precondition (and
      (phase-reaction)
      (not (bombard-forbidden))
      (not (fire-bombard-forbidden ?h))
      (not (fire-bombard-forbidden ?ht))
      (artillery ?u)
      (at ?u ?h)
      (enemy-occupied ?ht)
      (or (= (distance ?h ?ht) 2) (= (distance ?h ?ht) 3))
      (los ?h ?ht)
      (not (bombarded ?ht))
      (not (bombarded-unit ?u))
      (bomb-table ?c ?d ?res)
    )
    :effect (and
      (bombarded ?ht)
      (bombarded-unit ?u)
      (bomb-result ?ht ?res)
    )
  )

;; 【规则】13-artillery action — Dr 结果可改为 1R：领军单位做主动性检定，通过则减 1 级、不撤退。 / 规则 r13.3.9.1
;; 【方言】[随机] PPDDL；[数值] PDDL2.1
;; 【代码】
;; 规则主干：Dr 结果可改为 1R：领军单位做主动性检定，通过则减 1 级、不撤退。
(:action hold-ground
    :parameters (?u - unit ?ht - hex)
    :precondition (and
      (bomb-result ?ht Dr)
      (at ?u ?ht)
      (leader ?u)
      (not (low-morale-unit ?u))
    )
    :effect (probabilistic
      (/ (av ?u) 6)
      (and (not (bomb-result ?ht Dr)) (bomb-result ?ht R1))
      (- 1 (/ (av ?u) 6))
      (bomb-result ?ht Dr)
    )
  )

;; 【规则】13-artillery action — 21.2：低士气领军单位的坚守阵地检定 AV -1
;; 【方言】[随机] PPDDL；[数值] PDDL2.1
;; 【代码】
;; 规则主干：21.2：低士气领军单位的坚守阵地检定 AV -1
(:action hold-ground-low-morale
    :parameters (?u - unit ?ht - hex)
    :precondition (and
      (bomb-result ?ht Dr)
      (at ?u ?ht)
      (leader ?u)
      (low-morale-unit ?u)
    )
    :effect (probabilistic
      (/ (- (av ?u) 1) 6)
      (and (not (bomb-result ?ht Dr)) (bomb-result ?ht R1))
      (- 1 (/ (- (av ?u) 1) 6))
      (bomb-result ?ht Dr)
    )
  )

;; 【规则】13-artillery 认知层 — 炮击/反击的观察与结果公告
;; 【方言】[认知] E-PDDL
;; 【代码】
;; 规则主干：炮击/反击的观察与结果公告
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
;   - bombarded / bombarded-unit / bombard-forbidden 是状态事实；
;     本块用 sensing 观察炮击结果与是否禁止炮击，用 announcement 公告被炮击格。
;   - 13.1 炮击阶段开始/13.38 结果执行的自动流程由控制层阶段信号驱动（NOTICE §2.7 标记）。
;   - 13.5 反炮兵减半与 13.35–13.37 炮击战斗力/距离/天气修正需要取整与派生数值
;     （NOTICE §2.3 标记）。
;   - 13.3 炮击掷骰（bomb-table 查表）是随机结果（NOTICE §2.8 标记）。
; 悬置: 本章无新增自然语言歧义。
;; 【不可落域】13.1 :: 炮击阶段开始与逐单位/逐格炮击标记的自动清除由控制层阶段信号驱动，E-PDDL 没有自动事件引擎 :: NOTICE 2.7
;; 【不可落域】13.3 :: 炮击掷骰与 bomb-table 查表是随机结果，E-PDDL 没有概率效果，只能由控制层提供 :: NOTICE 2.8
;; 【不可落域】13.5 :: 反炮兵减半需要取整，E-PDDL 数值语言没有 floor/ceil 与派生数值函数 :: NOTICE 2.3
;; 【不可落域】13.35 :: 炮击战斗力修正需要倍率与取整，E-PDDL 数值语言无法精确表达 :: NOTICE 2.3
;; 【不可落域】13.36 :: 炮击距离修正需要取整/查表，E-PDDL 数值语言无法精确表达 :: NOTICE 2.3
;; 【不可落域】13.37 :: 炮击天气修正需要倍率与取整，E-PDDL 数值语言无法精确表达 :: NOTICE 2.3
;; 【不可落域】13.38 :: 炮击结果的自动执行顺序由控制层阶段信号驱动，E-PDDL 没有自动事件引擎 :: NOTICE 2.7
(:action announce-bombardment
  :act_type announcement
  :parameters (?i - agent ?h - hex)
  :precondition (and
    (bombarded ?h)
    ([?i] (bombarded ?h)))
  :effect (bombarded ?h)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action observe-bombard-result
  :act_type sensing
  :parameters (?i - agent ?u - unit ?h - hex)
  :precondition (and
    (phase-bombard)
    (at ?u ?h)
    ([?i] (phase-bombard)))
  :effect (bombarded-unit ?u)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action sense-bombard-permission
  :act_type sensing
  :parameters (?i - agent ?h - hex)
  :precondition (and
    (phase-bombard)
    ([?i] (phase-bombard)))
  :effect (bombard-forbidden)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
; ============================================================

;; 【规则】r13.3.1.1 炮击与 r13.5.1 反炮兵（红蓝双方 agent 版）；概率检定见 NOTICE 天花板
;; 【方言】[多智] MA-PDDL
;; 【代码】
;; 规则主干：r13.3.1.1 炮击与 r13.5.1 反炮兵（红蓝双方 agent 版）；概率检定见 NOTICE 天花板
; MA-PDDL 确定性档（含 :numeric-fluents）。[经典] bombard / counter-battery 为 agent-neutral
; 共享动作；下面给出红/蓝双方 agent 版。
(:agents red blue)

(:action bombard-red
  :agent red
  :parameters (?u - unit ?h ?ht - hex ?c - column ?d - roll ?res - result)
  :precondition (and
    (phase-bombard)
    (not (bombard-forbidden))
    (not (fire-bombard-forbidden ?h))
    (not (fire-bombard-forbidden ?ht))
    (artillery ?u)
    (at ?u ?h)
    (enemy-occupied ?ht)
    (or (= (distance ?h ?ht) 2) (= (distance ?h ?ht) 3)
        (and (river-edge ?h ?ht) (not (frozen-edge ?h ?ht)) (not (bridge-edge ?h ?ht))))
    (los ?h ?ht)
    (not (woods ?h)) (not (orchard ?h))
    (not (woods ?ht))
    (not (orchard ?ht))
    (not (castle ?ht))
    (not (and (= (distance ?h ?ht) 3) (town ?ht)))
    (not (adjacent ?h ?ht))
    (not (road-march ?u))
    (not (bombarded-unit ?u))
    (or (not (ezoc__artillery ?h))
        (exists (?v - unit) (stacked-with ?u ?v)))
    (not (bombarded ?ht))
    (bomb-table ?c ?d ?res)
  )
  :effect (and
    (bombarded ?ht)
    (bombarded-unit ?u)
    (bomb-result ?ht ?res)
  )
)

(:action bombard-blue
  :agent blue
  :parameters (?u - unit ?h ?ht - hex ?c - column ?d - roll ?res - result)
  :precondition (and
    (phase-bombard)
    (not (bombard-forbidden))
    (not (fire-bombard-forbidden ?h))
    (not (fire-bombard-forbidden ?ht))
    (artillery ?u)
    (at ?u ?h)
    (enemy-occupied ?ht)
    (or (= (distance ?h ?ht) 2) (= (distance ?h ?ht) 3)
        (and (river-edge ?h ?ht) (not (frozen-edge ?h ?ht)) (not (bridge-edge ?h ?ht))))
    (los ?h ?ht)
    (not (woods ?h)) (not (orchard ?h))
    (not (woods ?ht))
    (not (orchard ?ht))
    (not (castle ?ht))
    (not (and (= (distance ?h ?ht) 3) (town ?ht)))
    (not (adjacent ?h ?ht))
    (not (road-march ?u))
    (not (bombarded-unit ?u))
    (or (not (ezoc__artillery ?h))
        (exists (?v - unit) (stacked-with ?u ?v)))
    (not (bombarded ?ht))
    (bomb-table ?c ?d ?res)
  )
  :effect (and
    (bombarded ?ht)
    (bombarded-unit ?u)
    (bomb-result ?ht ?res)
  )
)

(:action counter-battery-red
  :agent red
  :parameters (?u - unit ?h ?ht - hex ?c - column ?d - roll ?res - result)
  :precondition (and
    (phase-reaction)
    (not (bombard-forbidden))
    (not (fire-bombard-forbidden ?h))
    (not (fire-bombard-forbidden ?ht))
    (artillery ?u)
    (at ?u ?h)
    (enemy-occupied ?ht)
    (or (= (distance ?h ?ht) 2) (= (distance ?h ?ht) 3))
    (los ?h ?ht)
    (not (bombarded ?ht))
    (not (bombarded-unit ?u))
    (bomb-table ?c ?d ?res)
  )
  :effect (and
    (bombarded ?ht)
    (bombarded-unit ?u)
    (bomb-result ?ht ?res)
  )
)

(:action counter-battery-blue
  :agent blue
  :parameters (?u - unit ?h ?ht - hex ?c - column ?d - roll ?res - result)
  :precondition (and
    (phase-reaction)
    (not (bombard-forbidden))
    (not (fire-bombard-forbidden ?h))
    (not (fire-bombard-forbidden ?ht))
    (artillery ?u)
    (at ?u ?h)
    (enemy-occupied ?ht)
    (or (= (distance ?h ?ht) 2) (= (distance ?h ?ht) 3))
    (los ?h ?ht)
    (not (bombarded ?ht))
    (not (bombarded-unit ?u))
    (bomb-table ?c ?d ?res)
  )
  :effect (and
    (bombarded ?ht)
    (bombarded-unit ?u)
    (bomb-result ?ht ?res)
  )
)

;; 【不可落域】13.5 :: 反炮兵减半、炮击战斗力/距离/天气修正需要比例与取整，MA-PDDL 无数值取整与派生数值 :: NOTICE 2.3
;; 【不可落域】r13.3.9.1 :: Dr 可改为 1R 的领军单位主动性检定 ((av ?u)/6) 为概率效果，MA-PDDL 确定性档不能表达 :: NOTICE 2.8
;; 【不可落域】13.1 :: 炮击阶段的开始与结果执行时点由控制层阶段驱动（begin-bombard-phase 消费 phase-bombard-start） :: NOTICE 2.7

;; 【规则】13.32/13.33/13.34 炮击可用性（纯逻辑部分）：can-bombard 汇总炮兵身份、敌方占据格、视线、地形限制、道路行军与孤立 EZOC。
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：13.32/13.33/13.34 炮击可用性（纯逻辑部分）：can-bombard 汇总炮兵身份、敌方占据格、视线、地形限制、道路行军与孤立 EZOC。
; 距离 2/3 及 3 格城镇禁令与 bomb-table 查表留在 bombard 动作的数值前置里（本块不使用数值，故只标 [派生]）。
(:derived (can-bombard ?u - unit ?ht - hex)
    (exists (?h - hex)
      (and
        (artillery ?u)
        (at ?u ?h)
        (enemy-occupied ?ht)
        (los ?h ?ht)
        (not (woods ?h))
        (not (orchard ?h))
        (not (woods ?ht))
        (not (orchard ?ht))
        (not (castle ?ht))
        (not (adjacent ?h ?ht))
        (not (road-march ?u))
        (or (not (ezoc__artillery ?h))
            (exists (?v - unit) (stacked-with ?u ?v))))))

;; 【规则】13.33/13.37/13.38：每个格至多一个炮击结果；已炮击格必有结果；逐单位炮击标记只落在炮兵上。
;; 【方言】[约束] PDDL3
;; 【代码】
;; 规则主干：13.33/13.37/13.38：每个格至多一个炮击结果；已炮击格必有结果；逐单位炮击标记只落在炮兵上。
(:constraints
  (and
    (always (forall (?h - hex ?r1 ?r2 - result)
      (imply (and (bomb-result ?h ?r1) (bomb-result ?h ?r2)) (= ?r1 ?r2))))
    (always (forall (?h - hex)
      (imply (bombarded ?h) (exists (?r - result) (bomb-result ?h ?r)))))
    (always (forall (?u - unit)
      (imply (bombarded-unit ?u) (artillery ?u))))))


;; 【规则】13.1 炮击阶段开始自动清空上一阶段的逐单位/逐格炮击标记：PDDL+ 事件消费 phase-bombard-start。
;; 【方言】[连续] PDDL+
;; 【代码】
;; 规则主干：13.1 炮击阶段开始自动清空上一阶段的逐单位/逐格炮击标记：PDDL+ 事件消费 phase-bombard-start。
(:event reset-bombard-phase
    :parameters ()
    :precondition (phase-bombard-start)
    :effect (and
      (not (phase-bombard-start))
      (forall (?u - unit) (not (bombarded-unit ?u)))
      (forall (?h - hex) (not (bombarded ?h))))
  )

;; 【规则】13-artillery 行动层 HTN（HDDL 1.0）：炮击阶段开始、炮击、反炮兵、坚守阵地
;; 【方言】[HDDL] 层次任务
;; 【代码】
;; 规则主干：13-artillery 行动层 HTN（HDDL 1.0）：炮击阶段开始、炮击、反炮兵、坚守阵地
; ------------------------------------------------------------
; 13-artillery — HDDL 1.0（:typing :hierarchy :negative-preconditions）
; 输入谓词（问题数据/控制层预计算）：can-bombard、can-counter-battery（含 13.2 距离 2 或 3 格、
;   13.34 视线、13.32/13.33 地形与状态限制的判定结果）、hold-ground-succeeds、
;   bomb-result-dr、bomb-result-r1。
; ------------------------------------------------------------
(define (domain napoleon-artillery-hddl)
  (:requirements :typing :hierarchy :negative-preconditions)
  (:types
    hex - object
    unit - object
  )
  (:predicates
    (phase-bombard-start)
    (phase-bombard)
    (phase-reaction)
    (at ?u - unit ?h - hex)
    (artillery ?u - unit)
    (leader ?u - unit)
    (enemy-occupied ?h - hex)
    (bombarded ?h - hex)
    (bombarded-unit ?u - unit)
    (bombard-forbidden)
    (fire-bombard-forbidden ?h - hex)
    (can-bombard ?u - unit ?h - hex ?ht - hex)
    (can-counter-battery ?u - unit ?h - hex ?ht - hex)
    (bomb-result-resolved ?h - hex)
    (bomb-result-dr ?h - hex)
    (bomb-result-r1 ?h - hex)
    (hold-ground-succeeds ?u - unit)
    (hold-ground-confirmed ?u - unit)
    (bombard-phase-cleared)
    (low-morale-unit ?u - unit)
  )
  ;; 【不可落域】r13.3.9.1 :: HDDL 无概率效果，坚守阵地检定的随机结果由控制层随机源判定后以 hold-ground-succeeds 提供 :: NOTICE 2.8
  ;; 【不可落域】13.38 :: 炮击结果的后续执行依赖控制层阶段时序，HDDL 无事件引擎 :: NOTICE 2.7
  (:tasks
    (bombard-phase-begin)
    (bombard-step ?u - unit ?h ?ht - hex)
    (counter-battery-step ?u - unit ?h ?ht - hex)
    (hold-ground-task ?u - unit ?ht - hex)
    (artillery-phase ?u - unit ?h ?ht - hex)
  )
  (:action begin-bombard-phase
    :parameters ()
    :precondition (and (phase-bombard-start))
    :effect (and (not (phase-bombard-start)) (bombard-phase-cleared))
  )
  (:action bombard
    :parameters (?u - unit ?h ?ht - hex)
    :precondition (and
      (phase-bombard)
      (can-bombard ?u ?h ?ht)
      (not (bombarded-unit ?u))
      (not (bombard-forbidden))
      (not (fire-bombard-forbidden ?h))
      (not (fire-bombard-forbidden ?ht))
    )
    :effect (and
      (bombarded ?ht)
      (bombarded-unit ?u)
      (bomb-result-resolved ?ht)
    )
  )
  (:action counter-battery
    :parameters (?u - unit ?h ?ht - hex)
    :precondition (and
      (phase-reaction)
      (can-counter-battery ?u ?h ?ht)
      (not (bombarded-unit ?u))
      (not (bombarded ?ht))
      (not (bombard-forbidden))
      (not (fire-bombard-forbidden ?h))
      (not (fire-bombard-forbidden ?ht))
    )
    :effect (and
      (bombarded ?ht)
      (bombarded-unit ?u)
      (bomb-result-resolved ?ht)
    )
  )
  (:action hold-ground-success
    :parameters (?u - unit ?ht - hex)
    :precondition (and
      (bomb-result-dr ?ht)
      (at ?u ?ht)
      (leader ?u)
      (not (low-morale-unit ?u))
      (hold-ground-succeeds ?u)
    )
    :effect (and (not (bomb-result-dr ?ht)) (bomb-result-r1 ?ht))
  )
  (:action hold-ground-fail
    :parameters (?u - unit ?ht - hex)
    :precondition (and
      (bomb-result-dr ?ht)
      (at ?u ?ht)
      (leader ?u)
      (not (low-morale-unit ?u))
      (not (hold-ground-succeeds ?u))
    )
    :effect (hold-ground-confirmed ?u)
  )
  (:method m-bombard-phase-begin
    :parameters ()
    :task (bombard-phase-begin)
    :precondition (and (phase-bombard-start))
    :ordered-subtasks (and (t1 (begin-bombard-phase)))
  )
  (:method m-bombard-step
    :parameters (?u - unit ?h ?ht - hex)
    :task (bombard-step ?u ?h ?ht)
    :precondition (and (phase-bombard) (can-bombard ?u ?h ?ht))
    :ordered-subtasks (and (t1 (bombard ?u ?h ?ht)))
  )
  (:method m-counter-battery-step
    :parameters (?u - unit ?h ?ht - hex)
    :task (counter-battery-step ?u ?h ?ht)
    :precondition (and (phase-reaction) (can-counter-battery ?u ?h ?ht))
    :ordered-subtasks (and (t1 (counter-battery ?u ?h ?ht)))
  )
  (:method m-hold-ground-success
    :parameters (?u - unit ?ht - hex)
    :task (hold-ground-task ?u ?ht)
    :precondition (and
      (bomb-result-dr ?ht)
      (at ?u ?ht)
      (leader ?u)
      (not (low-morale-unit ?u))
      (hold-ground-succeeds ?u)
    )
    :ordered-subtasks (and (t1 (hold-ground-success ?u ?ht)))
  )
  (:method m-hold-ground-fail
    :parameters (?u - unit ?ht - hex)
    :task (hold-ground-task ?u ?ht)
    :precondition (and
      (bomb-result-dr ?ht)
      (at ?u ?ht)
      (leader ?u)
      (not (low-morale-unit ?u))
      (not (hold-ground-succeeds ?u))
    )
    :ordered-subtasks (and (t1 (hold-ground-fail ?u ?ht)))
  )
  (:method m-artillery-phase
    :parameters (?u - unit ?h ?ht - hex)
    :task (artillery-phase ?u ?h ?ht)
    :precondition (and (phase-bombard-start))
    :subtasks (and
      (t1 (bombard-phase-begin))
      (t2 (bombard-step ?u ?h ?ht))
      (t3 (hold-ground-task ?u ?ht))
    )
    :ordering (and (< t1 t2) (< t2 t3))
  )
)

;; 【规则】13-artillery — RDDL 2.0（IPPC 2011）自包含模型：炮击/反炮兵/坚守阵地（13.1-13.5）
;; 【方言】[随机] RDDL
;; 【代码】
// 规则主干：RDDL 2.0（IPPC 2011）自包含模型：炮击/反炮兵/坚守阵地（13.1-13.5）
// 13-artillery — RDDL 2.0 (IPPC 2011) self-contained model
// source: domain/chapter/13-artillery.rules.md
// 13.1 begin-bombard-phase clears the per-phase bombarded-unit / bombarded
// marks.  r13.3.1.1 bombard: an artillery unit at h0 (not woods/orchard, not
// road-march, not adjacent target, distance 2 or 3, or across an unbridged
// unfrozen river; LOS; target not woods/orchard/castle; 3-hex target not in
// town; not isolated from EZOC unless stacked; one bombardment per target and
// per unit per phase) writes bomb-result(target, res) from the non-fluent
// bomb-table(column, roll, result) (13.37).
// 13.5.1 counter-battery works in the reaction phase under the same table.
// r13.3.9.1 hold-ground / 21.2 low-morale variant: a leader at a Dr target
// succeeds with AV/6 (or (AV-1)/6) changing Dr to R1; the two Bernoulli
// intermediate nodes are sampled once per step.
// NOTICE §5.1: bomb-table and the terrain/LOS/distance data are problem data;
// NOTICE §1.x: no natural-language issue is decided by this block.
domain artillery-13 {
	requirements = { reward-deterministic };

	types {
		unit : object;
		hex : object;
		column : { @c1, @c2, @c3, @c4, @c5 };
		roll : { @r1, @r2, @r3, @r4, @r5, @r6 };
		result : { @Ae, @Ar, @Ar2, @Ar3, @Dr, @Dr2, @Dr3, @Dr4, @De, @Ex, @Sk, @R1, @S, @R2, @Pr, @Pr1, @Pr2, @OR };
		die-face : { @d1, @d2, @d3, @d4, @d5, @d6 };
	};

	pvariables {
		bomb-table(column, roll, result) : { non-fluent, bool, default = false };
		artillery(unit) : { non-fluent, bool, default = false };
		leader(unit) : { non-fluent, bool, default = false };
		low-morale(unit) : { non-fluent, bool, default = false };
		road-march(unit) : { non-fluent, bool, default = false };
		town(hex) : { non-fluent, bool, default = false };
		orchard(hex) : { non-fluent, bool, default = false };
		woods(hex) : { non-fluent, bool, default = false };
		castle(hex) : { non-fluent, bool, default = false };
		adjacent(hex, hex) : { non-fluent, bool, default = false };
		river-edge(hex, hex) : { non-fluent, bool, default = false };
		frozen-edge(hex, hex) : { non-fluent, bool, default = false };
		bridge-edge(hex, hex) : { non-fluent, bool, default = false };
		los(hex, hex) : { non-fluent, bool, default = false };
		distance(hex, hex) : { non-fluent, int, default = 0 };
		enemy-occupied(hex) : { non-fluent, bool, default = false };
		ezoc__artillery(hex) : { non-fluent, bool, default = false };
		stacked-with(unit, unit) : { non-fluent, bool, default = false };
		fire-bombard-forbidden(hex) : { non-fluent, bool, default = false };
		bombard-forbidden : { non-fluent, bool, default = false };
		av(unit) : { non-fluent, int, default = 2 };

		at(unit, hex) : { state-fluent, bool, default = false };
		bombarded-unit(unit) : { state-fluent, bool, default = false };
		bombarded(hex) : { state-fluent, bool, default = false };
		bomb-result(hex, result) : { state-fluent, bool, default = false };
		phase-bombard-start : { state-fluent, bool, default = false };
		phase-bombard : { state-fluent, bool, default = false };
		phase-reaction : { state-fluent, bool, default = false };
		die-roll : { state-fluent, die-face, default = @d1 };

		hold-success(unit) : { interm-fluent, bool, level = 1 };
		hold-success-low(unit) : { interm-fluent, bool, level = 1 };

		begin-bombard-phase : { action-fluent, bool, default = false };
		bombard(unit, hex, result) : { action-fluent, bool, default = false };
		counter-battery(unit, hex, result) : { action-fluent, bool, default = false };
		hold-ground(unit, hex) : { action-fluent, bool, default = false };
		hold-ground-low-morale(unit, hex) : { action-fluent, bool, default = false };
		control-to-reaction : { action-fluent, bool, default = false };
		control-end-reaction : { action-fluent, bool, default = false };
		roll-bombard-die : { action-fluent, bool, default = false };
	};

	cpfs {
		hold-success(?u) = Bernoulli( av(?u) / 6.0 );
		hold-success-low(?u) = Bernoulli( ( av(?u) - 1 ) / 6.0 );

		at'(?u, ?h) = KronDelta(at(?u, ?h));

		bombarded-unit'(?u) =
			if ( ( exists_{?h : hex, ?res : result} [ bombard(?u, ?h, ?res) | counter-battery(?u, ?h, ?res) ] ) )
			then KronDelta(true)
			else if ( begin-bombard-phase ) then KronDelta(false)
			else KronDelta(bombarded-unit(?u));

		bombarded'(?h) =
			if ( ( exists_{?u : unit, ?res : result} [ bombard(?u, ?h, ?res) | counter-battery(?u, ?h, ?res) ] ) )
			then KronDelta(true)
			else if ( begin-bombard-phase ) then KronDelta(false)
			else KronDelta(bombarded(?h));

		bomb-result'(?h, ?res) =
			if ( ( exists_{?u : unit} [ bombard(?u, ?h, ?res) | counter-battery(?u, ?h, ?res) ] ) )
			then KronDelta(true)
			else if ( ( exists_{?u : unit, ?res2 : result} [ bombard(?u, ?h, ?res2) | counter-battery(?u, ?h, ?res2) ] ) )
			then KronDelta(false)
			else if ( ( ( exists_{?u : unit} [ hold-ground(?u, ?h) ^ hold-success(?u) ] ) |
			            ( exists_{?u : unit} [ hold-ground-low-morale(?u, ?h) ^ hold-success-low(?u) ] ) ) ^ ( ?res == @R1 ) )
			then KronDelta(true)
			else if ( ( ( exists_{?u : unit} [ hold-ground(?u, ?h) ^ hold-success(?u) ] ) |
			            ( exists_{?u : unit} [ hold-ground-low-morale(?u, ?h) ^ hold-success-low(?u) ] ) ) ^ ( ?res == @Dr ) )
			then KronDelta(false)
			else KronDelta(bomb-result(?h, ?res));

		phase-bombard-start' = if ( begin-bombard-phase ) then KronDelta(false) else KronDelta(phase-bombard-start);
		phase-bombard' =
			if ( begin-bombard-phase ) then KronDelta(true)
			else if ( control-to-reaction ) then KronDelta(false)
			else KronDelta(phase-bombard);
		phase-reaction' =
			if ( control-to-reaction ) then KronDelta(true)
			else if ( control-end-reaction ) then KronDelta(false)
			else KronDelta(phase-reaction);

		die-roll' =
			if ( roll-bombard-die )
			then Discrete(die-face, @d1 : 1/6, @d2 : 1/6, @d3 : 1/6,
			                        @d4 : 1/6, @d5 : 1/6, @d6 : 1/6)
			else KronDelta(die-roll);
	};

	state-action-constraints {
		begin-bombard-phase => phase-bombard-start;
		control-to-reaction => phase-bombard;
		control-end-reaction => phase-reaction;

		// r13.3.1.1 bombard
		forall_{?u : unit, ?h : hex, ?res : result} [
			bombard(?u, ?h, ?res) =>
				phase-bombard ^ ~bombard-forbidden ^ artillery(?u) ^
				enemy-occupied(?h) ^ ~woods(?h) ^ ~orchard(?h) ^ ~castle(?h) ^
				~road-march(?u) ^ ~bombarded-unit(?u) ^ ~bombarded(?h) ^
				( exists_{?h0 : hex} [
					at(?u, ?h0) ^ ~woods(?h0) ^ ~orchard(?h0) ^ ~adjacent(?h0, ?h) ^
					~fire-bombard-forbidden(?h0) ^ ~fire-bombard-forbidden(?h) ^
					los(?h0, ?h) ^
					( ( distance(?h0, ?h) == 2 ) | ( distance(?h0, ?h) == 3 ) |
					  ( river-edge(?h0, ?h) ^ ~frozen-edge(?h0, ?h) ^ ~bridge-edge(?h0, ?h) ) ) ^
					~( ( distance(?h0, ?h) == 3 ) ^ town(?h) ) ^
					( ~ezoc__artillery(?h0) | ( exists_{?v : unit} [ stacked-with(?u, ?v) ] ) )
				] ) ^
				( exists_{?c : column, ?r : roll} [ bomb-table(?c, ?r, ?res) ] )
		];

		// 13.5.1 counter-battery
		forall_{?u : unit, ?h : hex, ?res : result} [
			counter-battery(?u, ?h, ?res) =>
				phase-reaction ^ ~bombard-forbidden ^ artillery(?u) ^
				enemy-occupied(?h) ^ ~bombarded(?h) ^ ~bombarded-unit(?u) ^
				( exists_{?h0 : hex} [
					at(?u, ?h0) ^ ~fire-bombard-forbidden(?h0) ^ ~fire-bombard-forbidden(?h) ^
					los(?h0, ?h) ^ ( ( distance(?h0, ?h) == 2 ) | ( distance(?h0, ?h) == 3 ) )
				] ) ^
				( exists_{?c : column, ?r : roll} [ bomb-table(?c, ?r, ?res) ] )
		];

		// r13.3.9.1 hold ground (Dr -> R1 on success)
		forall_{?u : unit, ?h : hex} [
			hold-ground(?u, ?h) =>
				bomb-result(?h, @Dr) ^ at(?u, ?h) ^ leader(?u) ^ ~low-morale(?u)
		];
		forall_{?u : unit, ?h : hex} [
			hold-ground-low-morale(?u, ?h) =>
				bomb-result(?h, @Dr) ^ at(?u, ?h) ^ leader(?u) ^ low-morale(?u)
		];

		// 13.33/13.37/13.38 invariants
		forall_{?h : hex} [ bombarded(?h) => ( exists_{?res : result} [ bomb-result(?h, ?res) ] ) ];
		forall_{?u : unit} [ bombarded-unit(?u) => ( exists_{?h : hex} [ at(?u, ?h) ] ) ];
	};

	reward = ( sum_{?u : unit, ?h : hex, ?res : result} [
		if ( bombard(?u, ?h, ?res) | counter-battery(?u, ?h, ?res) ) then 1 else 0
	] );
}

non-fluents artillery-13-nf {
	domain = artillery-13;
	objects {
		unit : { red-art1, blue-leader, blue-inf };
		hex : { h1, h2, h3, h4 };
	};
	non-fluents {
		artillery(red-art1);
		leader(blue-leader);
		distance(h1, h3) = 2;
		distance(h1, h4) = 3;
		distance(h1, h2) = 1;
		distance(h2, h3) = 1;
		los(h1, h3);
		los(h1, h4);
		enemy-occupied(h3);
		adjacent(h1, h2);
		adjacent(h2, h1);
		adjacent(h2, h3);
		adjacent(h3, h2);
		bomb-table(@c1, @r1, @Dr);
		bomb-table(@c1, @r2, @R1);
		bomb-table(@c1, @r3, @Ae);
		bomb-table(@c1, @r4, @Ar);
		bomb-table(@c1, @r5, @De);
		bomb-table(@c1, @r6, @Ex);
		av(red-art1) = 2;
		av(blue-leader) = 4;
	};
}

instance artillery-13-pilot {
	domain = artillery-13;
	non-fluents = artillery-13-nf;
	init-state {
		at(red-art1, h1);
		at(blue-leader, h3);
		phase-bombard-start = true;
		phase-bombard = false;
		phase-reaction = false;
		bomb-result(h3, @Dr) = true;
		die-roll = @d1;
	};
	max-nondef-actions = 1;
	horizon = 5;
	discount = 1.0;
}
