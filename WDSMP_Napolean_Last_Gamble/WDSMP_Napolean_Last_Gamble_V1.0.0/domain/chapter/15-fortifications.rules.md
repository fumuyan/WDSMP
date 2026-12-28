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
# 15-fortifications 多方言规则源

;; 【规则】15-fortifications 领域声明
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
    (artillery ?u - unit)
    (at ?u - unit ?h - hex)
    (castle ?h - hex)
    (castle-active ?h - hex)
    (cavalry ?u - unit)
    (fortification ?h - hex)
    (fortification-forbidden)
    (fire-fortification-forbidden ?h - hex)
    (castle-defense ?h - hex)
    (low-morale-unit ?u - unit)
    (infantry ?u - unit)
    (moved ?u - unit)
    (phase-move)
    (vehicle ?u - unit)
      (fortification-building ?h - hex)
)

;; 【规则】15-fortifications 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：数值声明：本章使用的数值函数。
(:functions
    (infantry-count ?h - hex)
  )

;; 【规则】15-fortifications derived — 这些修正落在 4.x（控制区）、11.x（兵种协同/地形）、12.x（结果）、 / 13.x（炮击）、14.x（冲锋）的前置或效果里，本域只写构筑动作与城堡生效的派生。
;; 【方言】[派生] PDDL2.2；[数值] PDDL2.1
;; 【代码】
;; 规则主干：这些修正落在 4.x（控制区）、11.x（兵种协同/地形）、12.x（结果）、；13.x（炮击）、14.x（冲锋）的前置或效果里，本域只写构筑动作与城堡生效的派生。
(:derived (castle-active ?h - hex)
    (and
      (castle ?h)
      (<= (infantry-count ?h) 2)
      (not (exists (?u - unit)
             (and (at ?u ?h)
                  (or (artillery ?u) (cavalry ?u) (vehicle ?u)))))))

;; 【规则】15-fortifications derived — 15.22：城堡防御修正生效（城堡有效且并非全部守军士气低落）
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：15.22：城堡防御修正生效（城堡有效且并非全部守军士气低落）
(:derived (castle-defense ?h - hex)
    (and (castle-active ?h)
         (exists (?u - unit) (and (at ?u ?h) (not (low-morale-unit ?u))))))

;; 【规则】15-fortifications action — 构筑格中至少有 2 个在本移动阶段未移动的步兵；城镇中只需 2 点兵力的步兵。 / 规则 r15.3.2.1
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 规则主干：构筑格中至少有 2 个在本移动阶段未移动的步兵；城镇中只需 2 点兵力的步兵。
  (:action build-fortification
    :parameters (?h - hex ?i1 ?i2 - unit)
    :precondition (and
      (phase-move)
      (at ?i1 ?h)
      (at ?i2 ?h)
      (infantry ?i1)
      (infantry ?i2)
      (not (= ?i1 ?i2))
      (not (moved ?i1))
      (not (moved ?i2))
      (not (fortification ?h))
      ; 23.13/23.15：天气/着火格禁止构筑工事化阵地
      (not (fortification-forbidden))
      (not (fire-fortification-forbidden ?h))
    )
    :effect (and (fortification ?h))
  )

;; 【规则】15.33 构筑工事化阵地——掷骰表（1 完成，2–6 施工中）；fortification-building 已移入 [经典] 声明块
;; 【方言】[随机] PPDDL
;; 【代码】
;; 规则主干：15.33 构筑工事化阵地——掷骰表（1 完成，2–6 施工中）；fortification-building 已移入 [经典] 声明块
(:action build-fortification-roll
    :parameters (?h - hex ?i1 ?i2 - unit)
    :precondition (and
      (phase-move)
      (at ?i1 ?h)
      (at ?i2 ?h)
      (infantry ?i1)
      (infantry ?i2)
      (not (= ?i1 ?i2))
      (not (moved ?i1))
      (not (moved ?i2))
      (not (fortification ?h))
      (not (fortification-building ?h))
      (not (fortification-forbidden))
      (not (fire-fortification-forbidden ?h))
    )
    :effect (probabilistic
      (/ 1 6)
      (and (fortification ?h) (not (fortification-building ?h)))
      (/ 5 6)
      (and (fortification-building ?h) (not (fortification ?h)))
    )
  )

;; 【规则】15-fortifications 认知层 — 构筑进度/工事存在的观察与公告
;; 【方言】[认知] E-PDDL
;; 【代码】
;; 规则主干：构筑进度/工事存在的观察与公告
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
;   - fortification / moved 是状态事实（15.2 的工事存在与 15.3 的构筑条件）；
;     本块用 sensing 观察单位是否本阶段未移动、该格是否已有工事，并公告工事落成。
;   - 15.31 工事化阵地防御加倍与 15.33 构筑进度需要取整/派生数值（NOTICE §2.3 标记）。
;   - 15.33 构筑工事掷骰的时刻由控制层触发（NOTICE §2.7 标记），
;     掷骰结果本身是随机结果（NOTICE §2.8 标记）。
; 悬置: 本章无新增自然语言歧义。
;; 【不可落域】15.31 :: 工事化阵地防御加倍与构筑进度需要倍率/取整，E-PDDL 数值语言没有 floor/ceil 与派生数值函数 :: NOTICE 2.3
;; 【不可落域】15.33 :: 构筑工事掷骰的触发时机由控制层阶段信号驱动，E-PDDL 没有自动事件引擎 :: NOTICE 2.7
;; 【不可落域】15.33 :: 构筑工事掷骰（1 完成，2–6 施工中）是随机结果，E-PDDL 没有概率效果 :: NOTICE 2.8
(:action announce-fortification
  :act_type announcement
  :parameters (?i - agent ?h - hex)
  :precondition (and
    (fortification ?h)
    ([?i] (fortification ?h)))
  :effect (fortification ?h)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action observe-unit-moved
  :act_type sensing
  :parameters (?i - agent ?u - unit ?h - hex)
  :precondition (and
    (phase-move)
    (at ?u ?h)
    ([?i] (phase-move)))
  :effect (moved ?u)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action sense-fortification
  :act_type sensing
  :parameters (?i - agent ?h - hex)
  :precondition (and
    (phase-move)
    ([?i] (phase-move)))
  :effect (fortification ?h)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
; ============================================================

;; 【规则】r15.3.2.1 构筑工事化阵地（红蓝双方 agent 版）；15.33 掷骰为 NOTICE 天花板
;; 【方言】[多智] MA-PDDL
;; 【代码】
;; 规则主干：r15.3.2.1 构筑工事化阵地（红蓝双方 agent 版）；15.33 掷骰为 NOTICE 天花板
; MA-PDDL 确定性档（含 :numeric-fluents）。[经典] build-fortification 为 agent-neutral 共享动作；
; 下面给出红/蓝双方 agent 版。
(:agents red blue)

(:action build-fortification-red
  :agent red
  :parameters (?h - hex ?i1 ?i2 - unit)
  :precondition (and
    (phase-move)
    (at ?i1 ?h)
    (at ?i2 ?h)
    (infantry ?i1)
    (infantry ?i2)
    (not (= ?i1 ?i2))
    (not (moved ?i1))
    (not (moved ?i2))
    (not (fortification ?h))
    (not (fortification-forbidden))
    (not (fire-fortification-forbidden ?h))
  )
  :effect (and (fortification ?h))
)

(:action build-fortification-blue
  :agent blue
  :parameters (?h - hex ?i1 ?i2 - unit)
  :precondition (and
    (phase-move)
    (at ?i1 ?h)
    (at ?i2 ?h)
    (infantry ?i1)
    (infantry ?i2)
    (not (= ?i1 ?i2))
    (not (moved ?i1))
    (not (moved ?i2))
    (not (fortification ?h))
    (not (fortification-forbidden))
    (not (fire-fortification-forbidden ?h))
  )
  :effect (and (fortification ?h))
)

;; 【不可落域】15.31 :: 工事化阵地防御加倍需要比例运算与取整/派生数值，MA-PDDL 数值语言无 floor/ceil（用问题数据/动作变体近似） :: NOTICE 2.3
;; 【不可落域】15.33 :: 构筑工事化阵地的掷骰（1 完成，2–6 施工中）为概率效果，MA-PDDL 确定性档不能表达 :: NOTICE 2.8

;; 【规则】15.33 工事化与施工中互斥；15.22 城堡防御修正只在城堡生效时成立。
;; 【方言】[约束] PDDL3
;; 【代码】
;; 规则主干：15.33 工事化与施工中互斥；15.22 城堡防御修正只在城堡生效时成立。
(:constraints
  (and
    (always (forall (?h - hex)
      (not (and (fortification ?h) (fortification-building ?h)))))
    (always (forall (?h - hex)
      (imply (castle-defense ?h) (castle-active ?h))))))


;; 【规则】15.3 构筑工事化阵地：PDDL+ 用 1 时间单位的 durative-action 表示两名单步兵的构筑，条件与原 action 一致、结束时落 fortification。
;; 【方言】[连续] PDDL+
;; 【代码】
;; 规则主干：15.3 构筑工事化阵地：PDDL+ 用 1 时间单位的 durative-action 表示两名单步兵的构筑，条件与原 action 一致、结束时落 fortification。
(:durative-action timed-build-fortification
    :parameters (?h - hex ?i1 ?i2 - unit)
    :duration (= ?duration 1)
    :condition (and
      (at start (phase-move))
      (at start (at ?i1 ?h))
      (at start (at ?i2 ?h))
      (at start (infantry ?i1))
      (at start (infantry ?i2))
      (at start (not (= ?i1 ?i2)))
      (at start (not (moved ?i1)))
      (at start (not (moved ?i2)))
      (at start (not (fortification ?h)))
      (at start (not (fortification-building ?h)))
      (at start (not (fortification-forbidden)))
      (at start (not (fire-fortification-forbidden ?h)))
      (over all (phase-move))
      (over all (at ?i1 ?h))
      (over all (at ?i2 ?h)))
    :effect (at end (fortification ?h))
  )

;; 【规则】15-fortifications 行动层 HTN（HDDL 1.0）：构筑工事化阵地、构筑掷骰、城堡防御生效
;; 【方言】[HDDL] 层次任务
;; 【代码】
;; 规则主干：15-fortifications 行动层 HTN（HDDL 1.0）：构筑工事化阵地、构筑掷骰、城堡防御生效
; ------------------------------------------------------------
; 15-fortifications — HDDL 1.0（:typing :hierarchy :negative-preconditions）
; 输入谓词（问题数据/控制层预计算）：can-build-fortification（同格 2 个未移动步兵等 15.32 条件）、
;   build-roll-success、build-roll-progress（15.33 掷骰结果）、castle-conditions-ok、
;   castle-garrison-not-all-low。
; ------------------------------------------------------------
(define (domain napoleon-fortifications-hddl)
  (:requirements :typing :hierarchy :negative-preconditions)
  (:types
    hex - object
    unit - object
  )
  (:predicates
    (phase-move)
    (at ?u - unit ?h - hex)
    (infantry ?u - unit)
    (fortification ?h - hex)
    (fortification-forbidden)
    (fire-fortification-forbidden ?h - hex)
    (fortification-building ?h - hex)
    (can-build-fortification ?h - hex ?i1 - unit ?i2 - unit)
    (build-roll-success ?h - hex)
    (build-roll-progress ?h - hex)
    (castle ?h - hex)
    (castle-conditions-ok ?h - hex)
    (castle-active ?h - hex)
    (castle-garrison-not-all-low ?h - hex)
    (castle-defense ?h - hex)
  )
  ;; 【不可落域】15.33 :: HDDL 无概率效果，构筑工事化阵地的 1 或 2–6 掷骰由控制层随机源判定后以 build-roll 输入谓词 提供 :: NOTICE 2.8
  (:tasks
    (build-fortification-task ?h - hex ?i1 ?i2 - unit)
    (fortification-roll-task ?h - hex ?i1 ?i2 - unit)
    (castle-defense-task ?h - hex)
    (fortification-phase ?h - hex ?i1 ?i2 - unit)
  )
  (:action build-fortification
    :parameters (?h - hex ?i1 ?i2 - unit)
    :precondition (and
      (phase-move)
      (can-build-fortification ?h ?i1 ?i2)
      (not (fortification ?h))
      (not (fortification-forbidden))
      (not (fire-fortification-forbidden ?h))
    )
    :effect (fortification ?h)
  )
  (:action build-fortification-roll-complete
    :parameters (?h - hex ?i1 ?i2 - unit)
    :precondition (and
      (phase-move)
      (can-build-fortification ?h ?i1 ?i2)
      (not (fortification ?h))
      (not (fortification-building ?h))
      (not (fortification-forbidden))
      (not (fire-fortification-forbidden ?h))
      (build-roll-success ?h)
    )
    :effect (fortification ?h)
  )
  (:action build-fortification-roll-progress
    :parameters (?h - hex ?i1 ?i2 - unit)
    :precondition (and
      (phase-move)
      (can-build-fortification ?h ?i1 ?i2)
      (not (fortification ?h))
      (not (fortification-building ?h))
      (not (fortification-forbidden))
      (not (fire-fortification-forbidden ?h))
      (build-roll-progress ?h)
    )
    :effect (fortification-building ?h)
  )
  (:action confirm-castle-active
    :parameters (?h - hex)
    :precondition (and (castle ?h) (castle-conditions-ok ?h))
    :effect (castle-active ?h)
  )
  (:action confirm-castle-defense
    :parameters (?h - hex)
    :precondition (and (castle-active ?h) (castle-garrison-not-all-low ?h))
    :effect (castle-defense ?h)
  )
  (:method m-build-fortification
    :parameters (?h - hex ?i1 ?i2 - unit)
    :task (build-fortification-task ?h ?i1 ?i2)
    :precondition (and
      (phase-move)
      (can-build-fortification ?h ?i1 ?i2)
      (not (fortification ?h))
      (not (fortification-forbidden))
      (not (fire-fortification-forbidden ?h))
    )
    :ordered-subtasks (and (t1 (build-fortification ?h ?i1 ?i2)))
  )
  (:method m-build-roll-complete
    :parameters (?h - hex ?i1 ?i2 - unit)
    :task (fortification-roll-task ?h ?i1 ?i2)
    :precondition (and
      (phase-move)
      (can-build-fortification ?h ?i1 ?i2)
      (not (fortification ?h))
      (not (fortification-building ?h))
      (build-roll-success ?h)
    )
    :ordered-subtasks (and (t1 (build-fortification-roll-complete ?h ?i1 ?i2)))
  )
  (:method m-build-roll-progress
    :parameters (?h - hex ?i1 ?i2 - unit)
    :task (fortification-roll-task ?h ?i1 ?i2)
    :precondition (and
      (phase-move)
      (can-build-fortification ?h ?i1 ?i2)
      (not (fortification ?h))
      (not (fortification-building ?h))
      (build-roll-progress ?h)
    )
    :ordered-subtasks (and (t1 (build-fortification-roll-progress ?h ?i1 ?i2)))
  )
  (:method m-castle-defense
    :parameters (?h - hex)
    :task (castle-defense-task ?h)
    :precondition (and (castle ?h) (castle-conditions-ok ?h))
    :ordered-subtasks (and
      (t1 (confirm-castle-active ?h))
      (t2 (confirm-castle-defense ?h))
    )
  )
  (:method m-fortification-phase
    :parameters (?h - hex ?i1 ?i2 - unit)
    :task (fortification-phase ?h ?i1 ?i2)
    :precondition (and (phase-move) (can-build-fortification ?h ?i1 ?i2))
    :subtasks (and
      (t1 (fortification-roll-task ?h ?i1 ?i2))
      (t2 (castle-defense-task ?h))
    )
    :ordering (and (< t1 t2))
  )
)

;; 【规则】15-fortifications — RDDL 2.0（IPPC 2011）自包含模型：构筑工事化阵地/掷骰/城堡修正（15.2/15.3）
;; 【方言】[随机] RDDL
;; 【代码】
// 规则主干：RDDL 2.0（IPPC 2011）自包含模型：构筑工事化阵地/掷骰/城堡修正（15.2/15.3）
// 15-fortifications — RDDL 2.0 (IPPC 2011) self-contained model
// source: domain/chapter/15-fortifications.rules.md
// r15.3.2.1 build-fortification: in the movement phase a hex with at least two
// unmoved infantry units becomes a fortification, unless already fortified /
// forbidden by weather or fire.  build-fortification-roll (15.33) uses a D6:
// 1 = completed, 2-6 = fortification-building (Bernoulli(1/6) intermediate).
// 15.22 castle-active / castle-defense are derived predicates consumed by the
// combat modifiers: a castle hex is active with <= 2 infantry and no
// artillery/cavalry/vehicle; castle-defense holds when castle-active and at
// least one defender is not low-morale.  They are documented here; the CPFs
// encode only the public fortification/building state.
// NOTICE §5.1: terrain/weather/fire data are problem data;
// NOTICE §1.x: no natural-language issue is decided by this block.
domain fortifications-15 {
	requirements = { reward-deterministic };

	types {
		unit : object;
		hex : object;
		die-face : { @d1, @d2, @d3, @d4, @d5, @d6 };
	};

	pvariables {
		infantry(unit) : { non-fluent, bool, default = false };
		artillery(unit) : { non-fluent, bool, default = false };
		cavalry(unit) : { non-fluent, bool, default = false };
		vehicle(unit) : { non-fluent, bool, default = false };
		moved(unit) : { non-fluent, bool, default = false };
		castle(hex) : { non-fluent, bool, default = false };
		low-morale(unit) : { non-fluent, bool, default = false };
		fortification-forbidden : { non-fluent, bool, default = false };
		fire-fortification-forbidden(hex) : { non-fluent, bool, default = false };

		at(unit, hex) : { state-fluent, bool, default = false };
		fortification(hex) : { state-fluent, bool, default = false };
		fortification-building(hex) : { state-fluent, bool, default = false };
		phase-move : { state-fluent, bool, default = false };
		die-roll : { state-fluent, die-face, default = @d1 };

		build-success : { interm-fluent, bool, level = 1 };

		build-fortification(hex) : { action-fluent, bool, default = false };
		build-fortification-roll(hex) : { action-fluent, bool, default = false };
		control-begin-move : { action-fluent, bool, default = false };
		control-end-move : { action-fluent, bool, default = false };
		roll-d6 : { action-fluent, bool, default = false };
	};

	cpfs {
		at'(?u, ?h) = KronDelta(at(?u, ?h));

		// 15.33: 1/6 completes, 5/6 building
		build-success = Bernoulli(1/6);

		fortification'(?h) =
			if ( build-fortification(?h) ) then KronDelta(true)
			else if ( build-fortification-roll(?h) ^ build-success ) then KronDelta(true)
			else KronDelta(fortification(?h));

		fortification-building'(?h) =
			if ( build-fortification-roll(?h) ^ ~build-success ) then KronDelta(true)
			else if ( build-fortification-roll(?h) ^ build-success ) then KronDelta(false)
			else if ( build-fortification(?h) ) then KronDelta(false)
			else KronDelta(fortification-building(?h));

		phase-move' =
			if ( control-begin-move ) then KronDelta(true)
			else if ( control-end-move ) then KronDelta(false)
			else KronDelta(phase-move);

		die-roll' =
			if ( roll-d6 )
			then Discrete(die-face, @d1 : 1/6, @d2 : 1/6, @d3 : 1/6,
			                        @d4 : 1/6, @d5 : 1/6, @d6 : 1/6)
			else KronDelta(die-roll);
	};

	state-action-constraints {
		// r15.3.2.1: at least two unmoved infantry in the hex
		forall_{?h : hex} [
			build-fortification(?h) =>
				phase-move ^ ~fortification(?h) ^ ~fortification-forbidden ^
				~fire-fortification-forbidden(?h) ^
				( ( sum_{?u : unit} [ if ( at(?u, ?h) ^ infantry(?u) ^ ~moved(?u) ) then 1 else 0 ] ) >= 2 )
		];
		forall_{?h : hex} [
			build-fortification-roll(?h) =>
				phase-move ^ ~fortification(?h) ^ ~fortification-building(?h) ^
				~fortification-forbidden ^ ~fire-fortification-forbidden(?h) ^
				( ( sum_{?u : unit} [ if ( at(?u, ?h) ^ infantry(?u) ^ ~moved(?u) ) then 1 else 0 ] ) >= 2 )
		];

		control-begin-move => ~phase-move;
		control-end-move => phase-move;

		// 15.33: fortification and building are mutually exclusive
		forall_{?h : hex} [ ~( fortification(?h) ^ fortification-building(?h) ) ];
	};

	reward = ( if ( ( exists_{?h : hex} [ build-fortification(?h) | build-fortification-roll(?h) ] ) ) then 1 else 0 );
}

non-fluents fortifications-15-nf {
	domain = fortifications-15;
	objects {
		unit : { red-inf1, red-inf2, red-art, red-cav };
		hex : { h1, h2 };
	};
	non-fluents {
		infantry(red-inf1);
		infantry(red-inf2);
		artillery(red-art);
		cavalry(red-cav);
		moved(red-art);
		castle(h2);
	};
}

instance fortifications-15-pilot {
	domain = fortifications-15;
	non-fluents = fortifications-15-nf;
	init-state {
		at(red-inf1, h1);
		at(red-inf2, h1);
		at(red-art, h2);
		at(red-cav, h2);
		phase-move = true;
		die-roll = @d1;
	};
	max-nondef-actions = 1;
	horizon = 5;
	discount = 1.0;
}
