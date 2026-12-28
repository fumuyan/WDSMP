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
# 21-morale 多方言规则源

;; 【规则】21-morale 领域声明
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
    (canceled-order ?u - unit)
    (casualty-recorded ?u - unit)
    (eliminated ?u - unit)
    (formation-of ?u - unit ?f - formation)
    (low-morale-formation ?f - formation)
    (low-morale-unit ?u - unit)
    (out-of-supply ?u - unit)
    (small-formation ?f - formation)
  )

;; 【规则】21-morale 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：数值声明：本章使用的数值函数。
(:functions
    (casualty-marker ?f - formation)
    (full-strength-count ?u - unit)
    (morale-level ?f - formation)
  )

;; 【规则】21-morale derived — 21.1：伤亡标记达到或超过士气低落等级；出现在战斗中的单位少于 3 个的 / 编制（small-formation 数据）只会因缺补给而士气低落，不由此派生触发。
;; 【方言】[派生] PDDL2.2；[数值] PDDL2.1
;; 【代码】
;; 规则主干：21.1：伤亡标记达到或超过士气低落等级；出现在战斗中的单位少于 3 个的；编制（small-formation 数据）只会因缺补给而士气低落，不由此派生触发。
(:derived (low-morale-formation ?f - formation)
    (and
      (>= (casualty-marker ?f) (morale-level ?f))
      (not (small-formation ?f))))

;; 【规则】21-morale derived — 21 的三个触发：编制低士气、断补（17.2）、解除行军命令（20.23）
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：21 的三个触发：编制低士气、断补（17.2）、解除行军命令（20.23）
(:derived (low-morale-unit ?u - unit)
    (or
      (exists (?f - formation)
        (and (formation-of ?u ?f) (low-morale-formation ?f)))
      (out-of-supply ?u)
      (canceled-order ?u)))

;; 【规则】21-morale action — 每个被消灭战斗单位只登记一次；其完整战斗力格数由 full-strength-count 给出。 / 21.3 的重组在 22 的 reorganize* 中反向扣减并清除 casualty-recorded。
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：每个被消灭战斗单位只登记一次；其完整战斗力格数由 full-strength-count 给出。21.3 的重组在 22 的 reorganize* 中反向扣减并清除 casualty-recorded。
(:action record-casualty
    :parameters (?u - combat-unit)
    :precondition (and
      (eliminated ?u)
      (not (casualty-recorded ?u)))
    :effect (and
      (forall (?f - formation)
        (when (formation-of ?u ?f)
          (increase (casualty-marker ?f) (full-strength-count ?u))))
      (casualty-recorded ?u)
    )
  )

;; 【规则】21-morale 认知层 — 伤亡登记/缺补给的观察与公告
;; 【方言】[认知] E-PDDL
;; 【代码】
;; 规则主干：伤亡登记/缺补给的观察与公告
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
;   - casualty-recorded / eliminated / out-of-supply 是状态事实；
;     low-morale-unit / low-morale-formation 是 [派生] 公共规则（由问题数据
;     full-strength-count、morale-level 与 small-formation 判定）。
;   - 本块用 sensing 观察伤亡登记，用 announcement 公告伤亡；
;     低士气判定是公共派生，不需要额外知识层。
;   - 21.1 的 small-formation、full-strength-count 是问题数据（NOTICE §5.1，不是天花板）。
; 悬置（NOTICE §1，保守解释，不写 [不可落域]）:
;   - §1.7 21.1 “出现在战斗中的单位少于 3 个的编制”中的数量口径未定义
;     （战斗中/地图上/完整编制）；当前用问题数据 small-formation 表示该条件。
(:action announce-casualty
  :act_type announcement
  :parameters (?i - agent ?u - unit)
  :precondition (and
    (casualty-recorded ?u)
    ([?i] (casualty-recorded ?u)))
  :effect (casualty-recorded ?u)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action sense-casualty-record
  :act_type sensing
  :parameters (?i - agent ?u - unit)
  :precondition (and
    (eliminated ?u)
    ([?i] (eliminated ?u)))
  :effect (casualty-recorded ?u)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action sense-out-of-supply
  :act_type sensing
  :parameters (?i - agent ?u - unit ?f - formation)
  :precondition (and
    (formation-of ?u ?f)
    ([?i] (formation-of ?u ?f)))
  :effect (out-of-supply ?u)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
; ============================================================

;; 【规则】21.3 伤亡登记（record-casualty，红蓝双方 agent 版）
;; 【方言】[多智] MA-PDDL
;; 【代码】
;; 规则主干：21.3 伤亡登记（record-casualty，红蓝双方 agent 版）
; MA-PDDL 确定性档（含 :numeric-fluents）。[数值] record-casualty 为 agent-neutral 共享动作；
; 下面给出红/蓝双方 agent 版。
; NOTICE §1.7 悬置：21.1 少于 3 个单位的编制口径未定（沿用 small-formation 问题数据）。
(:agents red blue)

(:action record-casualty-red
  :agent red
  :parameters (?u - combat-unit)
  :precondition (and
    (eliminated ?u)
    (not (casualty-recorded ?u))
  )
  :effect (and
    (forall (?f - formation)
      (when (formation-of ?u ?f)
        (increase (casualty-marker ?f) (full-strength-count ?u))))
    (casualty-recorded ?u)
  )
)

(:action record-casualty-blue
  :agent blue
  :parameters (?u - combat-unit)
  :precondition (and
    (eliminated ?u)
    (not (casualty-recorded ?u))
  )
  :effect (and
    (forall (?f - formation)
      (when (formation-of ?u ?f)
        (increase (casualty-marker ?f) (full-strength-count ?u))))
    (casualty-recorded ?u)
  )
)

;; 【规则】21.1/21.2/21.3：小编制不因伤亡标记低士气；低士气单位必有来源（低士气编制/断补/解除行军命令）；被消灭的战斗单位最终必须登记伤亡。
;; 【方言】[约束] PDDL3
;; 【代码】
;; 规则主干：21.1/21.2/21.3：小编制不因伤亡标记低士气；低士气单位必有来源（低士气编制/断补/解除行军命令）；被消灭的战斗单位最终必须登记伤亡。
(:constraints
  (and
    (always (forall (?f - formation)
      (imply (small-formation ?f) (not (low-morale-formation ?f)))))
    (always (forall (?u - unit)
      (imply (low-morale-unit ?u)
        (or (out-of-supply ?u) (canceled-order ?u)
            (exists (?f - formation)
              (and (formation-of ?u ?f) (low-morale-formation ?f)))))))
    (forall (?u - combat-unit)
      (sometime-after (eliminated ?u) (casualty-recorded ?u)))))

;; 【规则】21.2：士气低落的影响之一是重组时掷骰（22.23 的 5–6 消灭、全体撤退回合 +1）；本动作枚举低士气单位的 D6 骰面，由控制层/22 章执行实际重组检定。
;; 【方言】[随机] PPDDL
;; 【代码】
;; 规则主干：21.2：士气低落的影响之一是重组时掷骰（22.23 的 5–6 消灭、全体撤退回合 +1）；本动作枚举低士气单位的 D6 骰面，由控制层/22 章执行实际重组检定。
(:action roll-low-morale-reorg-die
    :parameters (?u - combat-unit)
    :precondition (low-morale-unit ?u)
    :effect (probabilistic
      (/ 1 6) (roll-face r1 d1)
      (/ 1 6) (roll-face r2 d2)
      (/ 1 6) (roll-face r3 d3)
      (/ 1 6) (roll-face r4 d4)
      (/ 1 6) (roll-face r5 d5)
      (/ 1 6) (roll-face r6 d6)
    )
  )

;; 【规则】21.3 被消灭战斗单位自动登记伤亡：PDDL+ 事件在 eliminated 且未登记时，按原师/编制增加 casualty-marker 并置 casualty-recorded。
;; 【方言】[连续] PDDL+
;; 【代码】
;; 规则主干：21.3 被消灭战斗单位自动登记伤亡：PDDL+ 事件在 eliminated 且未登记时，按原师/编制增加 casualty-marker 并置 casualty-recorded。
(:event record-eliminated-casualty
    :parameters (?u - combat-unit)
    :precondition (and (eliminated ?u) (not (casualty-recorded ?u)))
    :effect (and
      (forall (?f - formation)
        (when (formation-of ?u ?f)
          (increase (casualty-marker ?f) (full-strength-count ?u))))
      (casualty-recorded ?u))
  )

;; 【规则】21-morale 行动层 HTN（HDDL 1.0）：伤亡登记、编制士气评估、单位低士气更新
;; 【方言】[HDDL] 层次任务
;; 【代码】
;; 规则主干：21-morale 行动层 HTN（HDDL 1.0）：伤亡登记、编制士气评估、单位低士气更新
; ------------------------------------------------------------
; 21-morale — HDDL 1.0（:typing :hierarchy :negative-preconditions）
; 输入谓词（问题数据/控制层预计算）：formation-low-morale-condition（伤亡标记达到士气低落等级的判定）、
;   small-formation。
; NOTICE §1.7 悬置：21.1 少于 3 个单位的编制口径未定义，本域用 small-formation 输入谓词保守表示。
; ------------------------------------------------------------
(define (domain napoleon-morale-hddl)
  (:requirements :typing :hierarchy :negative-preconditions)
  (:types
    formation - object
    unit - object
    combat-unit - unit
  )
  (:predicates
    (eliminated ?u - unit)
    (casualty-recorded ?u - unit)
    (formation-of ?u - unit ?f - formation)
    (formation-low-morale-condition ?f - formation)
    (small-formation ?f - formation)
    (low-morale-formation ?f - formation)
    (low-morale-unit ?u - unit)
    (out-of-supply ?u - unit)
    (canceled-order ?u - unit)
    (casualty-recorded-formation ?f - formation)
  )
  (:tasks
    (casualty-registration ?u - combat-unit ?f - formation)
    (morale-evaluation ?f - formation)
    (morale-unit-update ?u - unit)
    (morale-phase ?u - combat-unit ?f - formation)
  )
  (:action record-casualty
    :parameters (?u - combat-unit ?f - formation)
    :precondition (and
      (eliminated ?u)
      (not (casualty-recorded ?u))
      (formation-of ?u ?f)
    )
    :effect (and (casualty-recorded ?u) (casualty-recorded-formation ?f))
  )
  (:action mark-low-morale-formation
    :parameters (?f - formation)
    :precondition (and
      (formation-low-morale-condition ?f)
      (not (small-formation ?f))
    )
    :effect (low-morale-formation ?f)
  )
  (:action mark-low-morale-unit-formation
    :parameters (?u - unit ?f - formation)
    :precondition (and (formation-of ?u ?f) (low-morale-formation ?f))
    :effect (low-morale-unit ?u)
  )
  (:action mark-low-morale-unit-supply
    :parameters (?u - unit)
    :precondition (and (out-of-supply ?u))
    :effect (low-morale-unit ?u)
  )
  (:action mark-low-morale-unit-canceled
    :parameters (?u - unit)
    :precondition (and (canceled-order ?u))
    :effect (low-morale-unit ?u)
  )
  (:method m-record-casualty
    :parameters (?u - combat-unit ?f - formation)
    :task (casualty-registration ?u ?f)
    :precondition (and
      (eliminated ?u)
      (not (casualty-recorded ?u))
      (formation-of ?u ?f)
    )
    :ordered-subtasks (and (t1 (record-casualty ?u ?f)))
  )
  (:method m-morale-evaluation
    :parameters (?f - formation)
    :task (morale-evaluation ?f)
    :precondition (and
      (formation-low-morale-condition ?f)
      (not (small-formation ?f))
    )
    :ordered-subtasks (and (t1 (mark-low-morale-formation ?f)))
  )
  (:method m-morale-unit-formation
    :parameters (?u - unit ?f - formation)
    :task (morale-unit-update ?u)
    :precondition (and (formation-of ?u ?f) (low-morale-formation ?f))
    :ordered-subtasks (and (t1 (mark-low-morale-unit-formation ?u ?f)))
  )
  (:method m-morale-unit-supply
    :parameters (?u - unit)
    :task (morale-unit-update ?u)
    :precondition (and (out-of-supply ?u))
    :ordered-subtasks (and (t1 (mark-low-morale-unit-supply ?u)))
  )
  (:method m-morale-unit-canceled
    :parameters (?u - unit)
    :task (morale-unit-update ?u)
    :precondition (and (canceled-order ?u))
    :ordered-subtasks (and (t1 (mark-low-morale-unit-canceled ?u)))
  )
  (:method m-morale-phase
    :parameters (?u - combat-unit ?f - formation)
    :task (morale-phase ?u ?f)
    :precondition (and (formation-low-morale-condition ?f) (not (small-formation ?f)))
    :subtasks (and
      (t1 (morale-evaluation ?f))
      (t2 (morale-unit-update ?u))
    )
    :ordering (and (< t1 t2))
  )
)

;; 【规则】21-morale — RDDL 2.0（IPPC 2011）自包含模型：伤亡登记/士气触发（21.1-21.3）
;; 【方言】[随机] RDDL
;; 【代码】
// 规则主干：RDDL 2.0（IPPC 2011）自包含模型：伤亡登记/士气触发（21.1-21.3）
// 21-morale — RDDL 2.0 (IPPC 2011) self-contained model
// source: domain/chapter/21-morale.rules.md
// 21.1 low-morale-formation(f) = casualty-marker(f) >= morale-level(f) and the
// formation is not small (small-formation is problem data; the "fewer than 3
// units in combat" reading is NOTICE §1.7 suspended).  21.2 low-morale-unit(u)
// = formation low-morale, OR out-of-supply(u), OR canceled-order(u); these
// trigger facts are state/public data consumed by other chapters.
// 21.3 record-casualty(u): an eliminated combat unit is recorded exactly once;
// its formation's casualty-marker increases by full-strength-count(u) and
// casualty-recorded(u) becomes true.  The 22 reorganize* actions decrease the
// marker and clear casualty-recorded.
// The chapter has no intrinsic random rule; roll-d6 is the control-layer D6
// entropy source (NOTICE §5.3), consumed by 22's reorganization rolls.
// NOTICE §5.1: formation-of, full-strength-count, morale-level, small-formation
// and the out-of-supply/canceled-order inputs are problem data.
domain morale-21 {
	requirements = { reward-deterministic };

	types {
		unit : object;
		formation : object;
		die-face : { @d1, @d2, @d3, @d4, @d5, @d6 };
	};

	pvariables {
		formation-of(unit, formation) : { non-fluent, bool, default = false };
		full-strength-count(unit) : { non-fluent, int, default = 1 };
		morale-level(formation) : { non-fluent, int, default = 1 };
		small-formation(formation) : { non-fluent, bool, default = false };

		eliminated(unit) : { state-fluent, bool, default = false };
		casualty-recorded(unit) : { state-fluent, bool, default = false };
		out-of-supply(unit) : { state-fluent, bool, default = false };
		canceled-order(unit) : { state-fluent, bool, default = false };
		casualty-marker(formation) : { state-fluent, int, default = 0 };
		die-roll : { state-fluent, die-face, default = @d1 };

		record-casualty(unit) : { action-fluent, bool, default = false };
		control-supply-cut(unit) : { action-fluent, bool, default = false };
		control-order-canceled(unit) : { action-fluent, bool, default = false };
		roll-d6 : { action-fluent, bool, default = false };
	};

	cpfs {
		eliminated'(?u) = KronDelta(eliminated(?u));

		casualty-recorded'(?u) =
			if ( record-casualty(?u) ) then KronDelta(true)
			else KronDelta(casualty-recorded(?u));

		out-of-supply'(?u) =
			if ( control-supply-cut(?u) ) then KronDelta(true)
			else KronDelta(out-of-supply(?u));

		canceled-order'(?u) =
			if ( control-order-canceled(?u) ) then KronDelta(true)
			else KronDelta(canceled-order(?u));

		// 21.3: add full-strength-count(u) to every formation of u once
		casualty-marker'(?f) =
			KronDelta( casualty-marker(?f) + ( sum_{?u : unit} [
				if ( record-casualty(?u) ^ formation-of(?u, ?f) )
				then full-strength-count(?u) else 0
			] ) );

		die-roll' =
			if ( roll-d6 )
			then Discrete(die-face, @d1 : 1/6, @d2 : 1/6, @d3 : 1/6,
			                        @d4 : 1/6, @d5 : 1/6, @d6 : 1/6)
			else KronDelta(die-roll);
	};

	state-action-constraints {
		// 21.3: eliminated combat unit, recorded only once
		forall_{?u : unit} [
			record-casualty(?u) => eliminated(?u) ^ ~casualty-recorded(?u)
		];

		// 21.1/21.2 derived predicates (low-morale-formation / low-morale-unit)
		// are functions of state + problem data; they are consumed by the 22
		// reorganization actions (low-morale / general-retreat-bonus data) and
		// documented in the block header.  Only the recorded data invariant is
		// enforced here: casualty markers never go negative.
		forall_{?f : formation} [ ( casualty-marker(?f) >= 0 ) ];
	};

	reward = ( if ( ( exists_{?u : unit} [ record-casualty(?u) ] ) ) then 1 else 0 )
	       + ( if ( ( exists_{?u : unit} [ control-supply-cut(?u) | control-order-canceled(?u) ] ) ) then 1 else 0 );
}

non-fluents morale-21-nf {
	domain = morale-21;
	objects {
		unit : { red-inf1, red-inf2, red-inf3 };
		formation : { fr1, fr2 };
	};
	non-fluents {
		formation-of(red-inf1, fr1);
		formation-of(red-inf2, fr1);
		formation-of(red-inf3, fr2);
		full-strength-count(red-inf1) = 3;
		full-strength-count(red-inf2) = 3;
		full-strength-count(red-inf3) = 2;
		morale-level(fr1) = 4;
		morale-level(fr2) = 3;
		small-formation(fr2);
	};
}

instance morale-21-pilot {
	domain = morale-21;
	non-fluents = morale-21-nf;
	init-state {
		eliminated(red-inf1) = true;
		out-of-supply(red-inf2) = true;
		casualty-marker(fr1) = 1;
		casualty-marker(fr2) = 0;
		die-roll = @d1;
	};
	max-nondef-actions = 1;
	horizon = 5;
	discount = 1.0;
}
