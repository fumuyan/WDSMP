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
# 14-charge 多方言规则源

;; 【规则】14-charge 领域声明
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
    (fortified ?h - hex)
    (fortification ?h - hex)
    (fire-charge-forbidden ?h - hex)
    (charged-unit ?u - unit)
    (adjacent ?h1 ?h2 - hex)
    (also-attacked ?h - hex)
    (at ?u - unit ?h - hex)
    (bridge-edge ?h1 ?h2 - hex)
    (castle ?h - hex)
    (cavalry ?u - unit)
    (charge-table ?c - column ?d - roll ?r - result)
    (charged ?h - hex)
    (eliminated ?u - unit)
    (enemy-occupied ?h - hex)
    (light-cavalry ?u - unit)
    (low-morale-unit ?u - unit)
    (moved ?u - unit)
    (mud)
    (night)
    (orchard ?h - hex)
    (phase-charge)
    (reduced ?u - unit)
    (road-cost-doubled ?h - hex)
    (road-march ?u - unit)
    (slope-up ?h1 ?h2 - hex)
    (square-hex ?h - hex)
    (stream-edge ?h1 ?h2 - hex)
    (town ?h - hex)
    (woods ?h - hex)
      (charge-roll ?u - unit ?d - roll)
    (can-charge ?u - unit ?h1 - hex)
)

;; 【规则】14-charge 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：数值声明：本章使用的数值函数。
(:functions
    (mp ?u - unit)
  )

;; 【规则】14-charge action — 表的内容放问题文件，动作只查表与执行结果。 / 规则 r14.2.1.1
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：表的内容放问题文件，动作只查表与执行结果。
(:action charge
    :parameters (?u - unit ?h0 ?h1 - hex ?c - column ?d - roll ?res - result)
    :precondition (and
      (phase-charge)
      (cavalry ?u)
      (at ?u ?h0)
      (adjacent ?h0 ?h1)
      (enemy-occupied ?h1)
      ; 14.1：之前移动阶段未移动、非轻骑兵、非士气低落
      (not (moved ?u))
      (not (light-cavalry ?u))
      (not (low-morale-unit ?u))
      ; 14.1：目标格同时被己方步兵/炮兵常规进攻
      (also-attacked ?h1)
      ; 14.22：不能进入果园、树林、城镇、城堡或工事化阵地
      (not (woods ?h1))
      (not (orchard ?h1))
      (not (town ?h1))
      (not (castle ?h1))
      (not (fortified ?h1))
      (not (fortification ?h1))
      ; 14.22：不能穿过斜坡上坡、浅滩/溪流、跨桥格边
      (not (slope-up ?h0 ?h1))
      (not (stream-edge ?h0 ?h1))
      (not (bridge-edge ?h0 ?h1))
      ; 14.3：泥泞与夜晚不能冲锋
      (not (mud))
      (not (night))
      ; 23.15：着火格禁止冲锋
      (not (fire-charge-forbidden ?h0))
      (not (fire-charge-forbidden ?h1))
      ; 14.22：道路行军状态的骑兵不能冲锋
      (not (road-march ?u))
      ; 14.22：一阶段一格只能被冲锋一次
      (not (charged ?h1))
      ; 14.1：同一骑兵单位同一玩家回合不能既冲锋又常规进攻
      (not (charged-unit ?u))
      (>= (mp ?u) 1)
      ; 14.21：查冲锋战斗表
      (charge-table ?c ?d ?res)
    )
    :effect (and
      (charged ?h1)
      (charged-unit ?u)
      (assign (mp ?u) 0)
      ; 14.23 Ae：冲锋单位被消灭（永久消灭栏）
      (when (= ?res Ae)
        (and (eliminated ?u) (not (at ?u ?h0))))
      ; 14.23 Pr：撤至起始格、减损 1–2 个单位、目标道路外消耗加倍、步兵方阵
      (when (= ?res Pr)
        (and (reduced ?u) (square-hex ?h1) (road-cost-doubled ?h1)))
      ; 14.23 OR（突破）：骑兵进入敌方所在格，控制区延伸，撤退路径被切断
      (when (= ?res OR)
        (and (not (at ?u ?h0)) (at ?u ?h1))))
  )

;; 【规则】14.2/14.2.1 冲锋掷骰与冲锋战斗表结算——先用 D6 得到 roll，再查冲锋表执行结果并消费该结果
;; 【方言】[随机] PPDDL
;; 【代码】
;; 规则主干：14.2/14.2.1 冲锋掷骰与冲锋战斗表结算——先用 D6 得到 roll，再查冲锋表执行结果并消费该结果
(:action roll-charge
    :parameters (?u - unit ?h0 ?h1 - hex ?c - column)
    :precondition (and
      (phase-charge)
      (cavalry ?u)
      (at ?u ?h0)
      (adjacent ?h0 ?h1)
      (enemy-occupied ?h1)
      (not (moved ?u))
      (not (light-cavalry ?u))
      (not (low-morale-unit ?u))
      (also-attacked ?h1)
      (not (woods ?h1))
      (not (orchard ?h1))
      (not (town ?h1))
      (not (castle ?h1))
      (not (fortified ?h1))
      (not (fortification ?h1))
      (not (slope-up ?h0 ?h1))
      (not (stream-edge ?h0 ?h1))
      (not (bridge-edge ?h0 ?h1))
      (not (mud))
      (not (night))
      (not (fire-charge-forbidden ?h0))
      (not (fire-charge-forbidden ?h1))
      (not (road-march ?u))
      (not (charged ?h1))
      (not (charged-unit ?u))
      (>= (mp ?u) 1)
      (not (exists (?old - roll) (charge-roll ?u ?old)))
    )
    :effect (probabilistic
      (/ 1 6) (charge-roll ?u r1)
      (/ 1 6) (charge-roll ?u r2)
      (/ 1 6) (charge-roll ?u r3)
      (/ 1 6) (charge-roll ?u r4)
      (/ 1 6) (charge-roll ?u r5)
      (/ 1 6) (charge-roll ?u r6)
    )
  )

; ---------- 14.2.1 冲锋战斗表结算（同一 PPDDL 块内续）：消费掷骰结果 ----------
(:action charge
    :parameters (?u - unit ?h0 ?h1 - hex ?c - column ?d - roll ?res - result)
    :precondition (and
      (phase-charge)
      (cavalry ?u)
      (at ?u ?h0)
      (adjacent ?h0 ?h1)
      (enemy-occupied ?h1)
      (not (moved ?u))
      (not (light-cavalry ?u))
      (not (low-morale-unit ?u))
      (also-attacked ?h1)
      (not (woods ?h1))
      (not (orchard ?h1))
      (not (town ?h1))
      (not (castle ?h1))
      (not (fortified ?h1))
      (not (fortification ?h1))
      (not (slope-up ?h0 ?h1))
      (not (stream-edge ?h0 ?h1))
      (not (bridge-edge ?h0 ?h1))
      (not (mud))
      (not (night))
      (not (fire-charge-forbidden ?h0))
      (not (fire-charge-forbidden ?h1))
      (not (road-march ?u))
      (not (charged ?h1))
      (not (charged-unit ?u))
      (>= (mp ?u) 1)
      (charge-roll ?u ?d)
      (charge-table ?c ?d ?res)
    )
    :effect (and
      (charged ?h1)
      (charged-unit ?u)
      (assign (mp ?u) 0)
      (not (charge-roll ?u ?d))
      (when (= ?res Ae)
        (and (eliminated ?u) (not (at ?u ?h0))))
      (when (= ?res Pr)
        (and (reduced ?u) (square-hex ?h1) (road-cost-doubled ?h1)))
      (when (= ?res OR)
        (and (not (at ?u ?h0)) (at ?u ?h1))))
  )

;; 【规则】14-charge 认知层 — 冲锋目标/可行性的观察与公告
;; 【方言】[认知] E-PDDL
;; 【代码】
;; 规则主干：冲锋目标/可行性的观察与公告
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
;   - charged / charged-unit / moved 是状态事实；本块用 sensing 观察单位是否已移动、
;     目标格是否已被冲锋，用 announcement 公告冲锋已执行。
;   - 14.2 冲锋掷骰（D6→r1..r6）与查表是随机结果（NOTICE §2.8 标记）。
;   - 14.3 泥泞/夜晚的冲锋限制与 14.2 的修正需要倍率/取整（NOTICE §2.3 标记）。
;   - 14.24 冲锋后的后续战斗自动触发由控制层阶段信号驱动（NOTICE §2.7 标记）。
; 悬置: 本章无新增自然语言歧义。
;; 【不可落域】14.2 :: 冲锋先掷 D6 得 roll 再查冲锋表，是随机结果；E-PDDL 没有概率效果，只能由控制层提供 roll/result :: NOTICE 2.8
;; 【不可落域】14.3 :: 冲锋修正（地形/泥泞/夜晚的倍率与取整）需要派生数值与 floor/ceil，E-PDDL 无法精确表达 :: NOTICE 2.3
;; 【不可落域】14.24 :: 冲锋后的后续战斗（近战/结果结算）自动触发由控制层阶段信号驱动，E-PDDL 没有自动事件引擎 :: NOTICE 2.7
(:action announce-charge-executed
  :act_type announcement
  :parameters (?i - agent ?u - unit ?h - hex)
  :precondition (and
    (charged-unit ?u)
    (at ?u ?h)
    ([?i] (charged-unit ?u)))
  :effect (charged-unit ?u)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action observe-charge-feasibility
  :act_type sensing
  :parameters (?i - agent ?u - unit ?h - hex)
  :precondition (and
    (phase-charge)
    (at ?u ?h)
    ([?i] (phase-charge)))
  :effect (moved ?u)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action sense-target-charged
  :act_type sensing
  :parameters (?i - agent ?h - hex)
  :precondition (and
    (phase-charge)
    ([?i] (phase-charge)))
  :effect (charged ?h)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
; ============================================================

;; 【规则】r14.2.1.1 冲锋与查表结算（红蓝双方 agent 版）；14.2 掷骰为 NOTICE 天花板
;; 【方言】[多智] MA-PDDL
;; 【代码】
;; 规则主干：r14.2.1.1 冲锋与查表结算（红蓝双方 agent 版）；14.2 掷骰为 NOTICE 天花板
; MA-PDDL 确定性档（含 :numeric-fluents）。[数值] charge 为 agent-neutral 共享动作；
; 下面给出红/蓝双方 agent 版（查 charge-table 的确定性结果，掷骰由 PPDDL/控制层承载）。
(:agents red blue)

(:action charge-red
  :agent red
  :parameters (?u - unit ?h0 ?h1 - hex ?c - column ?d - roll ?res - result)
  :precondition (and
    (phase-charge)
    (cavalry ?u)
    (at ?u ?h0)
    (adjacent ?h0 ?h1)
    (enemy-occupied ?h1)
    (not (moved ?u))
    (not (light-cavalry ?u))
    (not (low-morale-unit ?u))
    (also-attacked ?h1)
    (not (woods ?h1))
    (not (orchard ?h1))
    (not (town ?h1))
    (not (castle ?h1))
    (not (fortified ?h1))
    (not (fortification ?h1))
    (not (slope-up ?h0 ?h1))
    (not (stream-edge ?h0 ?h1))
    (not (bridge-edge ?h0 ?h1))
    (not (mud))
    (not (night))
    (not (fire-charge-forbidden ?h0))
    (not (fire-charge-forbidden ?h1))
    (not (road-march ?u))
    (not (charged ?h1))
    (not (charged-unit ?u))
    (>= (mp ?u) 1)
    (charge-table ?c ?d ?res)
  )
  :effect (and
    (charged ?h1)
    (charged-unit ?u)
    (assign (mp ?u) 0)
    (when (= ?res Ae)
      (and (eliminated ?u) (not (at ?u ?h0))))
    (when (= ?res Pr)
      (and (reduced ?u) (square-hex ?h1) (road-cost-doubled ?h1)))
    (when (= ?res OR)
      (and (not (at ?u ?h0)) (at ?u ?h1)))
  )
)

(:action charge-blue
  :agent blue
  :parameters (?u - unit ?h0 ?h1 - hex ?c - column ?d - roll ?res - result)
  :precondition (and
    (phase-charge)
    (cavalry ?u)
    (at ?u ?h0)
    (adjacent ?h0 ?h1)
    (enemy-occupied ?h1)
    (not (moved ?u))
    (not (light-cavalry ?u))
    (not (low-morale-unit ?u))
    (also-attacked ?h1)
    (not (woods ?h1))
    (not (orchard ?h1))
    (not (town ?h1))
    (not (castle ?h1))
    (not (fortified ?h1))
    (not (fortification ?h1))
    (not (slope-up ?h0 ?h1))
    (not (stream-edge ?h0 ?h1))
    (not (bridge-edge ?h0 ?h1))
    (not (mud))
    (not (night))
    (not (fire-charge-forbidden ?h0))
    (not (fire-charge-forbidden ?h1))
    (not (road-march ?u))
    (not (charged ?h1))
    (not (charged-unit ?u))
    (>= (mp ?u) 1)
    (charge-table ?c ?d ?res)
  )
  :effect (and
    (charged ?h1)
    (charged-unit ?u)
    (assign (mp ?u) 0)
    (when (= ?res Ae)
      (and (eliminated ?u) (not (at ?u ?h0))))
    (when (= ?res Pr)
      (and (reduced ?u) (square-hex ?h1) (road-cost-doubled ?h1)))
    (when (= ?res OR)
      (and (not (at ?u ?h0)) (at ?u ?h1)))
  )
)

;; 【不可落域】14.2 :: 冲锋掷骰（D6 → charge-roll）为概率效果，MA-PDDL 确定性档不能表达（由 PPDDL/控制层承载） :: NOTICE 2.8
;; 【不可落域】14.3 :: 冲锋修正（天气 +1 骰点、方阵修正）需要骰点算术与取整，MA-PDDL 无派生数值 :: NOTICE 2.3
;; 【不可落域】14.24 :: 冲锋后的后续战斗/结果时点由控制层阶段驱动 :: NOTICE 2.7

;; 【规则】14.1/14.22/14.3 冲锋准入：can-charge 是骑兵资格、未移动、非轻骑兵且非低士气、目标同时被常规进攻，以及地形天气禁令的合取。
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：14.1/14.22/14.3 冲锋准入：can-charge 是骑兵资格、未移动、非轻骑兵且非低士气、目标同时被常规进攻，以及地形天气禁令的合取。
; 移动力与查表条件（>= (mp ?u) 1、charge-table）仍由动作前置检查。
(:derived (can-charge ?u - unit ?h1 - hex)
    (exists (?h0 - hex)
      (and
        (cavalry ?u)
        (at ?u ?h0)
        (adjacent ?h0 ?h1)
        (enemy-occupied ?h1)
        (not (moved ?u))
        (not (light-cavalry ?u))
        (not (low-morale-unit ?u))
        (also-attacked ?h1)
        (not (woods ?h1))
        (not (orchard ?h1))
        (not (town ?h1))
        (not (castle ?h1))
        (not (fortified ?h1))
        (not (fortification ?h1))
        (not (slope-up ?h0 ?h1))
        (not (stream-edge ?h0 ?h1))
        (not (bridge-edge ?h0 ?h1))
        (not (mud))
        (not (night))
        (not (fire-charge-forbidden ?h0))
        (not (fire-charge-forbidden ?h1))
        (not (road-march ?u))
        (not (charged ?h1))
        (not (charged-unit ?u)))))

;; 【规则】14.1/14.22：只有骑兵能成为冲锋单位；被冲锋标记的格必须由某个已冲锋骑兵产生；被冲锋格不得是工事化阵地。
;; 【方言】[约束] PDDL3
;; 【代码】
;; 规则主干：14.1/14.22：只有骑兵能成为冲锋单位；被冲锋标记的格必须由某个已冲锋骑兵产生；被冲锋格不得是工事化阵地。
(:constraints
  (and
    (always (forall (?u - unit)
      (imply (charged-unit ?u) (cavalry ?u))))
    (always (forall (?h - hex)
      (imply (charged ?h) (exists (?u - unit) (and (cavalry ?u) (charged-unit ?u))))))
    (always (forall (?h - hex)
      (imply (charged ?h) (not (fortified ?h)))))))


;; 【规则】14.2 冲锋结算：PDDL+ 用 1 时间单位的 durative-action 表示一次冲锋，条件/效果与数值版 charge 一致（时长由控制层给出）。
;; 【方言】[连续] PDDL+
;; 【代码】
;; 规则主干：14.2 冲锋结算：PDDL+ 用 1 时间单位的 durative-action 表示一次冲锋，条件/效果与数值版 charge 一致（时长由控制层给出）。
(:durative-action timed-charge
    :parameters (?u - unit ?h0 ?h1 - hex ?c - column ?d - roll ?res - result)
    :duration (= ?duration 1)
    :condition (and
      (at start (phase-charge))
      (at start (cavalry ?u))
      (at start (at ?u ?h0))
      (at start (adjacent ?h0 ?h1))
      (at start (enemy-occupied ?h1))
      (at start (not (moved ?u)))
      (at start (not (light-cavalry ?u)))
      (at start (not (low-morale-unit ?u)))
      (at start (also-attacked ?h1))
      (at start (not (woods ?h1)))
      (at start (not (orchard ?h1)))
      (at start (not (town ?h1)))
      (at start (not (castle ?h1)))
      (at start (not (fortified ?h1)))
      (at start (not (fortification ?h1)))
      (at start (not (slope-up ?h0 ?h1)))
      (at start (not (stream-edge ?h0 ?h1)))
      (at start (not (bridge-edge ?h0 ?h1)))
      (at start (not (mud)))
      (at start (not (night)))
      (at start (not (fire-charge-forbidden ?h0)))
      (at start (not (fire-charge-forbidden ?h1)))
      (at start (not (road-march ?u)))
      (at start (not (charged ?h1)))
      (at start (not (charged-unit ?u)))
      (at start (>= (mp ?u) 1))
      (at start (charge-table ?c ?d ?res))
      (over all (phase-charge))
      (over all (at ?u ?h0)))
    :effect (and
      (at end (charged ?h1))
      (at end (charged-unit ?u))
      (at end (assign (mp ?u) 0))
      (at end (when (= ?res Ae)
        (and (eliminated ?u) (not (at ?u ?h0)))))
      (at end (when (= ?res Pr)
        (and (reduced ?u) (square-hex ?h1) (road-cost-doubled ?h1))))
      (at end (when (= ?res OR)
        (and (not (at ?u ?h0)) (at ?u ?h1)))))
  )

;; 【规则】14-charge 行动层 HTN（HDDL 1.0）：冲锋掷骰、冲锋执行、冲锋结果分支
;; 【方言】[HDDL] 层次任务
;; 【代码】
;; 规则主干：14-charge 行动层 HTN（HDDL 1.0）：冲锋掷骰、冲锋执行、冲锋结果分支
; ------------------------------------------------------------
; 14-charge — HDDL 1.0（:typing :hierarchy :negative-preconditions）
; 输入谓词（问题数据/控制层预计算）：can-charge（14.1/14.22/14.3 全部前置的判定结果）、
;   charge-roll-input、outcome-ae、outcome-pr、outcome-breakthrough（冲锋表查表结果分支）。
; ------------------------------------------------------------
(define (domain napoleon-charge-hddl)
  (:requirements :typing :hierarchy :negative-preconditions)
  (:types
    hex - object
    unit - object
  )
  (:predicates
    (phase-charge)
    (at ?u - unit ?h - hex)
    (adjacent ?h1 ?h2 - hex)
    (cavalry ?u - unit)
    (enemy-occupied ?h - hex)
    (can-charge ?u - unit ?h0 - hex ?h1 - hex)
    (charged ?h - hex)
    (charged-unit ?u - unit)
    (charge-rolled ?u - unit)
    (charge-resolved ?u - unit)
    (charge-roll-input ?u - unit ?h1 - hex)
    (outcome-ae ?u - unit)
    (outcome-pr ?u - unit)
    (outcome-breakthrough ?u - unit)
    (eliminated ?u - unit)
    (reduced ?u - unit)
    (square-hex ?h - hex)
    (road-cost-doubled ?h - hex)
  )
  ;; 【不可落域】14.2 :: HDDL 无概率效果，冲锋 D6 掷骰与冲锋表查表由控制层随机源判定后以 charge-roll-input/outcome 系列 提供 :: NOTICE 2.8
  ;; 【不可落域】14.24 :: 冲锋后的后续战斗结果依赖控制层阶段时序，HDDL 无事件引擎 :: NOTICE 2.7
  (:tasks
    (charge-roll-task ?u - unit ?h0 ?h1 - hex)
    (charge-execute ?u - unit ?h0 ?h1 - hex)
    (charge-result-task ?u - unit ?h0 ?h1 - hex)
    (charge-phase ?u - unit ?h0 ?h1 - hex)
  )
  (:action roll-charge
    :parameters (?u - unit ?h0 ?h1 - hex)
    :precondition (and
      (phase-charge)
      (can-charge ?u ?h0 ?h1)
      (not (charged-unit ?u))
      (not (charge-rolled ?u))
      (charge-roll-input ?u ?h1)
    )
    :effect (charge-rolled ?u)
  )
  (:action charge
    :parameters (?u - unit ?h0 ?h1 - hex)
    :precondition (and
      (phase-charge)
      (can-charge ?u ?h0 ?h1)
      (charge-rolled ?u)
      (not (charged ?h1))
      (not (charged-unit ?u))
    )
    :effect (and (charged ?h1) (charged-unit ?u) (charge-resolved ?u))
  )
  (:action charge-outcome-ae
    :parameters (?u - unit ?h0 - hex)
    :precondition (and (charge-resolved ?u) (outcome-ae ?u) (at ?u ?h0))
    :effect (and (eliminated ?u) (not (at ?u ?h0)))
  )
  (:action charge-outcome-pr
    :parameters (?u - unit ?h1 - hex)
    :precondition (and (charge-resolved ?u) (outcome-pr ?u))
    :effect (and (reduced ?u) (square-hex ?h1) (road-cost-doubled ?h1))
  )
  (:action charge-outcome-breakthrough
    :parameters (?u - unit ?h0 ?h1 - hex)
    :precondition (and
      (charge-resolved ?u)
      (outcome-breakthrough ?u)
      (at ?u ?h0)
      (adjacent ?h0 ?h1)
    )
    :effect (and (not (at ?u ?h0)) (at ?u ?h1))
  )
  (:method m-charge-roll
    :parameters (?u - unit ?h0 ?h1 - hex)
    :task (charge-roll-task ?u ?h0 ?h1)
    :precondition (and
      (phase-charge)
      (can-charge ?u ?h0 ?h1)
      (charge-roll-input ?u ?h1)
    )
    :ordered-subtasks (and (t1 (roll-charge ?u ?h0 ?h1)))
  )
  (:method m-charge-execute
    :parameters (?u - unit ?h0 ?h1 - hex)
    :task (charge-execute ?u ?h0 ?h1)
    :precondition (and
      (phase-charge)
      (can-charge ?u ?h0 ?h1)
      (charge-rolled ?u)
    )
    :ordered-subtasks (and (t1 (charge ?u ?h0 ?h1)))
  )
  (:method m-charge-result-ae
    :parameters (?u - unit ?h0 ?h1 - hex)
    :task (charge-result-task ?u ?h0 ?h1)
    :precondition (and (charge-resolved ?u) (outcome-ae ?u) (at ?u ?h0))
    :ordered-subtasks (and (t1 (charge-outcome-ae ?u ?h0)))
  )
  (:method m-charge-result-pr
    :parameters (?u - unit ?h0 ?h1 - hex)
    :task (charge-result-task ?u ?h0 ?h1)
    :precondition (and (charge-resolved ?u) (outcome-pr ?u))
    :ordered-subtasks (and (t1 (charge-outcome-pr ?u ?h1)))
  )
  (:method m-charge-result-or
    :parameters (?u - unit ?h0 ?h1 - hex)
    :task (charge-result-task ?u ?h0 ?h1)
    :precondition (and
      (charge-resolved ?u)
      (outcome-breakthrough ?u)
      (at ?u ?h0)
      (adjacent ?h0 ?h1)
    )
    :ordered-subtasks (and (t1 (charge-outcome-breakthrough ?u ?h0 ?h1)))
  )
  (:method m-charge-phase
    :parameters (?u - unit ?h0 ?h1 - hex)
    :task (charge-phase ?u ?h0 ?h1)
    :precondition (and
      (phase-charge)
      (can-charge ?u ?h0 ?h1)
      (charge-roll-input ?u ?h1)
    )
    :subtasks (and
      (t1 (charge-roll-task ?u ?h0 ?h1))
      (t2 (charge-execute ?u ?h0 ?h1))
      (t3 (charge-result-task ?u ?h0 ?h1))
    )
    :ordering (and (< t1 t2) (< t2 t3))
  )
)

;; 【规则】14-charge — RDDL 2.0（IPPC 2011）自包含模型：冲锋掷骰/查表/冲锋结果（14.1-14.3）
;; 【方言】[随机] RDDL
;; 【代码】
// 规则主干：RDDL 2.0（IPPC 2011）自包含模型：冲锋掷骰/查表/冲锋结果（14.1-14.3）
// 14-charge — RDDL 2.0 (IPPC 2011) self-contained model
// source: domain/chapter/14-charge.rules.md
// r14.2.1.1 charge: cavalry, not moved this phase, non-light, non-low-morale,
// with a friendly regular attack already on the target (also-attacked), target
// not woods/orchard/town/castle/fortified/fortification, no up-slope / stream /
// bridge edge, not mud/night, no fire on either hex, not road-march, target not
// already charged, unit not already charged, mp >= 1.  A prior roll-charge
// stores the D6 in charge-roll(?u) (uniform 1/6, Discrete(roll, ...)); charge
// looks it up in charge-table(column, roll, result) (14.21).
// Results (14.23): Ae eliminates the charger and removes it from its hex; Pr
// reduces it and marks the target square-hex / road-cost-doubled; OR breaks
// through into the defender's hex.
// NOTICE §5.1: charge-table and terrain data are problem data;
// NOTICE §1.x: no natural-language issue is decided by this block.
domain charge-14 {
	requirements = { reward-deterministic };

	types {
		unit : object;
		hex : object;
		column : { @c1, @c2, @c3, @c4, @c5 };
		roll : { @r1, @r2, @r3, @r4, @r5, @r6 };
		result : { @Ae, @Ar, @Ar2, @Ar3, @Dr, @Dr2, @Dr3, @Dr4, @De, @Ex, @Sk, @R1, @S, @R2, @Pr, @Pr1, @Pr2, @OR };
	};

	pvariables {
		charge-table(column, roll, result) : { non-fluent, bool, default = false };
		cavalry(unit) : { non-fluent, bool, default = false };
		light-cavalry(unit) : { non-fluent, bool, default = false };
		low-morale(unit) : { non-fluent, bool, default = false };
		moved(unit) : { non-fluent, bool, default = false };
		road-march(unit) : { non-fluent, bool, default = false };
		also-attacked(hex) : { non-fluent, bool, default = false };
		woods(hex) : { non-fluent, bool, default = false };
		orchard(hex) : { non-fluent, bool, default = false };
		town(hex) : { non-fluent, bool, default = false };
		castle(hex) : { non-fluent, bool, default = false };
		fortified(hex) : { non-fluent, bool, default = false };
		fortification(hex) : { non-fluent, bool, default = false };
		enemy-occupied(hex) : { non-fluent, bool, default = false };
		fire-charge-forbidden(hex) : { non-fluent, bool, default = false };
		slope-up(hex, hex) : { non-fluent, bool, default = false };
		stream-edge(hex, hex) : { non-fluent, bool, default = false };
		bridge-edge(hex, hex) : { non-fluent, bool, default = false };
		adjacent(hex, hex) : { non-fluent, bool, default = false };
		mud : { non-fluent, bool, default = false };
		night : { non-fluent, bool, default = false };

		at(unit, hex) : { state-fluent, bool, default = false };
		charged(hex) : { state-fluent, bool, default = false };
		charged-unit(unit) : { state-fluent, bool, default = false };
		eliminated(unit) : { state-fluent, bool, default = false };
		reduced(unit) : { state-fluent, bool, default = false };
		square-hex(hex) : { state-fluent, bool, default = false };
		road-cost-doubled(hex) : { state-fluent, bool, default = false };
		mp(unit) : { state-fluent, real, default = 0.0 };
		has-charge-roll(unit) : { state-fluent, bool, default = false };
		charge-roll(unit) : { state-fluent, roll, default = @r1 };
		phase-charge : { state-fluent, bool, default = false };

		roll-charge(unit, hex) : { action-fluent, bool, default = false };
		charge(unit, hex, result) : { action-fluent, bool, default = false };
		control-begin-charge : { action-fluent, bool, default = false };
		control-end-charge : { action-fluent, bool, default = false };
	};

	cpfs {
		at'(?u, ?h) =
			if ( ( exists_{?res : result} [ charge(?u, ?h, ?res) ^ ( ?res == @OR ) ] ) )
			then KronDelta(true)
			else if ( at(?u, ?h) ^
			          ( exists_{?to : hex, ?res : result} [
			              charge(?u, ?to, ?res) ^ ( ( ?res == @Ae ) | ( ?res == @OR ) )
			            ] ) )
			then KronDelta(false)
			else KronDelta(at(?u, ?h));

		eliminated'(?u) =
			if ( ( exists_{?to : hex, ?res : result} [ charge(?u, ?to, ?res) ^ ( ?res == @Ae ) ] ) )
			then KronDelta(true) else KronDelta(eliminated(?u));

		reduced'(?u) =
			if ( ( exists_{?to : hex, ?res : result} [ charge(?u, ?to, ?res) ^ ( ?res == @Pr ) ] ) )
			then KronDelta(true) else KronDelta(reduced(?u));

		square-hex'(?h) =
			if ( ( exists_{?u : unit, ?res : result} [ charge(?u, ?h, ?res) ^ ( ?res == @Pr ) ] ) )
			then KronDelta(true) else KronDelta(square-hex(?h));

		road-cost-doubled'(?h) =
			if ( ( exists_{?u : unit, ?res : result} [ charge(?u, ?h, ?res) ^ ( ?res == @Pr ) ] ) )
			then KronDelta(true) else KronDelta(road-cost-doubled(?h));

		charged'(?h) =
			if ( ( exists_{?u : unit, ?res : result} [ charge(?u, ?h, ?res) ] ) )
			then KronDelta(true) else KronDelta(charged(?h));

		charged-unit'(?u) =
			if ( ( exists_{?to : hex, ?res : result} [ charge(?u, ?to, ?res) ] ) )
			then KronDelta(true) else KronDelta(charged-unit(?u));

		has-charge-roll'(?u) =
			if ( ( exists_{?to : hex} [ roll-charge(?u, ?to) ] ) ) then KronDelta(true)
			else if ( ( exists_{?to : hex, ?res : result} [ charge(?u, ?to, ?res) ] ) ) then KronDelta(false)
			else KronDelta(has-charge-roll(?u));

		// D6 roll for the charge table (uniform 1/6), stored per unit
		charge-roll'(?u) =
			if ( ( exists_{?to : hex} [ roll-charge(?u, ?to) ] ) )
			then Discrete(roll, @r1 : 1/6, @r2 : 1/6, @r3 : 1/6,
			                    @r4 : 1/6, @r5 : 1/6, @r6 : 1/6)
			else KronDelta(charge-roll(?u));

		// real-valued deterministic CPF (plain expression)
		mp'(?u) =
			if ( ( exists_{?to : hex, ?res : result} [ charge(?u, ?to, ?res) ] ) )
			then 0.0 else mp(?u);

		phase-charge' =
			if ( control-begin-charge ) then KronDelta(true)
			else if ( control-end-charge ) then KronDelta(false)
			else KronDelta(phase-charge);
	};

	state-action-constraints {
		// r14.2.1.1 roll-charge: all charge preconditions except the table, plus no old roll
		forall_{?u : unit, ?to : hex} [
			roll-charge(?u, ?to) =>
				phase-charge ^ cavalry(?u) ^ ~moved(?u) ^ ~light-cavalry(?u) ^ ~low-morale(?u) ^
				enemy-occupied(?to) ^ also-attacked(?to) ^
				~woods(?to) ^ ~orchard(?to) ^ ~town(?to) ^ ~castle(?to) ^
				~fortified(?to) ^ ~fortification(?to) ^
				~mud ^ ~night ^ ~fire-charge-forbidden(?to) ^
				~road-march(?u) ^ ~charged(?to) ^ ~charged-unit(?u) ^
				( mp(?u) >= 1.0 ) ^ ~has-charge-roll(?u) ^
				( exists_{?h0 : hex} [
					at(?u, ?h0) ^ adjacent(?h0, ?to) ^
					~slope-up(?h0, ?to) ^ ~stream-edge(?h0, ?to) ^ ~bridge-edge(?h0, ?to) ^
					~fire-charge-forbidden(?h0)
				] )
		];

		// 14.21 charge: the stored roll must be matched by the charge table
		forall_{?u : unit, ?to : hex, ?res : result} [
			charge(?u, ?to, ?res) =>
				phase-charge ^ cavalry(?u) ^ ~moved(?u) ^ ~light-cavalry(?u) ^ ~low-morale(?u) ^
				enemy-occupied(?to) ^ also-attacked(?to) ^
				~woods(?to) ^ ~orchard(?to) ^ ~town(?to) ^ ~castle(?to) ^
				~fortified(?to) ^ ~fortification(?to) ^
				~mud ^ ~night ^ ~fire-charge-forbidden(?to) ^
				~road-march(?u) ^ ~charged(?to) ^ ~charged-unit(?u) ^
				( mp(?u) >= 1.0 ) ^ has-charge-roll(?u) ^
				( exists_{?c : column} [ charge-table(?c, charge-roll(?u), ?res) ] ) ^
				( exists_{?h0 : hex} [
					at(?u, ?h0) ^ adjacent(?h0, ?to) ^
					~slope-up(?h0, ?to) ^ ~stream-edge(?h0, ?to) ^ ~bridge-edge(?h0, ?to) ^
					~fire-charge-forbidden(?h0)
				] )
		];

		control-begin-charge => ~phase-charge;
		control-end-charge => phase-charge;
	};

	reward =
		  ( sum_{?u : unit, ?to : hex, ?res : result} [ if ( charge(?u, ?to, ?res) ) then 1 else 0 ] )
		+ ( sum_{?u : unit, ?to : hex} [ if ( roll-charge(?u, ?to) ) then 0.5 else 0 ] );
}

non-fluents charge-14-nf {
	domain = charge-14;
	objects {
		unit : { red-cav, red-light, blue-inf };
		hex : { h1, h2, h3 };
	};
	non-fluents {
		cavalry(red-cav);
		cavalry(red-light);
		light-cavalry(red-light);
		also-attacked(h2);
		enemy-occupied(h2);
		adjacent(h1, h2);
		adjacent(h2, h1);
		charge-table(@c1, @r1, @OR);
		charge-table(@c1, @r2, @Ae);
		charge-table(@c1, @r3, @Pr);
		charge-table(@c1, @r4, @Ar);
		charge-table(@c1, @r5, @Dr);
		charge-table(@c1, @r6, @OR);
	};
}

instance charge-14-pilot {
	domain = charge-14;
	non-fluents = charge-14-nf;
	init-state {
		at(red-cav, h1);
		at(red-light, h1);
		at(blue-inf, h2);
		mp(red-cav) = 3.0;
		mp(red-light) = 3.0;
		phase-charge = true;
	};
	max-nondef-actions = 1;
	horizon = 5;
	discount = 1.0;
}
