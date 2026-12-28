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
# 5-leaders 多方言规则源

;; 【规则】5-leaders 领域声明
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
    (adjacent ?h1 ?h2 - hex)
    (is-commander ?l - leader)
    (leader-retreat-pending ?l - leader)
    (same-org ?u - combat-unit ?o - officer)
    (at ?l - leader ?h - hex)
    (captured ?l - leader)
    (is-commander ?l - leader)
    (leader-at-risk ?l - leader)
    (off-map ?l - leader)
      (leader-capturable ?l - leader)
)

;; 【规则】5-leaders 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：数值声明：本章使用的数值函数。
(:functions
    (av ?l - leader)
    (return-turn ?l - leader)
    (turn)
  )

;; 【规则】5-leaders action — leader-at-risk 由 12.3/13.x 等触发条件置真（相邻敌方战斗单位且其控制区覆盖该格， / 或作为炮击目标且炮击取得相应结果）；此处执行 1–5 移开 / 6 被俘。
;; 【方言】[随机] PPDDL
;; 【代码】
;; 规则主干：leader-at-risk 由 12.3/13.x 等触发条件置真（相邻敌方战斗单位且其控制区覆盖该格，或作为炮击目标且炮击取得相应结果）；此处执行 1–5 移开；6 被俘。
(:action leader-capture-check
    :parameters (?l - leader ?h ?to - hex)
    :precondition (and
      (leader-at-risk ?l)
      (at ?l ?h)
      (not (captured ?l))
    )
    :effect (probabilistic
      (/ 5 6)
      (and (not (at ?l ?h)) (at ?l ?to) (not (leader-at-risk ?l)))
      (/ 1 6)
      (and (not (at ?l ?h)) (off-map ?l) (captured ?l) (not (leader-at-risk ?l)))
    )
  )

;; 【规则】5-leaders action — ---------- 5.42：与己方战斗单位堆叠的将领撤退检定（5/6 随堆叠撤退，1/6 被俘） ----------
;; 【方言】[随机] PPDDL
;; 【代码】
;; 规则主干：5.42：与己方战斗单位堆叠的将领撤退检定（5/6 随堆叠撤退，1/6 被俘）
(:action leader-retreat-check
    :parameters (?l - leader ?h ?to - hex)
    :precondition (and
      (leader-retreat-pending ?l)
      (at ?l ?h)
      (not (captured ?l))
    )
    :effect (probabilistic
      (/ 5 6)
      (and (not (at ?l ?h)) (at ?l ?to) (not (leader-retreat-pending ?l)))
      (/ 1 6)
      (and (not (at ?l ?h)) (off-map ?l) (captured ?l) (not (leader-retreat-pending ?l)))
    )
  )

;; 【规则】5-leaders action — ---------- 5.52：替代军官在两回合后的指挥阶段开始返回 ----------
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：5.52：替代军官在两回合后的指挥阶段开始返回
(:action leader-returns
    :parameters (?l - leader ?h - hex)
    :precondition (and
      (off-map ?l)
      (not (captured ?l))
      (not (is-commander ?l))
      (= (turn) (return-turn ?l))
      (exists (?u - combat-unit ?h2 - hex)
        (and (at ?u ?h2)
             (or (= ?h2 ?h) (adjacent ?h2 ?h))
             (or (is-commander ?l)
                 (exists (?o - officer) (and (= ?o ?l) (same-org ?u ?o))))))
    )
    :effect (and
      (not (off-map ?l))
      (at ?l ?h)
      (decrease (av ?l) 1)
    )
  )

;; 【规则】5-leaders 认知层 — 将领风险/去向的感知与公告（随机掷骰的边界见标记）
;; 【方言】[认知] E-PDDL
;; 【代码】
;; 规则主干：将领风险/去向的感知与公告（随机掷骰的边界见标记）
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
;   - leader-at-risk / leader-retreat-pending / captured / off-map 是状态事实；
;     “将领被俘”只有观察者知道，本块用 sensing 观察风险、announcement 公告被俘。
;   - 5.42 的“5/6 随堆叠撤退、1/6 被俘”是随机掷骰：E-PDDL 无概率效果，
;     骰点结果只能由控制层作为公开事件/问题数据给出（NOTICE §2.8 标记）。
;   - 5.23/5.3/5.41 的将领-编制-堆叠组合需要动态集合与聚合（NOTICE §2.2 标记）。
; 悬置: 本章无新增自然语言歧义。
;; 【不可落域】5.23 :: 将领、编制与战后推进的组合需要动态堆叠集合与聚合，E-PDDL 固定对象模型无法表达 :: NOTICE 2.2
;; 【不可落域】5.3 :: 将领与编制的指挥/堆叠关系依赖动态集合身份，E-PDDL 只能用固定对象与同格谓词近似 :: NOTICE 2.2
;; 【不可落域】5.41 :: 与己方战斗单位堆叠的将领撤退/战后推进需要动态堆叠身份与集合聚合，E-PDDL 无法表达 :: NOTICE 2.2
;; 【不可落域】5.42 :: 将领撤退检定是 5/6 与 1/6 的随机掷骰结果，E-PDDL 没有概率效果，只能由控制层作为公开事件提供 :: NOTICE 2.8
(:action announce-leader-fate
  :act_type announcement
  :parameters (?i - agent ?l - leader)
  :precondition (and
    (captured ?l)
    ([?i] (captured ?l)))
  :effect (captured ?l)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action sense-leader-at-risk
  :act_type sensing
  :parameters (?i - agent ?l - leader ?h - hex)
  :precondition (and
    (at ?l ?h)
    (is-commander ?l)
    ([?i] (is-commander ?l)))
  :effect (leader-at-risk ?l)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action order-leader-retreat-check
  :act_type ontic
  :parameters (?i - agent ?l - leader ?h - hex)
  :precondition (and
    (leader-at-risk ?l)
    (at ?l ?h)
    (not (captured ?l))
    ([?i] (leader-at-risk ?l)))
  :effect (leader-retreat-pending ?l)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
; ============================================================

;; 【规则】5.52 替代军官两回合后返回（红蓝双方 agent 版）；5.3/5.41/5.42 检出 NOTICE 天花板
;; 【方言】[多智] MA-PDDL
;; 【代码】
;; 规则主干：5.52 替代军官两回合后返回（红蓝双方 agent 版）；5.3/5.41/5.42 检出 NOTICE 天花板
; MA-PDDL 确定性档（含 :numeric-fluents）。[数值] leader-returns 为 agent-neutral 共享动作；
; 下面给出红/蓝双方 agent 版。5.41/5.42 的将领行动检定是概率效果，见下 markers。
(:agents red blue)

(:action leader-returns-red
  :agent red
  :parameters (?l - leader ?h - hex)
  :precondition (and
    (off-map ?l)
    (not (captured ?l))
    (not (is-commander ?l))
    (= (turn) (return-turn ?l))
    (exists (?u - combat-unit ?h2 - hex)
      (and (at ?u ?h2)
           (or (= ?h2 ?h) (adjacent ?h2 ?h))
           (or (is-commander ?l)
               (exists (?o - officer) (and (= ?o ?l) (same-org ?u ?o))))))
  )
  :effect (and
    (not (off-map ?l))
    (at ?l ?h)
    (decrease (av ?l) 1)
  )
)

(:action leader-returns-blue
  :agent blue
  :parameters (?l - leader ?h - hex)
  :precondition (and
    (off-map ?l)
    (not (captured ?l))
    (not (is-commander ?l))
    (= (turn) (return-turn ?l))
    (exists (?u - combat-unit ?h2 - hex)
      (and (at ?u ?h2)
           (or (= ?h2 ?h) (adjacent ?h2 ?h))
           (or (is-commander ?l)
               (exists (?o - officer) (and (= ?o ?l) (same-org ?u ?o))))))
  )
  :effect (and
    (not (off-map ?l))
    (at ?l ?h)
    (decrease (av ?l) 1)
  )
)

;; 【不可落域】5.3 :: 将领与编制/堆叠的组合（统帅与所属编制、战后推进堆叠）需要动态集合身份，MA-PDDL 无一等堆叠对象 :: NOTICE 2.2
;; 【不可落域】5.41 :: 将领被俘/移开的 1–5/6 掷骰需要概率效果，MA-PDDL 确定性档不能表达（由 PPDDL/控制层承载） :: NOTICE 2.8
;; 【不可落域】5.42 :: 与己方战斗单位堆叠的将领撤退检定（5/6 随堆叠撤退、1/6 被俘）为概率效果 :: NOTICE 2.8

;; 【规则】5.3/5.42 将领被俘判定：被俘的将领不在图上且不再是可检定目标；leader-capturable 给出仍可执行被俘检定的将领。
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：5.3/5.42 将领被俘判定：被俘的将领不在图上且不再是可检定目标；leader-capturable 给出仍可执行被俘检定的将领。
(:derived (leader-capturable ?l - leader)
    (and
      (leader-at-risk ?l)
      (not (captured ?l))
      (not (off-map ?l))
      (exists (?h - hex) (at ?l ?h))))

;; 【规则】5.3/5.42/5.52 将领处置的不变式：被俘 ⇒ 离图且不在图上；待撤退检定的将领不得同时已被俘。
;; 【方言】[约束] PDDL3
;; 【代码】
;; 规则主干：5.3/5.42/5.52 将领处置的不变式：被俘 ⇒ 离图且不在图上；待撤退检定的将领不得同时已被俘。
(:constraints
  (and
    (always (forall (?l - leader)
      (imply (captured ?l) (off-map ?l))))
    (always (forall (?l - leader)
      (imply (captured ?l) (not (exists (?h - hex) (at ?l ?h))))))
    (always (forall (?l - leader)
      (imply (leader-retreat-pending ?l) (not (captured ?l)))))))


;; 【规则】5.52 替代军官在两回合后的指挥阶段开始自动返回：PDDL+ 事件在 off-map 的替代军官满足返回回合与邻接条件时复位。
;; 【方言】[连续] PDDL+
;; 【代码】
;; 规则主干：5.52 替代军官在两回合后的指挥阶段开始自动返回：PDDL+ 事件在 off-map 的替代军官满足返回回合与邻接条件时复位。
(:event return-replacement-officer
    :parameters (?l - leader ?h - hex ?u - combat-unit ?h2 - hex)
    :precondition (and
      (off-map ?l)
      (not (captured ?l))
      (not (is-commander ?l))
      (= (turn) (return-turn ?l))
      (at ?u ?h2)
      (or (= ?h2 ?h) (adjacent ?h2 ?h))
      (exists (?o - officer) (and (= ?o ?l) (same-org ?u ?o))))
    :effect (and
      (not (off-map ?l))
      (at ?l ?h)
      (decrease (av ?l) 1))
  )


;; 【规则】5-leaders 行动层 HTN（HDDL 1.0）：将领风险检定、随堆叠撤退、替代军官返回
;; 【方言】[HDDL] 层次任务
;; 【代码】
;; 规则主干：5-leaders 行动层 HTN（HDDL 1.0）：将领风险检定、随堆叠撤退、替代军官返回
; ------------------------------------------------------------
; 5-leaders — HDDL 1.0（:typing :hierarchy :negative-preconditions）
; 输入谓词（问题数据/控制层预计算）：leader-at-risk、leader-retreat-pending、
;   return-due、enemy-adjacent、retreat-hex。
; 5.41/5.42 的 5/6 与 1/6 分支由控制层随机源先行判定，本域以输入谓词选择分支。
; ------------------------------------------------------------
(define (domain napoleon-leaders-hddl)
  (:requirements :typing :hierarchy :negative-preconditions)
  (:types
    hex - object
    unit - object
    leader officer commander - unit
  )
  (:predicates
    (at ?l - leader ?h - hex)
    (leader-at-risk ?l - leader)
    (leader-retreat-pending ?l - leader)
    (captured ?l - leader)
    (off-map ?l - leader)
    (is-commander ?l - leader)
    (return-due ?l - leader)
    (enemy-adjacent ?l - leader ?h - hex)
    (retreat-hex ?h1 ?h2 - hex)
  )
  ;; 【不可落域】5.41 :: HDDL 无概率效果，1–5 移开与 6 被俘的随机分支由控制层随机源判定后以输入谓词提供 :: NOTICE 2.8
  ;; 【不可落域】5.42 :: HDDL 无概率效果，5/6 随堆叠撤退与 1/6 被俘的随机分支由控制层随机源判定 :: NOTICE 2.8
  (:tasks
    (leader-risk-resolution ?l - leader ?h ?to - hex)
    (leader-retreat-resolution ?l - leader ?h ?to - hex)
    (leader-return ?l - leader ?h - hex)
    (leader-risk-mark ?l - leader ?h - hex)
  )
  (:action leader-risk-escape
    :parameters (?l - leader ?h ?to - hex)
    :precondition (and
      (leader-at-risk ?l)
      (at ?l ?h)
      (not (captured ?l))
      (retreat-hex ?h ?to)
    )
    :effect (and (not (at ?l ?h)) (at ?l ?to) (not (leader-at-risk ?l)))
  )
  (:action leader-risk-captured
    :parameters (?l - leader ?h - hex)
    :precondition (and (leader-at-risk ?l) (at ?l ?h) (not (captured ?l)))
    :effect (and
      (not (at ?l ?h))
      (off-map ?l)
      (captured ?l)
      (not (leader-at-risk ?l))
    )
  )
  (:action leader-retreat-escape
    :parameters (?l - leader ?h ?to - hex)
    :precondition (and
      (leader-retreat-pending ?l)
      (at ?l ?h)
      (not (captured ?l))
      (retreat-hex ?h ?to)
    )
    :effect (and (not (at ?l ?h)) (at ?l ?to) (not (leader-retreat-pending ?l)))
  )
  (:action leader-retreat-captured
    :parameters (?l - leader ?h - hex)
    :precondition (and (leader-retreat-pending ?l) (at ?l ?h) (not (captured ?l)))
    :effect (and
      (not (at ?l ?h))
      (off-map ?l)
      (captured ?l)
      (not (leader-retreat-pending ?l))
    )
  )
  (:action leader-returns
    :parameters (?l - leader ?h - hex)
    :precondition (and
      (off-map ?l)
      (not (captured ?l))
      (not (is-commander ?l))
      (return-due ?l)
    )
    :effect (and (not (off-map ?l)) (at ?l ?h))
  )
  (:action mark-leader-at-risk
    :parameters (?l - leader ?h - hex)
    :precondition (and (at ?l ?h) (enemy-adjacent ?l ?h))
    :effect (leader-at-risk ?l)
  )
  (:method m-leader-risk-escape
    :parameters (?l - leader ?h ?to - hex)
    :task (leader-risk-resolution ?l ?h ?to)
    :precondition (and (leader-at-risk ?l) (at ?l ?h) (retreat-hex ?h ?to))
    :ordered-subtasks (and (t1 (leader-risk-escape ?l ?h ?to)))
  )
  (:method m-leader-risk-capture
    :parameters (?l - leader ?h ?to - hex)
    :task (leader-risk-resolution ?l ?h ?to)
    :precondition (and (leader-at-risk ?l) (at ?l ?h) (not (retreat-hex ?h ?to)))
    :ordered-subtasks (and (t1 (leader-risk-captured ?l ?h)))
  )
  (:method m-leader-retreat-escape
    :parameters (?l - leader ?h ?to - hex)
    :task (leader-retreat-resolution ?l ?h ?to)
    :precondition (and (leader-retreat-pending ?l) (at ?l ?h) (retreat-hex ?h ?to))
    :ordered-subtasks (and (t1 (leader-retreat-escape ?l ?h ?to)))
  )
  (:method m-leader-retreat-capture
    :parameters (?l - leader ?h ?to - hex)
    :task (leader-retreat-resolution ?l ?h ?to)
    :precondition (and (leader-retreat-pending ?l) (at ?l ?h) (not (retreat-hex ?h ?to)))
    :ordered-subtasks (and (t1 (leader-retreat-captured ?l ?h)))
  )
  (:method m-leader-return
    :parameters (?l - leader ?h - hex)
    :task (leader-return ?l ?h)
    :precondition (and
      (off-map ?l)
      (not (captured ?l))
      (not (is-commander ?l))
      (return-due ?l)
    )
    :ordered-subtasks (and (t1 (leader-returns ?l ?h)))
  )
  (:method m-leader-risk-mark
    :parameters (?l - leader ?h - hex)
    :task (leader-risk-mark ?l ?h)
    :precondition (and (at ?l ?h) (enemy-adjacent ?l ?h))
    :ordered-subtasks (and (t1 (mark-leader-at-risk ?l ?h)))
  )
)

;; 【规则】5-leaders — RDDL 2.0（IPPC 2011）自包含模型：将领风险检定/随堆叠撤退/替代军官返回（5.3/5.41/5.42/5.52）
;; 【方言】[随机] RDDL
;; 【代码】
// 规则主干：RDDL 2.0（IPPC 2011）自包含模型：将领风险检定/随堆叠撤退/替代军官返回（5.3/5.41/5.42/5.52）
// 5-leaders — RDDL 2.0 (IPPC 2011) self-contained model
// source: domain/chapter/5-leaders.rules.md
// 5.3/5.41/5.42: a leader at risk (or pending retreat) is checked with a D6:
// 1-5 = moved/escaped, 6 = captured (off-map).  A single Bernoulli(5/6)
// intermediate fluent is sampled once per step and shared by the CPFs of at',
// captured', off-map' (RDDL intermediate nodes are evaluated before state CPFs).
// 5.52: an off-map (not captured) leader returns at return-turn to a hex with a
// friendly combat unit in or adjacent to it (same-org check as data).
// 21.2 low-morale AV -1 is the _low-morale variant of the check action.
// NOTICE §5.2: leader-at-risk / leader-retreat-pending are set by other
// chapters or the control layer (control-mark-* actions here).
// NOTICE §1.x: no natural-language issue is decided by this block.
domain leaders-5 {
	requirements = { reward-deterministic };

	types {
		unit : object;
		hex : object;
	};

	pvariables {
		leader(unit) : { non-fluent, bool, default = false };
		officer(unit) : { non-fluent, bool, default = false };
		is-commander(unit) : { non-fluent, bool, default = false };
		combat-unit(unit) : { non-fluent, bool, default = false };
		same-org(unit, unit) : { non-fluent, bool, default = false };
		adjacent(hex, hex) : { non-fluent, bool, default = false };
		return-turn(unit) : { non-fluent, int, default = 0 };
		av(unit) : { non-fluent, int, default = 3 };

		at(unit, hex) : { state-fluent, bool, default = false };
		captured(unit) : { state-fluent, bool, default = false };
		off-map(unit) : { state-fluent, bool, default = false };
		leader-at-risk(unit) : { state-fluent, bool, default = false };
		leader-retreat-pending(unit) : { state-fluent, bool, default = false };
		turn : { state-fluent, int, default = 1 };

		check-move(unit) : { interm-fluent, bool, level = 1 };

		leader-capture-check(unit, hex) : { action-fluent, bool, default = false };
		leader-retreat-check(unit, hex) : { action-fluent, bool, default = false };
		leader-returns(unit, hex) : { action-fluent, bool, default = false };
		control-mark-at-risk(unit) : { action-fluent, bool, default = false };
		control-mark-retreat-pending(unit) : { action-fluent, bool, default = false };
		advance-turn : { action-fluent, bool, default = false };
	};

	cpfs {
		// 5.41/5.42: 5/6 survive, 1/6 captured (a D6 outcome of 1..5 vs 6)
		check-move(?l) = Bernoulli(5/6);

		at'(?l, ?h) =
			if ( leader-returns(?l, ?h) |
			     ( ( leader-capture-check(?l, ?h) | leader-retreat-check(?l, ?h) ) ^ check-move(?l) ) )
			then KronDelta(true)
			else if ( ( exists_{?to : hex} [ leader-capture-check(?l, ?to) | leader-retreat-check(?l, ?to) ] ) )
			then KronDelta(false)
			else KronDelta(at(?l, ?h));

		captured'(?l) =
			if ( ( exists_{?to : hex} [ leader-capture-check(?l, ?to) | leader-retreat-check(?l, ?to) ] ) ^ ~check-move(?l) )
			then KronDelta(true)
			else KronDelta(captured(?l));

		off-map'(?l) =
			if ( ( exists_{?to : hex} [ leader-capture-check(?l, ?to) | leader-retreat-check(?l, ?to) ] ) ^ ~check-move(?l) )
			then KronDelta(true)
			else if ( ( exists_{?h : hex} [ leader-returns(?l, ?h) ] ) )
			then KronDelta(false)
			else KronDelta(off-map(?l));

		leader-at-risk'(?l) =
			if ( control-mark-at-risk(?l) )
			then KronDelta(true)
			else if ( ( exists_{?to : hex} [ leader-capture-check(?l, ?to) ] ) )
			then KronDelta(false)
			else KronDelta(leader-at-risk(?l));

		leader-retreat-pending'(?l) =
			if ( control-mark-retreat-pending(?l) )
			then KronDelta(true)
			else if ( ( exists_{?to : hex} [ leader-retreat-check(?l, ?to) ] ) )
			then KronDelta(false)
			else KronDelta(leader-retreat-pending(?l));

		// 5.52: returning reduces AV by 1
		av'(?l) =
			if ( ( exists_{?h : hex} [ leader-returns(?l, ?h) ] ) )
			then KronDelta(av(?l) - 1)
			else KronDelta(av(?l));

		turn' = if ( advance-turn ) then KronDelta(turn + 1) else KronDelta(turn);
	};

	state-action-constraints {
		// 5.41: leader at risk (1-5 displaced, 6 captured)
		forall_{?l : unit, ?to : hex} [
			leader-capture-check(?l, ?to) =>
				leader(?l) ^ leader-at-risk(?l) ^ ~captured(?l) ^ ~off-map(?l) ^
				( exists_{?h : hex} [ at(?l, ?h) ] )
		];

		// 5.42: leader retreating with a stack (1-5 retreats, 6 captured)
		forall_{?l : unit, ?to : hex} [
			leader-retreat-check(?l, ?to) =>
				leader(?l) ^ leader-retreat-pending(?l) ^ ~captured(?l) ^ ~off-map(?l) ^
				( exists_{?h : hex} [ at(?l, ?h) ] )
		];

		// 5.52: alternative officer returns two turns later
		forall_{?l : unit, ?h : hex} [
			leader-returns(?l, ?h) =>
				leader(?l) ^ off-map(?l) ^ ~captured(?l) ^ ~is-commander(?l) ^
				( turn == return-turn(?l) ) ^
				( exists_{?u : unit} [
					combat-unit(?u) ^
					( at(?u, ?h) | ( exists_{?h2 : hex} [ at(?u, ?h2) ^ adjacent(?h, ?h2) ] ) ) ^
					( is-commander(?l) | same-org(?u, ?l) )
				] )
		];

		forall_{?l : unit} [
			control-mark-at-risk(?l) => leader(?l) ^ ~captured(?l) ^ ~off-map(?l)
		];
		forall_{?l : unit} [
			control-mark-retreat-pending(?l) =>
				leader(?l) ^ ~captured(?l) ^ ~off-map(?l) ^
				( exists_{?h : hex} [ at(?l, ?h) ] )
		];

		// invariants: captured => off-map and not on the map; pending/at-risk
		// leaders are on the map and not captured
		forall_{?l : unit} [ captured(?l) => off-map(?l) ];
		forall_{?l : unit} [ captured(?l) => ~( exists_{?h : hex} [ at(?l, ?h) ] ) ];
		forall_{?l : unit} [ leader-at-risk(?l) => ~captured(?l) ];
		forall_{?l : unit} [ leader-retreat-pending(?l) => ~captured(?l) ];
	};

	reward =
		  ( if ( ( exists_{?l : unit, ?h : hex} [ leader-returns(?l, ?h) ] ) ) then 1 else 0 )
		+ ( if ( ( exists_{?l : unit, ?to : hex} [ leader-capture-check(?l, ?to) | leader-retreat-check(?l, ?to) ] ) ) then 1 else 0 );
}

non-fluents leaders-5-nf {
	domain = leaders-5;
	objects {
		unit : { red-leader, blue-leader, red-inf1, blue-inf };
		hex : { h1, h2, h3 };
	};
	non-fluents {
		leader(red-leader);
		leader(blue-leader);
		officer(red-leader);
		combat-unit(red-inf1);
		combat-unit(blue-inf);
		same-org(red-inf1, red-leader);
		adjacent(h1, h2);
		adjacent(h2, h1);
		adjacent(h1, h3);
		adjacent(h3, h1);
		return-turn(blue-leader) = 2;
		av(red-leader) = 3;
		av(blue-leader) = 4;
		av(red-inf1) = 2;
		av(blue-inf) = 2;
	};
}

instance leaders-5-pilot {
	domain = leaders-5;
	non-fluents = leaders-5-nf;
	init-state {
		at(red-leader, h1);
		at(red-inf1, h1);
		at(blue-inf, h2);
		leader-at-risk(red-leader);
		leader-retreat-pending(red-leader);
		off-map(blue-leader);
		captured(blue-leader) = false;
		turn = 1;
	};
	max-nondef-actions = 1;
	horizon = 4;
	discount = 1.0;
}
