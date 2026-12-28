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
# 17-supply 多方言规则源

;; 【规则】17-supply 领域声明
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
    (at ?u - unit ?h - hex)
    (auto-supply ?u - unit)
    (enemy-blocked ?s - side ?h - hex)
    (formation-of ?u - unit ?f - formation)
    (in-supply ?u - unit ?s - side)
    (in-supply-normal ?u - unit ?s - side)
    (on-path ?p - path ?h - hex)
    (out-of-supply ?u - unit)
    (path-clear ?s - side ?p - path)
    (path-from ?p - path ?h - hex)
    (path-terrain-ok ?p - path)
    (path-to-source ?p - path ?s - source)
    (path-to-train ?p - path ?t - train)
    (side-of ?u - unit ?s - side)
    (source-of ?s - source ?side - side)
    (phase-supply-check)
    (supply-resolved ?s - side)
    (train-formation ?t - train ?f - formation)
    (train-of ?t - train ?side - side)
    (train-serves ?t - train ?u - unit)
    (train-supplies ?t - train ?u - unit)
  )

;; 【规则】17-supply 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：数值声明：本章使用的数值函数。
(:functions
    (path-length ?p - path)
  )

;; 【规则】17-supply derived — path-to-source/path-to-train），本域只做“路径是否被敌人阻断”与“是否在补给”。 / 17.44：敌方控制区不阻断补给，故不写 EZOC 条件。
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：path-to-source/path-to-train），本域只做“路径是否被敌人阻断”与“是否在补给”。17.44：敌方控制区不阻断补给，故不写 EZOC 条件。
(:derived (enemy-blocked ?s - side ?h - hex)
    ; 17.44：只有敌方战斗单位和侦骑阻断补给线；车辆、辎重车不阻断
    (exists (?u - zoc-unit)
      (and (at ?u ?h) (not (side-of ?u ?s)))))

;; 【规则】17-supply derived — 路径上没有敌方战斗单位/侦骑
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：路径上没有敌方战斗单位/侦骑
(:derived (path-clear ?s - side ?p - path)
    (not (exists (?h - hex)
           (and (on-path ?p ?h) (enemy-blocked ?s ?h)))))

;; 【规则】17-supply derived — 18.21/17.41：某辆辎重车只补给本编制全部单位，以及另一编制的一个堆叠； / “另一个编制的一个堆叠”由问题数据 train-serves 指认，域内不聚合计数。
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：18.21/17.41：某辆辎重车只补给本编制全部单位，以及另一编制的一个堆叠；“另一个编制的一个堆叠”由问题数据 train-serves 指认，域内不聚合计数。
(:derived (train-supplies ?t - train ?u - unit)
    (or
      (exists (?f - formation)
        (and (formation-of ?u ?f) (train-formation ?t ?f)))
      (train-serves ?t ?u)))

;; 【规则】17-supply derived — 17.1 的正常补给判定：不含 auto-supply（17.3），供补给环节使用
;; 【方言】[派生] PDDL2.2；[数值] PDDL2.1
;; 【代码】
;; 规则主干：17.1 的正常补给判定：不含 auto-supply（17.3），供补给环节使用
(:derived (in-supply-normal ?u - unit ?s - side)
    (exists (?h - hex ?p - path ?src - source ?tr - train)
      (and
        (at ?u ?h)
        (side-of ?u ?s)
        (path-from ?p ?h)
        (<= (path-length ?p) 14)   ; 17.41：不超过 14 格
        (path-terrain-ok ?p)       ; 17.42：地形条件（已预计算）
        (path-clear ?s ?p)         ; 17.44：无敌人阻断
        (or
          (and (path-to-source ?p ?src) (source-of ?src ?s))
          (and (path-to-train ?p ?tr) (train-of ?tr ?s)
               (train-supplies ?tr ?u))))))

;; 【规则】17-supply derived — 17.3：自动补给期间，单位在补给判定之外视为有补给
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：17.3：自动补给期间，单位在补给判定之外视为有补给
(:derived (in-supply ?u - unit ?s - side)
    (or
      (auto-supply ?u)
      (in-supply-normal ?u ?s)))

;; 【规则】17-supply action — 当前玩家在补给环节逐单位判定；断补标记一直保持到下一个天气/回复回合。 / phase-supply-check 由控制层在天气/回复回合的补给环节置真。
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 规则主干：当前玩家在补给环节逐单位判定；断补标记一直保持到下一个天气/回复回合。phase-supply-check 由控制层在天气/回复回合的补给环节置真。
(:action resolve-supply
    :parameters (?s - side)
    :precondition (and
      (phase-supply-check)
      (active ?s)
      (not (supply-resolved ?s))
    )
    :effect (and
      (forall (?u - combat-unit)
        (when (and (side-of ?u ?s) (in-supply-normal ?u ?s))
          (not (out-of-supply ?u))))
      (forall (?u - combat-unit)
        (when (and (side-of ?u ?s) (not (in-supply-normal ?u ?s)))
          (out-of-supply ?u)))
      (supply-resolved ?s)
    )
  )

;; 【规则】17-supply action — 本回合先按 in-supply-normal 结算 out-of-supply，再清除 auto-supply： / 自动补给的单位到下一个天气/回复回合按正常补给线判定（17.3）。
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 规则主干：本回合先按 in-supply-normal 结算 out-of-supply，再清除 auto-supply：；自动补给的单位到下一个天气/回复回合按正常补给线判定（17.3）。
(:action expire-auto-supply
    :parameters (?s - side)
    :precondition (supply-resolved ?s)
    :effect (and
      (forall (?u - unit)
        (when (and (auto-supply ?u) (side-of ?u ?s))
          (not (auto-supply ?u))))
      (not (supply-resolved ?s))
    )
  )

;; 【规则】17-supply constraints — 17.41/18.21：每辆辎重车的“另一编制”补给对象只能是同一格、同一编制的一个堆叠； / 本编制单位由 train-formation 供给，不得同时由 train-serves 重复指认。
;; 【方言】[约束] PDDL3
;; 【代码】
;; 规则主干：17.41/18.21：每辆辎重车的“另一编制”补给对象只能是同一格、同一编制的一个堆叠；本编制单位由 train-formation 供给，不得同时由 train-serves 重复指认。
(:constraints
    (and
      (always
        (forall (?t - train ?u1 ?u2 - unit ?h1 ?h2 - hex)
          (imply
            (and (train-serves ?t ?u1) (train-serves ?t ?u2)
                 (at ?u1 ?h1) (at ?u2 ?h2))
            (and (= ?h1 ?h2)
                 (exists (?f - formation)
                   (and (formation-of ?u1 ?f) (formation-of ?u2 ?f)))))))
      (always
        (forall (?t - train ?u - unit ?f - formation)
          (not (and (train-serves ?t ?u) (formation-of ?u ?f)
                    (train-formation ?t ?f))))))
  )

;; 【规则】17-supply 认知层 — 补给状态（in-supply/out-of-supply）的观察与公告
;; 【方言】[认知] E-PDDL
;; 【代码】
;; 规则主干：补给状态（in-supply/out-of-supply）的观察与公告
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
;   - out-of-supply / auto-supply / train-serves 是状态/问题数据事实；
;     本块用 sensing 观察断补与自动补给状态，用 announcement 公告断补。
;   - 17.41 辎重车对“另一编制的一个堆叠”的服务关系需要动态堆叠集合（NOTICE §2.2 标记）；
;     补给线的最最近源/辎重车与路径需要最短路/最近搜索（NOTICE §2.5 标记）。
;   - 17.44 敌方控制区不阻断补给（不是天花板）。
; 悬置（NOTICE §1，保守解释，不写 [不可落域]）:
;   - §1.9 17.41/18.21 辎重车分配：一个辎重车最多服务另一编制的一个堆叠、
;     每个此类堆叠需追溯到不同辎重车，但缺少分配优先级与并列规则；
;     保守解释：域内用约束保证同一辆车的 train-serves 对象同格同编制，
;     “不同堆叠必须不同辎重车”的成对约束仍需规则方给出明确分配规则。
;; 【不可落域】17.41 :: 辎重车对“另一编制的一个堆叠”的服务关系需要动态堆叠集合与聚合，E-PDDL 固定对象模型只能由问题数据 train-serves 指认 :: NOTICE 2.2
;; 【不可落域】17.41 :: 补给线最近补给源/辎重车与路径需要图搜索与最短路，派生谓词不能递归且没有内建最近格/最值运算 :: NOTICE 2.5
(:action announce-out-of-supply
  :act_type announcement
  :parameters (?i - agent ?u - unit)
  :precondition (and
    (out-of-supply ?u)
    ([?i] (out-of-supply ?u)))
  :effect (out-of-supply ?u)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action sense-supply-status
  :act_type sensing
  :parameters (?i - agent ?u - unit ?s - side)
  :precondition (and
    (phase-supply-check)
    (side-of ?u ?s)
    ([?i] (phase-supply-check)))
  :effect (out-of-supply ?u)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action sense-auto-supply
  :act_type sensing
  :parameters (?i - agent ?u - unit)
  :precondition (and
    (phase-supply-check)
    ([?i] (phase-supply-check)))
  :effect (auto-supply ?u)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
; ============================================================

;; 【规则】17.1 补给判定 resolve-supply 与自动补给到期（红蓝双方 agent 版）
;; 【方言】[多智] MA-PDDL
;; 【代码】
;; 规则主干：17.1 补给判定 resolve-supply 与自动补给到期（红蓝双方 agent 版）
; MA-PDDL 确定性档（含 :numeric-fluents）。[经典] resolve-supply / expire-auto-supply 为
; agent-neutral 共享动作；下面给出红/蓝双方 agent 版。
; NOTICE §1.9 悬置：17.41/18.21 辎重车分配优先级未定（沿用 train-serves 数据指认）。
(:agents red blue)

(:action resolve-supply-red
  :agent red
  :parameters (?s - side)
  :precondition (and
    (phase-supply-check)
    (active ?s)
    (not (supply-resolved ?s))
  )
  :effect (and
    (forall (?u - combat-unit)
      (when (and (side-of ?u ?s) (in-supply-normal ?u ?s))
        (not (out-of-supply ?u))))
    (forall (?u - combat-unit)
      (when (and (side-of ?u ?s) (not (in-supply-normal ?u ?s)))
        (out-of-supply ?u)))
    (supply-resolved ?s)
  )
)

(:action resolve-supply-blue
  :agent blue
  :parameters (?s - side)
  :precondition (and
    (phase-supply-check)
    (active ?s)
    (not (supply-resolved ?s))
  )
  :effect (and
    (forall (?u - combat-unit)
      (when (and (side-of ?u ?s) (in-supply-normal ?u ?s))
        (not (out-of-supply ?u))))
    (forall (?u - combat-unit)
      (when (and (side-of ?u ?s) (not (in-supply-normal ?u ?s)))
        (out-of-supply ?u)))
    (supply-resolved ?s)
  )
)

(:action expire-auto-supply-red
  :agent red
  :parameters (?s - side)
  :precondition (supply-resolved ?s)
  :effect (and
    (forall (?u - unit)
      (when (and (auto-supply ?u) (side-of ?u ?s))
        (not (auto-supply ?u))))
    (not (supply-resolved ?s))
  )
)

(:action expire-auto-supply-blue
  :agent blue
  :parameters (?s - side)
  :precondition (supply-resolved ?s)
  :effect (and
    (forall (?u - unit)
      (when (and (auto-supply ?u) (side-of ?u ?s))
        (not (auto-supply ?u))))
    (not (supply-resolved ?s))
  )
)

;; 【不可落域】17.41 :: 辎重车与“另一编制的一个堆叠”的服务关系需要动态堆叠身份，MA-PDDL 无一等堆叠对象（用 train-serves 问题数据近似） :: NOTICE 2.2
;; 【不可落域】17.41 :: 补给线到最近源/辎重车的选择需要路径搜索与最小聚合，MA-PDDL 派生谓词不递归且无最短路（用 path-* 问题数据预计算） :: NOTICE 2.5

;; 【规则】17.1–17.44 补给判定是确定性的（路径/来源/编制数据）；PPDDL 档要求概率效果，这里登记控制层在补给环节可掷的 D6 骰面（NOTICE §5.3），不改变补给线判定的确定性。
;; 【方言】[随机] PPDDL
;; 【代码】
;; 规则主干：17.1–17.44 补给判定是确定性的（路径/来源/编制数据）；PPDDL 档要求概率效果，这里登记控制层在补给环节可掷的 D6 骰面（NOTICE §5.3），不改变补给线判定的确定性。
(:action roll-supply-die
    :parameters (?s - side)
    :precondition (and (phase-supply-check) (active ?s))
    :effect (probabilistic
      (/ 1 6) (roll-face r1 d1)
      (/ 1 6) (roll-face r2 d2)
      (/ 1 6) (roll-face r3 d3)
      (/ 1 6) (roll-face r4 d4)
      (/ 1 6) (roll-face r5 d5)
      (/ 1 6) (roll-face r6 d6)
    )
  )

;; 【规则】17.3 自动补给在本次补给结算后到期：PDDL+ 事件消费 supply-resolved，把当前方 auto-supply 清掉，下个天气/回复回合按正常补给线重判。
;; 【方言】[连续] PDDL+
;; 【代码】
;; 规则主干：17.3 自动补给在本次补给结算后到期：PDDL+ 事件消费 supply-resolved，把当前方 auto-supply 清掉，下个天气/回复回合按正常补给线重判。
(:event expire-auto-supply-event
    :parameters (?s - side)
    :precondition (supply-resolved ?s)
    :effect (and
      (forall (?u - unit)
        (when (and (auto-supply ?u) (side-of ?u ?s))
          (not (auto-supply ?u))))
      (not (supply-resolved ?s)))
  )

;; 【规则】17-supply 行动层 HTN（HDDL 1.0）：补给判定（有补给/断补）、补给结算、自动补给到期
;; 【方言】[HDDL] 层次任务
;; 【代码】
;; 规则主干：17-supply 行动层 HTN（HDDL 1.0）：补给判定（有补给/断补）、补给结算、自动补给到期
; ------------------------------------------------------------
; 17-supply — HDDL 1.0（:typing :hierarchy :negative-preconditions）
; 输入谓词（问题数据/控制层预计算）：in-supply-normal（17.41 补给线到补给源或辎重车、
;   路径长度、地形与敌阻由控制层按 path 输入数据 数据预计算）、supply-side-checked。
; NOTICE §1.9 悬置：17.41/18.21 辎重车分配优先级未定义，本域用 train-serves 输入谓词保守表示。
; ------------------------------------------------------------
(define (domain napoleon-supply-hddl)
  (:requirements :typing :hierarchy :negative-preconditions)
  (:types
    hex side - object
    unit - object
  )
  (:predicates
    (phase-supply-check)
    (active ?s - side)
    (side-of ?u - unit ?s - side)
    (supply-resolved ?s - side)
    (supply-side-checked ?s - side)
    (auto-supply ?u - unit)
    (out-of-supply ?u - unit)
    (in-supply-normal ?u - unit ?s - side)
    (in-supply ?u - unit ?s - side)
  )
  ;; 【不可落域】17.41 :: 无一等堆叠对象与动态集合聚合，辎重车—堆叠的补给分配由问题数据 train-serves 给定 :: NOTICE 2.2
  (:tasks
    (supply-check-unit ?u - unit ?s - side)
    (supply-finish ?s - side)
    (expire-auto-supply-task ?u - unit ?s - side)
    (supply-reset-task ?s - side)
    (supply-phase ?u - unit ?s - side)
  )
  (:action mark-in-supply
    :parameters (?u - unit ?s - side)
    :precondition (and
      (phase-supply-check)
      (active ?s)
      (side-of ?u ?s)
      (in-supply-normal ?u ?s)
    )
    :effect (and (not (out-of-supply ?u)) (in-supply ?u ?s))
  )
  (:action mark-out-of-supply
    :parameters (?u - unit ?s - side)
    :precondition (and
      (phase-supply-check)
      (active ?s)
      (side-of ?u ?s)
      (not (in-supply-normal ?u ?s))
    )
    :effect (out-of-supply ?u)
  )
  (:action finish-supply-resolution
    :parameters (?s - side)
    :precondition (and
      (phase-supply-check)
      (not (supply-resolved ?s))
      (supply-side-checked ?s)
    )
    :effect (supply-resolved ?s)
  )
  (:action expire-auto-supply
    :parameters (?u - unit ?s - side)
    :precondition (and (supply-resolved ?s) (auto-supply ?u) (side-of ?u ?s))
    :effect (not (auto-supply ?u))
  )
  (:action reset-supply-resolution
    :parameters (?s - side)
    :precondition (and (supply-resolved ?s))
    :effect (not (supply-resolved ?s))
  )
  (:method m-supply-in
    :parameters (?u - unit ?s - side)
    :task (supply-check-unit ?u ?s)
    :precondition (and
      (phase-supply-check)
      (active ?s)
      (side-of ?u ?s)
      (in-supply-normal ?u ?s)
    )
    :ordered-subtasks (and (t1 (mark-in-supply ?u ?s)))
  )
  (:method m-supply-out
    :parameters (?u - unit ?s - side)
    :task (supply-check-unit ?u ?s)
    :precondition (and
      (phase-supply-check)
      (active ?s)
      (side-of ?u ?s)
      (not (in-supply-normal ?u ?s))
    )
    :ordered-subtasks (and (t1 (mark-out-of-supply ?u ?s)))
  )
  (:method m-supply-finish
    :parameters (?s - side)
    :task (supply-finish ?s)
    :precondition (and
      (phase-supply-check)
      (not (supply-resolved ?s))
      (supply-side-checked ?s)
    )
    :ordered-subtasks (and (t1 (finish-supply-resolution ?s)))
  )
  (:method m-expire-auto-supply
    :parameters (?u - unit ?s - side)
    :task (expire-auto-supply-task ?u ?s)
    :precondition (and (supply-resolved ?s) (auto-supply ?u) (side-of ?u ?s))
    :ordered-subtasks (and (t1 (expire-auto-supply ?u ?s)))
  )
  (:method m-supply-reset
    :parameters (?s - side)
    :task (supply-reset-task ?s)
    :precondition (and (supply-resolved ?s))
    :ordered-subtasks (and (t1 (reset-supply-resolution ?s)))
  )
  (:method m-supply-phase
    :parameters (?u - unit ?s - side)
    :task (supply-phase ?u ?s)
    :precondition (and (phase-supply-check) (active ?s) (side-of ?u ?s))
    :subtasks (and
      (t1 (supply-check-unit ?u ?s))
      (t2 (supply-finish ?s))
    )
    :ordering (and (< t1 t2))
  )
)

;; 【规则】17-supply — RDDL 2.0（IPPC 2011）自包含模型：补给线判定/自动补给到期（17.1-17.44）
;; 【方言】[随机] RDDL
;; 【代码】
// 规则主干：RDDL 2.0（IPPC 2011）自包含模型：补给线判定/自动补给到期（17.1-17.44）
// 17-supply — RDDL 2.0 (IPPC 2011) self-contained model
// source: domain/chapter/17-supply.rules.md
// 17.1 resolve-supply: in the supply-check phase the active side resolves each
// combat unit against its supply line: a path <= 14 hexes from the unit to a
// friendly source (path-terrain-ok, path-clear) or to a friendly train that
// supplies the unit (own formation or train-serves), or the unit has
// auto-supply (17.3).  Units without normal supply become out-of-supply; units
// with normal supply are cleared.  Then expire-auto-supply clears auto-supply
// for that side (17.3) and resets supply-resolved.
// 17.44: EZOC never blocks supply (only enemy combat units/vedettes on the path
// do = enemy-blocked data).  in-supply-normal is inlined at its two use sites
// in the out-of-supply' CPF (RDDL 2.0 has no derived-fluent for constraints).
// NOTICE §5.1: paths, path length/terrain, sources, trains, formations and
// enemy-blocked are problem data.  NOTICE §1.9 悬置：17.41/18.21 辎重车分配
// 优先级未定；train-serves 由问题数据给定，本块不聚合计数。
domain supply-17 {
	requirements = { reward-deterministic };

	types {
		unit : object;
		hex : object;
		side : object;
		path : object;
		source : object;
		train : object;
		formation : object;
		die-face : { @d1, @d2, @d3, @d4, @d5, @d6 };
	};

	pvariables {
		side-of(unit, side) : { non-fluent, bool, default = false };
		active(side) : { non-fluent, bool, default = false };
		combat-unit(unit) : { non-fluent, bool, default = false };
		formation-of(unit, formation) : { non-fluent, bool, default = false };
		train-formation(train, formation) : { non-fluent, bool, default = false };
		train-serves(train, unit) : { non-fluent, bool, default = false };
		train-of(train, side) : { non-fluent, bool, default = false };
		source-of(source, side) : { non-fluent, bool, default = false };
		path-from(path, hex) : { non-fluent, bool, default = false };
		on-path(path, hex) : { non-fluent, bool, default = false };
		path-length(path) : { non-fluent, int, default = 0 };
		path-terrain-ok(path) : { non-fluent, bool, default = false };
		path-to-source(path, source) : { non-fluent, bool, default = false };
		path-to-train(path, train) : { non-fluent, bool, default = false };
		enemy-blocked(side, hex) : { non-fluent, bool, default = false };

		at(unit, hex) : { state-fluent, bool, default = false };
		auto-supply(unit) : { state-fluent, bool, default = false };
		out-of-supply(unit) : { state-fluent, bool, default = false };
		supply-resolved(side) : { state-fluent, bool, default = false };
		phase-supply-check : { state-fluent, bool, default = false };
		die-roll : { state-fluent, die-face, default = @d1 };

		resolve-supply(side) : { action-fluent, bool, default = false };
		expire-auto-supply(side) : { action-fluent, bool, default = false };
		control-begin-supply-check : { action-fluent, bool, default = false };
		control-end-supply-check : { action-fluent, bool, default = false };
		roll-d6 : { action-fluent, bool, default = false };
	};

	cpfs {
		at'(?u, ?h) = KronDelta(at(?u, ?h));

		out-of-supply'(?u) =
			if ( ( exists_{?s : side} [ resolve-supply(?s) ^ side-of(?u, ?s) ^ combat-unit(?u) ] ) )
			then ( if ( ( exists_{?s : side} [
			            resolve-supply(?s) ^ side-of(?u, ?s) ^
			            ( exists_{?p : path} [
					( path-length(?p) <= 14 ) ^ path-terrain-ok(?p) ^
					~( exists_{?h2 : hex} [ on-path(?p, ?h2) ^ enemy-blocked(?s, ?h2) ] ) ^
					( exists_{?h : hex} [ at(?u, ?h) ^ path-from(?p, ?h) ] ) ^
					( ( exists_{?src : source} [ path-to-source(?p, ?src) ^ source-of(?src, ?s) ] ) |
					  ( exists_{?tr : train} [
					      path-to-train(?p, ?tr) ^ train-of(?tr, ?s) ^
					      ( ( exists_{?f : formation} [ formation-of(?u, ?f) ^ train-formation(?tr, ?f) ] ) |
					        train-serves(?tr, ?u) )
					    ] ) )
				] )
			          ] ) )
			       then KronDelta(false)
			       else KronDelta(true) )
			else KronDelta(out-of-supply(?u));

		auto-supply'(?u) =
			if ( ( exists_{?s : side} [ expire-auto-supply(?s) ^ side-of(?u, ?s) ] ) )
			then KronDelta(false)
			else KronDelta(auto-supply(?u));

		supply-resolved'(?s) =
			if ( resolve-supply(?s) ) then KronDelta(true)
			else if ( expire-auto-supply(?s) ) then KronDelta(false)
			else KronDelta(supply-resolved(?s));

		phase-supply-check' =
			if ( control-begin-supply-check ) then KronDelta(true)
			else if ( control-end-supply-check ) then KronDelta(false)
			else KronDelta(phase-supply-check);

		die-roll' =
			if ( roll-d6 )
			then Discrete(die-face, @d1 : 1/6, @d2 : 1/6, @d3 : 1/6,
			                        @d4 : 1/6, @d5 : 1/6, @d6 : 1/6)
			else KronDelta(die-roll);
	};

	state-action-constraints {
		forall_{?s : side} [
			resolve-supply(?s) => phase-supply-check ^ active(?s) ^ ~supply-resolved(?s)
		];
		forall_{?s : side} [
			expire-auto-supply(?s) => supply-resolved(?s)
		];
		control-begin-supply-check => ~phase-supply-check;
		control-end-supply-check => phase-supply-check;

	};

	reward = ( if ( ( exists_{?s : side} [ resolve-supply(?s) | expire-auto-supply(?s) ] ) ) then 1 else 0 );
}

non-fluents supply-17-nf {
	domain = supply-17;
	objects {
		unit : { red-inf1, red-inf2 };
		hex : { h1, h2, h3 };
		side : { red, blue };
		path : { p1, p2 };
		source : { src1 };
		train : { t1 };
		formation : { f1, f2 };
	};
	non-fluents {
		side-of(red-inf1, red);
		side-of(red-inf2, red);
		active(red);
		combat-unit(red-inf1);
		combat-unit(red-inf2);
		source-of(src1, red);
		path-from(p1, h1);
		on-path(p1, h1);
		path-length(p1) = 5;
		path-terrain-ok(p1);
		path-to-source(p1, src1);
		path-from(p2, h2);
		on-path(p2, h2);
		path-length(p2) = 2;
		path-terrain-ok(p2);
		path-to-source(p2, src1);
		enemy-blocked(red, h2);
		formation-of(red-inf1, f1);
		formation-of(red-inf2, f2);
	};
}

instance supply-17-pilot {
	domain = supply-17;
	non-fluents = supply-17-nf;
	init-state {
		at(red-inf1, h1);
		at(red-inf2, h2);
		auto-supply(red-inf2) = true;
		phase-supply-check = true;
		supply-resolved(red) = false;
		die-roll = @d1;
	};
	max-nondef-actions = 1;
	horizon = 5;
	discount = 1.0;
}
