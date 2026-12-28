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
# 9-expulsion 多方言规则源

;; 【规则】9-expulsion 领域声明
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
    (hidden ?u - unit)
    (revealed ?u - unit)
    (adjacent ?h1 ?h2 - hex)
    (at ?u - unit ?h - hex)
    (expelled ?d - unit)
    (movement-ended ?u - unit)
    (must-attack ?u - unit ?d - unit)
    (phase-move)
    (retreat-pending ?d - unit)
    (road-march ?u - unit)
    (side-of ?u - unit ?s - side)
    (vedette ?u - unit)
      (expel-target ?u - unit ?d - unit ?h - hex ?he - hex)
)

;; 【规则】9-expulsion 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：数值声明：本章使用的数值函数。
(:functions
    (attack-strength ?u - unit)
    (defense-strength ?h - hex ?s - side)
    (expelled-count ?d - unit)
    (move-cost ?h - hex)
    (retreat-distance ?u - unit)
    (mp ?u - unit)
  )

;; 【规则】9-expulsion action — 至该格的所有单位战斗力之和”，PDDL 不能聚合，需由状态维护或外部计算。 / 规则 r9.1.1.1
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：至该格的所有单位战斗力之和”，PDDL 不能聚合，需由状态维护或外部计算。
(:action expel
    :parameters (?u - unit ?d - unit ?h ?he - hex ?s - side)
    :precondition (and
      (phase-move)
      (at ?u ?h)
      (at ?d ?he)
      (adjacent ?h ?he)
      (side-of ?u ?s)
      (active ?s)
      (not (side-of ?d ?s))              ; 敌方
      (not (vedette ?u))                 ; 9.14：侦骑不能尝试驱逐
      (>= (mp ?u) (move-cost ?he))       ; 9.11：先支付敌方格的消耗
      (< (expelled-count ?d) 2)          ; 9.21：同一单位最多被驱逐 2 次
    )
    :effect (and
      (decrease (mp ?u) (move-cost ?he))
      ; 9.12：双方展示相关单位
      (not (hidden ?u)) (revealed ?u)
      (not (hidden ?d)) (revealed ?d)

      ; 成功：对侦骑总是成功；否则战斗力比 >= 5:1
      (when
        (or (vedette ?d)
            (>= (/ (attack-strength ?u) (defense-strength ?h ?s)) 5))
        (and
          (not (at ?u ?h))
          (at ?u ?he)                    ; 进入空出的格
          (retreat-pending ?d)           ; 12.3 的撤退 2 格
          (assign (retreat-distance ?d) 2)
          (expelled ?d)
          (increase (expelled-count ?d) 1)))

      ; 失败：移除道路行军标记、移动终止、下一战斗阶段必须进攻
      (when
        (and (not (vedette ?d))
             (< (/ (attack-strength ?u) (defense-strength ?h ?s)) 5))
        (and
          (not (road-march ?u))
          (not (road-march ?d))
          (movement-ended ?u)
          (must-attack ?u ?d))))
  )

;; 【规则】9-expulsion 认知层 — 驱逐的揭示（9.12 双方展示相关单位）与结果感知
;; 【方言】[认知] E-PDDL
;; 【代码】
;; 规则主干：驱逐的揭示（9.12 双方展示相关单位）与结果感知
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
;   - expelled / hidden / revealed / must-attack 是状态事实（9.12 驱逐时双方展示相关单位）；
;     本块用 sensing 观察驱逐结果、announcement 公告，并把 9.12 的展示写成
;     带知识前提的 ontic 动作 reveal-on-expel-attempt。
;   - 9.11/9.12 的多方格控制区与防御战斗力聚合需要动态集合与聚合
;     （NOTICE §2.2 标记）。
; 悬置: 本章无新增自然语言歧义。
;; 【不可落域】9.11 :: 多方格控制区与“至该格所有单位战斗力之和”的防御聚合需要动态集合与求和，E-PDDL 固定对象模型无法表达 :: NOTICE 2.2
;; 【不可落域】9.12 :: 驱逐判定依赖对同格全部单位战斗力的动态聚合，E-PDDL 没有集合/求和运算 :: NOTICE 2.2
(:action announce-expelled
  :act_type announcement
  :parameters (?i - agent ?d - unit)
  :precondition (and
    (expelled ?d)
    ([?i] (expelled ?d)))
  :effect (expelled ?d)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action sense-expelled
  :act_type sensing
  :parameters (?i - agent ?d - unit ?h - hex)
  :precondition (and
    (at ?d ?h)
    (phase-move)
    ([?i] (phase-move)))
  :effect (expelled ?d)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action reveal-on-expel-attempt
  :act_type ontic
  :parameters (?i - agent ?u ?d - unit ?h ?he - hex ?s - side)
  :precondition (and
    (phase-move)
    (at ?u ?h)
    (at ?d ?he)
    (adjacent ?h ?he)
    (side-of ?u ?s)
    (not (side-of ?d ?s))
    ([?i] (at ?u ?h)))
  :effect (and
    (not (hidden ?u))
    (revealed ?u)
    (not (hidden ?d))
    (revealed ?d))
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
; ============================================================

;; 【规则】r9.1.1 驱逐（红蓝双方 agent 版）
;; 【方言】[多智] MA-PDDL
;; 【代码】
;; 规则主干：r9.1.1 驱逐（红蓝双方 agent 版）
; MA-PDDL 确定性档（含 :numeric-fluents）。[数值] expel 为 agent-neutral 共享动作；
; 下面给出红/蓝双方 agent 版。
(:agents red blue)

(:action expel-red
  :agent red
  :parameters (?u - unit ?d - unit ?h ?he - hex ?s - side)
  :precondition (and
    (phase-move)
    (at ?u ?h)
    (at ?d ?he)
    (adjacent ?h ?he)
    (side-of ?u ?s)
    (active ?s)
    (not (side-of ?d ?s))
    (not (vedette ?u))
    (>= (mp ?u) (move-cost ?he))
    (< (expelled-count ?d) 2)
  )
  :effect (and
    (decrease (mp ?u) (move-cost ?he))
    (not (hidden ?u)) (revealed ?u)
    (not (hidden ?d)) (revealed ?d)
    (when
      (or (vedette ?d)
          (>= (/ (attack-strength ?u) (defense-strength ?h ?s)) 5))
      (and
        (not (at ?u ?h))
        (at ?u ?he)
        (retreat-pending ?d)
        (assign (retreat-distance ?d) 2)
        (expelled ?d)
        (increase (expelled-count ?d) 1)))
    (when
      (and (not (vedette ?d))
           (< (/ (attack-strength ?u) (defense-strength ?h ?s)) 5))
      (and
        (not (road-march ?u))
        (not (road-march ?d))
        (movement-ended ?u)
        (must-attack ?u ?d)))
  )
)

(:action expel-blue
  :agent blue
  :parameters (?u - unit ?d - unit ?h ?he - hex ?s - side)
  :precondition (and
    (phase-move)
    (at ?u ?h)
    (at ?d ?he)
    (adjacent ?h ?he)
    (side-of ?u ?s)
    (active ?s)
    (not (side-of ?d ?s))
    (not (vedette ?u))
    (>= (mp ?u) (move-cost ?he))
    (< (expelled-count ?d) 2)
  )
  :effect (and
    (decrease (mp ?u) (move-cost ?he))
    (not (hidden ?u)) (revealed ?u)
    (not (hidden ?d)) (revealed ?d)
    (when
      (or (vedette ?d)
          (>= (/ (attack-strength ?u) (defense-strength ?h ?s)) 5))
      (and
        (not (at ?u ?h))
        (at ?u ?he)
        (retreat-pending ?d)
        (assign (retreat-distance ?d) 2)
        (expelled ?d)
        (increase (expelled-count ?d) 1)))
    (when
      (and (not (vedette ?d))
           (< (/ (attack-strength ?u) (defense-strength ?h ?s)) 5))
      (and
        (not (road-march ?u))
        (not (road-march ?d))
        (movement-ended ?u)
        (must-attack ?u ?d)))
  )
)

;; 【不可落域】9.11 :: 防御战斗力是至该格所有单位战斗力之和（动态集合聚合），MA-PDDL 无集合求和，只能以 defense-strength 问题数据近似 :: NOTICE 2.2

;; 【规则】9.11/9.14 驱逐目标：与敌相邻且不是侦骑的尝试者；expel-target 只合并这些静态条件，战斗力比仍由数值动作判定。
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：9.11/9.14 驱逐目标：与敌相邻且不是侦骑的尝试者；expel-target 只合并这些静态条件，战斗力比仍由数值动作判定。
(:derived (expel-target ?u - unit ?d - unit ?h ?he - hex)
    (and
      (at ?u ?h)
      (at ?d ?he)
      (adjacent ?h ?he)
      (exists (?s - side)
        (and (side-of ?u ?s) (not (side-of ?d ?s))))
      (not (vedette ?u))))

;; 【规则】9.2 驱逐结果的合法状态：被驱逐者必须处于待撤退；失败者必须已结束移动且不再处于道路行军；必须进攻的单位不得保留道路行军。
;; 【方言】[约束] PDDL3
;; 【代码】
;; 规则主干：9.2 驱逐结果的合法状态：被驱逐者必须处于待撤退；失败者必须已结束移动且不再处于道路行军；必须进攻的单位不得保留道路行军。
(:constraints
  (and
    (always (forall (?d - unit)
      (imply (expelled ?d) (retreat-pending ?d))))
    (always (forall (?u - unit)
      (imply (movement-ended ?u) (not (road-march ?u)))))
    (always (forall (?u - unit ?d - unit)
      (imply (must-attack ?u ?d) (not (road-march ?u)))))))

;; 【规则】9-expulsion：本章的驱逐判定是确定性的（战斗力比，不是掷骰）；PPDDL 档要求概率效果，这里登记控制层在移动阶段可掷的 D6 骰面（NOTICE §5.3），不改变 expel 的数值语义。
;; 【方言】[随机] PPDDL
;; 【代码】
;; 规则主干：9-expulsion：本章的驱逐判定是确定性的（战斗力比，不是掷骰）；PPDDL 档要求概率效果，这里登记控制层在移动阶段可掷的 D6 骰面（NOTICE §5.3），不改变 expel 的数值语义。
(:action roll-expulsion-die
    :parameters ()
    :precondition (phase-move)
    :effect (probabilistic
      (/ 1 6) (roll-face r1 d1)
      (/ 1 6) (roll-face r2 d2)
      (/ 1 6) (roll-face r3 d3)
      (/ 1 6) (roll-face r4 d4)
      (/ 1 6) (roll-face r5 d5)
      (/ 1 6) (roll-face r6 d6)
    )
  )

;; 【规则】9.11–9.21 驱逐结算：PDDL+ 把一次驱逐建模为 1 时间单位的 durative-action，成立/失败两支效果与原数值动作一致。
;; 【方言】[连续] PDDL+
;; 【代码】
;; 规则主干：9.11–9.21 驱逐结算：PDDL+ 把一次驱逐建模为 1 时间单位的 durative-action，成立/失败两支效果与原数值动作一致。
(:durative-action timed-expel
    :parameters (?u - unit ?d - unit ?h ?he - hex ?s - side)
    :duration (= ?duration 1)
    :condition (and
      (at start (phase-move))
      (at start (at ?u ?h))
      (at start (at ?d ?he))
      (at start (adjacent ?h ?he))
      (at start (side-of ?u ?s))
      (at start (active ?s))
      (at start (not (side-of ?d ?s)))
      (at start (not (vedette ?u)))
      (at start (>= (mp ?u) (move-cost ?he)))
      (at start (< (expelled-count ?d) 2))
      (over all (phase-move))
      (over all (at ?u ?h))
      (over all (at ?d ?he)))
    :effect (and
      (at end (decrease (mp ?u) (move-cost ?he)))
      (at end (not (hidden ?u)))
      (at end (revealed ?u))
      (at end (not (hidden ?d)))
      (at end (revealed ?d))
      (at end (when
        (or (vedette ?d)
            (>= (/ (attack-strength ?u) (defense-strength ?h ?s)) 5))
        (and
          (not (at ?u ?h))
          (at ?u ?he)
          (retreat-pending ?d)
          (assign (retreat-distance ?d) 2)
          (expelled ?d)
          (increase (expelled-count ?d) 1))))
      (at end (when
        (and (not (vedette ?d))
             (< (/ (attack-strength ?u) (defense-strength ?h ?s)) 5))
        (and
          (not (road-march ?u))
          (not (road-march ?d))
          (movement-ended ?u)
          (must-attack ?u ?d)))))
  )

;; 【规则】9-expulsion 行动层 HTN（HDDL 1.0）：驱逐尝试（揭示双方、成功推进、失败终止移动）
;; 【方言】[HDDL] 层次任务
;; 【代码】
;; 规则主干：9-expulsion 行动层 HTN（HDDL 1.0）：驱逐尝试（揭示双方、成功推进、失败终止移动）
; ------------------------------------------------------------
; 9-expulsion — HDDL 1.0（:typing :hierarchy :negative-preconditions）
; 输入谓词（问题数据/控制层预计算）：can-expel（移动力足够、驱逐次数未满、非侦骑、敌方）、
;   expel-succeeds（防御方为侦骑或战斗力比达到 5:1 的判定结果）。
; HDDL 无动态聚合与数值比较，9.11/9.12 的控制区与防御战斗力由控制层预计算。
; ------------------------------------------------------------
(define (domain napoleon-expulsion-hddl)
  (:requirements :typing :hierarchy :negative-preconditions)
  (:types
    hex side - object
    unit - object
  )
  (:predicates
    (phase-move)
    (at ?u - unit ?h - hex)
    (adjacent ?h1 ?h2 - hex)
    (side-of ?u - unit ?s - side)
    (active ?s - side)
    (hidden ?u - unit)
    (revealed ?u - unit)
    (expelled ?d - unit)
    (retreat-pending ?d - unit)
    (road-march ?u - unit)
    (movement-ended ?u - unit)
    (must-attack ?u - unit ?d - unit)
    (can-expel ?u - unit ?d - unit ?h - hex ?he - hex)
    (expel-succeeds ?u - unit ?d - unit)
    (mp-spent ?u - unit)
  )
  ;; 【不可落域】9.11 :: 无一等堆叠对象与动态集合聚合，多格控制区与防御战斗力合计只能由问题数据预计算 :: NOTICE 2.2
  (:tasks
    (expulsion-reveal ?u - unit ?d - unit)
    (expulsion-attempt ?u - unit ?d - unit ?h ?he - hex)
    (expulsion-phase ?u - unit ?d - unit ?h ?he - hex)
  )
  (:action reveal-attacker
    :parameters (?u - unit)
    :precondition (and (hidden ?u))
    :effect (and (not (hidden ?u)) (revealed ?u))
  )
  (:action reveal-defender
    :parameters (?d - unit)
    :precondition (and (hidden ?d))
    :effect (and (not (hidden ?d)) (revealed ?d))
  )
  (:action pay-expel-cost
    :parameters (?u - unit ?d - unit ?h ?he - hex)
    :precondition (and (phase-move) (can-expel ?u ?d ?h ?he))
    :effect (mp-spent ?u)
  )
  (:action expel-success
    :parameters (?u - unit ?d - unit ?h ?he - hex)
    :precondition (and
      (phase-move)
      (at ?u ?h)
      (at ?d ?he)
      (adjacent ?h ?he)
      (can-expel ?u ?d ?h ?he)
      (expel-succeeds ?u ?d)
    )
    :effect (and
      (not (at ?u ?h))
      (at ?u ?he)
      (retreat-pending ?d)
      (expelled ?d)
    )
  )
  (:action expel-fail
    :parameters (?u - unit ?d - unit ?h ?he - hex)
    :precondition (and
      (phase-move)
      (at ?u ?h)
      (at ?d ?he)
      (adjacent ?h ?he)
      (can-expel ?u ?d ?h ?he)
      (not (expel-succeeds ?u ?d))
    )
    :effect (and
      (not (road-march ?u))
      (not (road-march ?d))
      (movement-ended ?u)
      (must-attack ?u ?d)
    )
  )
  (:method m-reveal-attacker
    :parameters (?u - unit ?d - unit)
    :task (expulsion-reveal ?u ?d)
    :precondition (and (hidden ?u))
    :ordered-subtasks (and (t1 (reveal-attacker ?u)))
  )
  (:method m-reveal-defender
    :parameters (?u - unit ?d - unit)
    :task (expulsion-reveal ?u ?d)
    :precondition (and (not (hidden ?u)) (hidden ?d))
    :ordered-subtasks (and (t1 (reveal-defender ?d)))
  )
  (:method m-reveal-both
    :parameters (?u - unit ?d - unit)
    :task (expulsion-reveal ?u ?d)
    :precondition (and (hidden ?u) (hidden ?d))
    :ordered-subtasks (and
      (t1 (reveal-attacker ?u))
      (t2 (reveal-defender ?d))
    )
  )
  (:method m-expel-success
    :parameters (?u - unit ?d - unit ?h ?he - hex)
    :task (expulsion-attempt ?u ?d ?h ?he)
    :precondition (and
      (phase-move)
      (at ?u ?h)
      (at ?d ?he)
      (adjacent ?h ?he)
      (can-expel ?u ?d ?h ?he)
      (expel-succeeds ?u ?d)
    )
    :ordered-subtasks (and
      (t1 (pay-expel-cost ?u ?d ?h ?he))
      (t2 (expel-success ?u ?d ?h ?he))
    )
  )
  (:method m-expel-fail
    :parameters (?u - unit ?d - unit ?h ?he - hex)
    :task (expulsion-attempt ?u ?d ?h ?he)
    :precondition (and
      (phase-move)
      (at ?u ?h)
      (at ?d ?he)
      (adjacent ?h ?he)
      (can-expel ?u ?d ?h ?he)
      (not (expel-succeeds ?u ?d))
    )
    :ordered-subtasks (and
      (t1 (pay-expel-cost ?u ?d ?h ?he))
      (t2 (expel-fail ?u ?d ?h ?he))
    )
  )
  (:method m-expulsion-phase
    :parameters (?u - unit ?d - unit ?h ?he - hex)
    :task (expulsion-phase ?u ?d ?h ?he)
    :precondition (and (phase-move) (at ?u ?h) (at ?d ?he) (adjacent ?h ?he))
    :subtasks (and
      (t1 (expulsion-reveal ?u ?d))
      (t2 (expulsion-attempt ?u ?d ?h ?he))
    )
    :ordering (and (< t1 t2))
  )
)

;; 【规则】9-expulsion — RDDL 2.0（IPPC 2011）自包含模型：驱逐结算/揭示/等待撤退（9.1-9.2；NOTICE 2.1）
;; 【方言】[随机] RDDL
;; 【代码】
// 规则主干：RDDL 2.0（IPPC 2011）自包含模型：驱逐结算/揭示/等待撤退（9.1-9.2；NOTICE 2.1）
// 9-expulsion — RDDL 2.0 (IPPC 2011) self-contained model
// source: domain/chapter/9-expulsion.rules.md
// 9.11-9.14 expel: in the movement phase an active, non-vedette unit adjacent
// to an enemy pays move-cost(destination) MP, reveals both units (9.12), and:
//   * success when the defender is a vedette or attack-strength / defense-
//     strength >= 5: the attacker enters the vacated hex, the defender becomes
//     retreat-pending with distance 2, is expelled and its expelled-count +1;
//   * failure (defender not vedette and ratio < 5): both lose road-march, the
//     attacker's movement ends and it must-attack in the next combat phase.
// 9.21: a unit can be expelled at most twice.
// expel-success(?u,?d) is an intermediate fluent (deterministic derived ratio).
// NOTICE §5.1: move-cost / attack-strength / defense-strength are problem data;
// NOTICE §1.x: no natural-language issue is decided by this block.
// 【不可落域】9.12 :: 驱逐时双方展示相关单位涉及隐藏信息；RDDL 完全可观察，本块只编码公开的 hidden/revealed 状态转移（隐藏语义由 [认知] 承载） :: NOTICE 2.1
domain expulsion-9 {
	requirements = { reward-deterministic };

	types {
		unit : object;
		hex : object;
		die-face : { @d1, @d2, @d3, @d4, @d5, @d6 };
	};

	pvariables {
		same-side(unit, unit) : { non-fluent, bool, default = false };
		active-unit(unit) : { non-fluent, bool, default = false };
		vedette(unit) : { non-fluent, bool, default = false };
		attack-strength(unit) : { non-fluent, real, default = 1.0 };
		defense-strength(unit) : { non-fluent, real, default = 1.0 };
		move-cost(hex) : { non-fluent, real, default = 1.0 };
		adjacent(hex, hex) : { non-fluent, bool, default = false };

		at(unit, hex) : { state-fluent, bool, default = false };
		mp(unit) : { state-fluent, real, default = 0.0 };
		hidden(unit) : { state-fluent, bool, default = false };
		revealed(unit) : { state-fluent, bool, default = false };
		road-march(unit) : { state-fluent, bool, default = false };
		movement-ended(unit) : { state-fluent, bool, default = false };
		retreat-pending(unit) : { state-fluent, bool, default = false };
		expelled(unit) : { state-fluent, bool, default = false };
		expelled-count(unit) : { state-fluent, int, default = 0 };
		must-attack(unit) : { state-fluent, bool, default = false };
		phase-move : { state-fluent, bool, default = false };
		die-roll : { state-fluent, die-face, default = @d1 };

		expel-success(unit, unit) : { interm-fluent, bool, level = 1 };

		expel(unit, unit) : { action-fluent, bool, default = false };
		control-begin-move : { action-fluent, bool, default = false };
		control-end-move : { action-fluent, bool, default = false };
		roll-expulsion-die : { action-fluent, bool, default = false };
	};

	cpfs {
		// 9.12/9.2: success = defender is a vedette or strength ratio >= 5
		expel-success(?u, ?d) =
			( vedette(?d) | ( ( attack-strength(?u) / defense-strength(?d) ) >= 5.0 ) );

		at'(?u, ?h) =
			if ( ( exists_{?d : unit} [ expel(?u, ?d) ^ expel-success(?u, ?d) ^ at(?d, ?h) ] ) )
			then KronDelta(true)
			else if ( at(?u, ?h) ^ ( exists_{?d : unit} [ expel(?u, ?d) ^ expel-success(?u, ?d) ] ) )
			then KronDelta(false)
			else KronDelta(at(?u, ?h));

		// real-valued deterministic CPF: plain expression (not KronDelta)
		mp'(?u) =
			mp(?u) - ( sum_{?d : unit} [
				if ( expel(?u, ?d) )
				then ( sum_{?he : hex} [ if ( at(?d, ?he) ) then move-cost(?he) else 0.0 ] )
				else 0.0
			] );

		hidden'(?u) =
			if ( ( exists_{?d : unit} [ expel(?u, ?d) | expel(?d, ?u) ] ) )
			then KronDelta(false)
			else KronDelta(hidden(?u));

		revealed'(?u) =
			if ( ( exists_{?d : unit} [ expel(?u, ?d) | expel(?d, ?u) ] ) )
			then KronDelta(true)
			else KronDelta(revealed(?u));

		retreat-pending'(?d) =
			if ( ( exists_{?u : unit} [ expel(?u, ?d) ^ expel-success(?u, ?d) ] ) )
			then KronDelta(true)
			else KronDelta(retreat-pending(?d));

		expelled'(?d) =
			if ( ( exists_{?u : unit} [ expel(?u, ?d) ^ expel-success(?u, ?d) ] ) )
			then KronDelta(true)
			else KronDelta(expelled(?d));

		expelled-count'(?d) =
			if ( ( exists_{?u : unit} [ expel(?u, ?d) ^ expel-success(?u, ?d) ] ) )
			then KronDelta(expelled-count(?d) + 1)
			else KronDelta(expelled-count(?d));

		road-march'(?u) =
			if ( ( exists_{?d : unit} [ expel(?u, ?d) ^ ~expel-success(?u, ?d) ] ) |
			     ( exists_{?d : unit} [ expel(?d, ?u) ^ ~expel-success(?d, ?u) ] ) )
			then KronDelta(false)
			else KronDelta(road-march(?u));

		movement-ended'(?u) =
			if ( ( exists_{?d : unit} [ expel(?u, ?d) ^ ~expel-success(?u, ?d) ] ) )
			then KronDelta(true)
			else KronDelta(movement-ended(?u));

		must-attack'(?u) =
			if ( ( exists_{?d : unit} [ expel(?u, ?d) ^ ~expel-success(?u, ?d) ] ) )
			then KronDelta(true)
			else KronDelta(must-attack(?u));

		phase-move' = if ( control-begin-move ) then KronDelta(true)
		              else if ( control-end-move ) then KronDelta(false)
		              else KronDelta(phase-move);

		die-roll' =
			if ( roll-expulsion-die )
			then Discrete(die-face, @d1 : 1/6, @d2 : 1/6, @d3 : 1/6,
			                        @d4 : 1/6, @d5 : 1/6, @d6 : 1/6)
			else KronDelta(die-roll);
	};

	state-action-constraints {
		forall_{?u : unit, ?d : unit} [
			expel(?u, ?d) =>
				phase-move ^ active-unit(?u) ^ ~vedette(?u) ^ ~same-side(?u, ?d) ^
				( expelled-count(?d) < 2 ) ^
				( mp(?u) >= ( sum_{?he : hex} [ if ( at(?d, ?he) ) then move-cost(?he) else 0.0 ] ) ) ^
				( exists_{?h : hex, ?he : hex} [ at(?u, ?h) ^ at(?d, ?he) ^ adjacent(?h, ?he) ] )
		];

		control-begin-move => ~phase-move;
		control-end-move => phase-move;
		roll-expulsion-die => phase-move;

		// 9.21: at most two expulsions per unit
		forall_{?u : unit} [ ( expelled-count(?u) <= 2 ) ];
		// 9.2: an expelled unit is retreat-pending; a failed expeller must attack
		forall_{?u : unit} [ expelled(?u) => retreat-pending(?u) ];
	};

	reward = ( if ( ( exists_{?u : unit, ?d : unit} [ expel(?u, ?d) ] ) ) then 1 else 0 );
}

non-fluents expulsion-9-nf {
	domain = expulsion-9;
	objects {
		unit : { red-inf-1, red-inf-2, blue-inf-1, blue-inf-2, blue-ved-1 };
		hex : { h1, h2, h3, h4, h5 };
	};
	non-fluents {
		same-side(red-inf-1, red-inf-2);
		same-side(red-inf-2, red-inf-1);
		same-side(blue-inf-1, blue-inf-2);
		same-side(blue-inf-2, blue-inf-1);
		same-side(blue-inf-1, blue-ved-1);
		same-side(blue-ved-1, blue-inf-1);
		same-side(blue-inf-2, blue-ved-1);
		same-side(blue-ved-1, blue-inf-2);
		same-side(red-inf-1, red-inf-1);
		same-side(red-inf-2, red-inf-2);
		same-side(blue-inf-1, blue-inf-1);
		same-side(blue-inf-2, blue-inf-2);
		same-side(blue-ved-1, blue-ved-1);
		active-unit(red-inf-1);
		active-unit(red-inf-2);
		vedette(blue-ved-1);
		attack-strength(red-inf-1) = 6.0;
		attack-strength(red-inf-2) = 5.0;
		attack-strength(blue-inf-1) = 2.0;
		attack-strength(blue-inf-2) = 2.0;
		attack-strength(blue-ved-1) = 1.0;
		defense-strength(blue-inf-1) = 1.0;
		defense-strength(blue-inf-2) = 2.0;
		defense-strength(blue-ved-1) = 2.0;
		defense-strength(red-inf-1) = 2.0;
		defense-strength(red-inf-2) = 2.0;
		adjacent(h1, h2);
		adjacent(h2, h1);
		adjacent(h3, h4);
		adjacent(h4, h3);
		adjacent(h3, h5);
		adjacent(h5, h3);
		move-cost(h1) = 1.0;
		move-cost(h2) = 1.0;
		move-cost(h3) = 1.0;
		move-cost(h4) = 1.0;
		move-cost(h5) = 1.0;
	};
}

instance expulsion-9-pilot {
	domain = expulsion-9;
	non-fluents = expulsion-9-nf;
	init-state {
		at(red-inf-1, h1);
		at(blue-inf-1, h2);
		at(red-inf-2, h3);
		at(blue-ved-1, h4);
		at(blue-inf-2, h5);
		mp(red-inf-1) = 4.0;
		mp(red-inf-2) = 4.0;
		hidden(red-inf-1) = true;
		hidden(red-inf-2) = true;
		hidden(blue-inf-1) = true;
		hidden(blue-inf-2) = true;
		hidden(blue-ved-1) = true;
		road-march(red-inf-1) = true;
		road-march(blue-inf-1) = true;
		phase-move = false;
		die-roll = @d1;
	};
	max-nondef-actions = 1;
	horizon = 5;
	discount = 1.0;
}
