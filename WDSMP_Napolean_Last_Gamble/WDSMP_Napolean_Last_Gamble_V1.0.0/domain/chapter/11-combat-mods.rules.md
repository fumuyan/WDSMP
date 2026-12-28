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
# 11-combat-mods 多方言规则源

;; 【规则】11-combat-mods 领域声明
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
    (cavalry ?u - unit)
    (combined-arms ?u - unit)
    (committed ?s - side)
    (guard ?u - unit)
    (guard-infantry ?u - unit)
    (formation-of ?u - unit ?f - formation)
    (guard-morale-exempt ?f - formation)
    (guard-morale-done ?f - formation)
    (guard-morale-pending ?f - formation)
    (infantry ?u - unit)
    (napoleon ?u - unit)
    (napoleon-shift ?u - unit)
    (phase-combat)
    (side-of ?u - unit ?s - side)
    (stacked-with ?u - unit ?v - unit)
  )

;; 【规则】11-combat-mods 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：数值声明：本章使用的数值函数。
(:functions
    (column-shift ?s - side)
    (strength ?u - unit)
    (morale ?f - formation)
  )

;; 【规则】11-combat-mods derived — 查表消费。11.3 的“近卫步兵进攻且结果 Ae/Ar/Ex -> 编制士气永久 -4” / 是 12 结果执行时的触发效果，写在接口注释里。
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：查表消费。11.3 的“近卫步兵进攻且结果 Ae/Ar/Ex -> 编制士气永久 -4”；是 12 结果执行时的触发效果，写在接口注释里。
(:derived (combined-arms ?u - unit)
    (and
      (exists (?i - unit) (and (stacked-with ?u ?i) (infantry ?i)))
      (exists (?g - unit) (and (stacked-with ?u ?g) (artillery ?g)))
      (exists (?c - unit) (and (stacked-with ?u ?c) (cavalry ?c)))))

;; 【规则】11-combat-mods derived — 11.4：拿破仑与参战部队堆叠
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：11.4：拿破仑与参战部队堆叠
(:derived (napoleon-shift ?u - unit)
    (exists (?n - unit) (and (napoleon ?n) (stacked-with ?u ?n))))

;; 【规则】11-combat-mods action — 11.3：押上近卫步兵进攻且结果 Ae/Ar/Ex -> 其编制士气永久 -4
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：11.3：押上近卫步兵进攻且结果 Ae/Ar/Ex -> 其编制士气永久 -4
(:action guard-morale-penalty
    :parameters (?f - formation)
    :precondition (and
      (phase-combat)
      (guard-morale-pending ?f)
      (not (guard-morale-done ?f))
      (not (guard-morale-exempt ?f))
    )
    :effect (and
      (decrease (morale ?f) 4)
      (not (guard-morale-pending ?f))
      (guard-morale-done ?f)
    )
  )

;; 【规则】11-combat-mods action — ---------- r11.3：押上近卫单位 ---------- / 规则 r11.3.1
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：r11.3：押上近卫单位
(:action commit-guard
    :parameters (?g - unit ?s - side)
    :precondition (and
      (phase-combat)
      (guard ?g)
      (side-of ?g ?s)
      (not (committed ?s))         ; 每局每方一次
    )
    :effect (and
      (committed ?s)
      (increase (column-shift ?s) 1)  ; 战斗结果表正向一列
    )
  )

;; 【规则】11-combat-mods 认知层 — 近卫押上/士气惩罚的感知与公告
;; 【方言】[认知] E-PDDL
;; 【代码】
;; 规则主干：近卫押上/士气惩罚的感知与公告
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
;   - committed / guard / guard-infantry / guard-morale-pending 等是状态事实；
;     本块用 sensing 观察己方近卫是否已押上/某单位是否近卫步兵，
;     用 announcement 公告待结算的编制士气惩罚。
;   - 11.1/11.2/11.4 的 +50%、减半、加倍、列修正需要取整与派生数值，
;     E-PDDL 不能精确表达（NOTICE §2.3 标记）。
; 悬置: 本章无新增自然语言歧义。
;; 【不可落域】11.1 :: 地形战斗力修正（+50%、减半、加倍）需要向下取整/浮点运算，E-PDDL 数值语言没有 floor/ceil/mod 与派生数值函数 :: NOTICE 2.3
;; 【不可落域】11.2 :: 兵种协同修正需要按比例缩放与取整，E-PDDL 没有 floor/ceil 与派生数值函数 :: NOTICE 2.3
;; 【不可落域】11.4 :: 拿破仑的列修正需要倍率与取整，E-PDDL 数值语言无法精确表达 :: NOTICE 2.3
(:action announce-guard-morale-pending
  :act_type announcement
  :parameters (?i - agent ?f - formation)
  :precondition (and
    (guard-morale-pending ?f)
    ([?i] (guard-morale-pending ?f)))
  :effect (guard-morale-pending ?f)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action sense-guard-commitment
  :act_type sensing
  :parameters (?i - agent ?s - side)
  :precondition (and
    (phase-combat)
    ([?i] (phase-combat)))
  :effect (committed ?s)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action sense-guard-infantry
  :act_type sensing
  :parameters (?i - agent ?u - unit ?s - side)
  :precondition (and
    (side-of ?u ?s)
    ([?i] (phase-combat)))
  :effect (guard-infantry ?u)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
; ============================================================

;; 【规则】r11.3.1 押上近卫单位与 11.3 近卫士气惩罚（红蓝双方 agent 版）
;; 【方言】[多智] MA-PDDL
;; 【代码】
;; 规则主干：r11.3.1 押上近卫单位与 11.3 近卫士气惩罚（红蓝双方 agent 版）
; MA-PDDL 确定性档（含 :numeric-fluents）。[数值] commit-guard / guard-morale-penalty 为
; agent-neutral 共享动作；下面给出红/蓝双方 agent 版。
(:agents red blue)

(:action commit-guard-red
  :agent red
  :parameters (?g - unit ?s - side)
  :precondition (and
    (phase-combat)
    (guard ?g)
    (side-of ?g ?s)
    (not (committed ?s))
  )
  :effect (and
    (committed ?s)
    (increase (column-shift ?s) 1)
  )
)

(:action commit-guard-blue
  :agent blue
  :parameters (?g - unit ?s - side)
  :precondition (and
    (phase-combat)
    (guard ?g)
    (side-of ?g ?s)
    (not (committed ?s))
  )
  :effect (and
    (committed ?s)
    (increase (column-shift ?s) 1)
  )
)

(:action guard-morale-penalty-red
  :agent red
  :parameters (?f - formation)
  :precondition (and
    (phase-combat)
    (guard-morale-pending ?f)
    (not (guard-morale-done ?f))
    (not (guard-morale-exempt ?f))
  )
  :effect (and
    (decrease (morale ?f) 4)
    (not (guard-morale-pending ?f))
    (guard-morale-done ?f)
  )
)

(:action guard-morale-penalty-blue
  :agent blue
  :parameters (?f - formation)
  :precondition (and
    (phase-combat)
    (guard-morale-pending ?f)
    (not (guard-morale-done ?f))
    (not (guard-morale-exempt ?f))
  )
  :effect (and
    (decrease (morale ?f) 4)
    (not (guard-morale-pending ?f))
    (guard-morale-done ?f)
  )
)

;; 【不可落域】11.1 :: 地形战斗力修正（+50%、减半、加倍）需要比例与取整/派生数值，MA-PDDL 数值语言无 floor/ceil/派生数值函数（用 strength 问题数据近似） :: NOTICE 2.3
;; 【不可落域】11.2 :: 兵种协同修正依赖数值取整与表数据 :: NOTICE 2.3
;; 【不可落域】11.4 :: 拿破仑的列修正依赖派生数值列位移，精确取整口径不在方言内定义 :: NOTICE 2.3

;; 【规则】11.3 近卫士气的待结算与已结算互斥，且待结算最终必须被罚分动作消费（每编制一次由数值动作的 done 标记保证）。
;; 【方言】[约束] PDDL3
;; 【代码】
;; 规则主干：11.3 近卫士气的待结算与已结算互斥，且待结算最终必须被罚分动作消费（每编制一次由数值动作的 done 标记保证）。
(:constraints
  (and
    (always (forall (?f - formation)
      (imply (guard-morale-done ?f) (not (guard-morale-pending ?f)))))
    (always (forall (?f - formation ?g - unit)
      (imply (and (guard-infantry ?g) (formation-of ?g ?f)
                  (guard-morale-done ?f))
             (not (guard-morale-pending ?f)))))
    (forall (?f - formation)
      (sometime-after (guard-morale-pending ?f) (guard-morale-done ?f)))))

;; 【规则】11.3/11.4：押上近卫后的战斗结果由 12 的战斗表用 D6 查得（Ae/Ar/Ex 触发士气 -4）；本动作枚举该 D6 骰面，控制层/12 章按结果置 guard-morale-pending。
;; 【方言】[随机] PPDDL
;; 【代码】
;; 规则主干：11.3/11.4：押上近卫后的战斗结果由 12 的战斗表用 D6 查得（Ae/Ar/Ex 触发士气 -4）；本动作枚举该 D6 骰面，控制层/12 章按结果置 guard-morale-pending。
(:action roll-combat-mod-die
    :parameters (?g - unit ?s - side)
    :precondition (and (phase-combat) (guard ?g) (side-of ?g ?s) (committed ?s))
    :effect (probabilistic
      (/ 1 6) (roll-face r1 d1)
      (/ 1 6) (roll-face r2 d2)
      (/ 1 6) (roll-face r3 d3)
      (/ 1 6) (roll-face r4 d4)
      (/ 1 6) (roll-face r5 d5)
      (/ 1 6) (roll-face r6 d6)
    )
  )

;; 【规则】11.3 近卫士气罚分自动结算：PDDL+ 事件在 guard-morale-pending 成立且未豁免/未结算时立即扣 4 点士气并标记 done。
;; 【方言】[连续] PDDL+
;; 【代码】
;; 规则主干：11.3 近卫士气罚分自动结算：PDDL+ 事件在 guard-morale-pending 成立且未豁免/未结算时立即扣 4 点士气并标记 done。
(:event apply-guard-morale-penalty
    :parameters (?f - formation)
    :precondition (and
      (guard-morale-pending ?f)
      (not (guard-morale-done ?f))
      (not (guard-morale-exempt ?f)))
    :effect (and
      (decrease (morale ?f) 4)
      (not (guard-morale-pending ?f))
      (guard-morale-done ?f))
  )

;; 【规则】11-combat-mods 行动层 HTN（HDDL 1.0）：近卫投入、近卫士气惩罚、兵种协同、拿破仑列修正
;; 【方言】[HDDL] 层次任务
;; 【代码】
;; 规则主干：11-combat-mods 行动层 HTN（HDDL 1.0）：近卫投入、近卫士气惩罚、兵种协同、拿破仑列修正
; ------------------------------------------------------------
; 11-combat-mods — HDDL 1.0（:typing :hierarchy :negative-preconditions）
; 输入谓词（问题数据/控制层预计算）：combined-arms、napoleon-shift、guard-morale-trigger。
; 11.1/11.2/11.4 的地形/协同/列修正数值由控制层按 strength/column-shift 等数据消费，
; HDDL 只记录“修正已应用”的状态谓词。
; ------------------------------------------------------------
(define (domain napoleon-combat-mods-hddl)
  (:requirements :typing :hierarchy :negative-preconditions)
  (:types
    formation - object
    side - object
    unit - object
  )
  (:predicates
    (phase-combat)
    (guard ?u - unit)
    (side-of ?u - unit ?s - side)
    (committed ?s - side)
    (column-shift-plus ?s - side)
    (guard-committed ?g - unit)
    (guard-morale-pending ?f - formation)
    (guard-morale-done ?f - formation)
    (guard-morale-exempt ?f - formation)
    (guard-morale-trigger ?f - formation)
    (morale-reduced ?f - formation)
    (combined-arms ?u - unit)
    (napoleon-shift ?u - unit)
    (combined-arms-applied ?u - unit)
    (napoleon-shift-applied ?u - unit)
  )
  (:tasks
    (guard-commit ?g - unit ?s - side)
    (guard-morale-penalty-task ?f - formation)
    (guard-morale-trigger-task ?f - formation)
    (combined-arms-task ?u - unit)
    (napoleon-shift-task ?u - unit)
    (combat-mods-phase ?u - unit ?f - formation)
  )
  (:action commit-guard
    :parameters (?g - unit ?s - side)
    :precondition (and
      (phase-combat)
      (guard ?g)
      (side-of ?g ?s)
      (not (committed ?s))
    )
    :effect (and (committed ?s) (column-shift-plus ?s) (guard-committed ?g))
  )
  (:action apply-guard-morale-penalty
    :parameters (?f - formation)
    :precondition (and
      (phase-combat)
      (guard-morale-pending ?f)
      (not (guard-morale-done ?f))
      (not (guard-morale-exempt ?f))
    )
    :effect (and
      (not (guard-morale-pending ?f))
      (guard-morale-done ?f)
      (morale-reduced ?f)
    )
  )
  (:action mark-guard-morale-pending
    :parameters (?f - formation)
    :precondition (and (guard-morale-trigger ?f))
    :effect (guard-morale-pending ?f)
  )
  (:action apply-combined-arms
    :parameters (?u - unit)
    :precondition (and (phase-combat) (combined-arms ?u))
    :effect (combined-arms-applied ?u)
  )
  (:action apply-napoleon-shift
    :parameters (?u - unit)
    :precondition (and (phase-combat) (napoleon-shift ?u))
    :effect (napoleon-shift-applied ?u)
  )
  (:method m-guard-commit
    :parameters (?g - unit ?s - side)
    :task (guard-commit ?g ?s)
    :precondition (and (phase-combat) (guard ?g) (side-of ?g ?s) (not (committed ?s)))
    :ordered-subtasks (and (t1 (commit-guard ?g ?s)))
  )
  (:method m-guard-morale-penalty
    :parameters (?f - formation)
    :task (guard-morale-penalty-task ?f)
    :precondition (and (phase-combat) (guard-morale-pending ?f) (not (guard-morale-exempt ?f)))
    :ordered-subtasks (and (t1 (apply-guard-morale-penalty ?f)))
  )
  (:method m-guard-morale-trigger
    :parameters (?f - formation)
    :task (guard-morale-trigger-task ?f)
    :precondition (and (guard-morale-trigger ?f))
    :ordered-subtasks (and (t1 (mark-guard-morale-pending ?f)))
  )
  (:method m-combined-arms
    :parameters (?u - unit)
    :task (combined-arms-task ?u)
    :precondition (and (phase-combat) (combined-arms ?u))
    :ordered-subtasks (and (t1 (apply-combined-arms ?u)))
  )
  (:method m-napoleon-shift
    :parameters (?u - unit)
    :task (napoleon-shift-task ?u)
    :precondition (and (phase-combat) (napoleon-shift ?u))
    :ordered-subtasks (and (t1 (apply-napoleon-shift ?u)))
  )
  (:method m-combat-mods-phase
    :parameters (?u - unit ?f - formation)
    :task (combat-mods-phase ?u ?f)
    :precondition (and
      (phase-combat)
      (combined-arms ?u)
      (napoleon-shift ?u)
      (guard-morale-trigger ?f)
    )
    :subtasks (and
      (t1 (combined-arms-task ?u))
      (t2 (napoleon-shift-task ?u))
      (t3 (guard-morale-trigger-task ?f))
      (t4 (guard-morale-penalty-task ?f))
    )
    :ordering (and (< t1 t2) (< t2 t3) (< t3 t4))
  )
)

;; 【规则】11-combat-mods — RDDL 2.0（IPPC 2011）自包含模型：押上近卫/近卫士气惩罚/协同与拿破仑列修正（11.1-11.4）
;; 【方言】[随机] RDDL
;; 【代码】
// 规则主干：RDDL 2.0（IPPC 2011）自包含模型：押上近卫/近卫士气惩罚/协同与拿破仑列修正（11.1-11.4）
// 11-combat-mods — RDDL 2.0 (IPPC 2011) self-contained model
// source: domain/chapter/11-combat-mods.rules.md
// r11.3.1 commit-guard: once per side per game, a guard unit is committed and
// column-shift(side) increases by 1 (a positive CRT column shift).
// 11.3 guard-morale-penalty: when the guard infantry was committed and the
// result is Ae/Ar/Ex, the formation's morale drops permanently by 4 (once):
// guard-morale-pending(?f) is set by the result consumer (trigger action here)
// and consumed by guard-morale-penalty, which sets done and cannot repeat.
// The 11.3 penalty's condition on the CRT result belongs to chapter 12; the
// RDDL 12 block's apply-result CPF sets guard-morale-pending when applicable.
// Combined-arms / Napoleon shift (11.2/11.4) and terrain modifiers (11.1) are
// numeric sums documented in the chapter and folded into the strength data.
// NOTICE §5.2: phase-combat and the result trigger are control-layer inputs;
// NOTICE §1.x: no natural-language issue is decided by this block.
domain combat-mods-11 {
	requirements = { reward-deterministic };

	types {
		unit : object;
		side : object;
		formation : object;
		die-face : { @d1, @d2, @d3, @d4, @d5, @d6 };
	};

	pvariables {
		guard(unit) : { non-fluent, bool, default = false };
		side-of(unit, side) : { non-fluent, bool, default = false };
		infantry(unit) : { non-fluent, bool, default = false };
		artillery(unit) : { non-fluent, bool, default = false };
		cavalry(unit) : { non-fluent, bool, default = false };
		napoleon(unit) : { non-fluent, bool, default = false };
		stacked-with(unit, unit) : { non-fluent, bool, default = false };
		guard-morale-exempt(formation) : { non-fluent, bool, default = false };

		committed(side) : { state-fluent, bool, default = false };
		column-shift(side) : { state-fluent, int, default = 0 };
		guard-morale-pending(formation) : { state-fluent, bool, default = false };
		guard-morale-done(formation) : { state-fluent, bool, default = false };
		morale(formation) : { state-fluent, int, default = 0 };
		phase-combat : { state-fluent, bool, default = false };
		die-roll : { state-fluent, die-face, default = @d1 };

		commit-guard(unit, side) : { action-fluent, bool, default = false };
		guard-morale-penalty(formation) : { action-fluent, bool, default = false };
		trigger-guard-morale(formation) : { action-fluent, bool, default = false };
		control-begin-combat : { action-fluent, bool, default = false };
		control-end-combat : { action-fluent, bool, default = false };
		roll-d6 : { action-fluent, bool, default = false };
	};

	cpfs {
		committed'(?s) =
			if ( ( exists_{?u : unit} [ commit-guard(?u, ?s) ] ) ) then KronDelta(true)
			else KronDelta(committed(?s));

		column-shift'(?s) =
			if ( ( exists_{?u : unit} [ commit-guard(?u, ?s) ] ) )
			then KronDelta(column-shift(?s) + 1)
			else KronDelta(column-shift(?s));

		guard-morale-pending'(?f) =
			if ( trigger-guard-morale(?f) )
			then KronDelta(true)
			else if ( guard-morale-penalty(?f) )
			then KronDelta(false)
			else KronDelta(guard-morale-pending(?f));

		guard-morale-done'(?f) =
			if ( guard-morale-penalty(?f) )
			then KronDelta(true)
			else KronDelta(guard-morale-done(?f));

		morale'(?f) =
			if ( guard-morale-penalty(?f) )
			then KronDelta(morale(?f) - 4)
			else KronDelta(morale(?f));

		phase-combat' =
			if ( control-begin-combat ) then KronDelta(true)
			else if ( control-end-combat ) then KronDelta(false)
			else KronDelta(phase-combat);

		die-roll' =
			if ( roll-d6 )
			then Discrete(die-face, @d1 : 1/6, @d2 : 1/6, @d3 : 1/6,
			                        @d4 : 1/6, @d5 : 1/6, @d6 : 1/6)
			else KronDelta(die-roll);
	};

	state-action-constraints {
		forall_{?g : unit, ?s : side} [
			commit-guard(?g, ?s) =>
				phase-combat ^ guard(?g) ^ side-of(?g, ?s) ^ ~committed(?s)
		];

		forall_{?f : formation} [
			guard-morale-penalty(?f) =>
				phase-combat ^ guard-morale-pending(?f) ^
				~guard-morale-done(?f) ^ ~guard-morale-exempt(?f)
		];

		forall_{?f : formation} [
			trigger-guard-morale(?f) => phase-combat ^ ~guard-morale-done(?f)
		];

		control-begin-combat => ~phase-combat;
		control-end-combat => phase-combat;

		// invariants: pending vs done are exclusive; a committed side cannot commit again
		forall_{?f : formation} [ ~( guard-morale-pending(?f) ^ guard-morale-done(?f) ) ];
		forall_{?f : formation} [ guard-morale-done(?f) => ~guard-morale-pending(?f) ];
	};

	reward =
		  ( if ( ( exists_{?g : unit, ?s : side} [ commit-guard(?g, ?s) ] ) ) then 1 else 0 )
		+ ( if ( ( exists_{?f : formation} [ guard-morale-penalty(?f) ] ) ) then 1 else 0 );
}

non-fluents combat-mods-11-nf {
	domain = combat-mods-11;
	objects {
		unit : { red-guard, red-inf, red-art, red-cav, napoleon-1, blue-guard };
		side : { red, blue };
		formation : { fr1, fr2 };
	};
	non-fluents {
		guard(red-guard);
		guard(blue-guard);
		side-of(red-guard, red);
		side-of(red-inf, red);
		side-of(red-art, red);
		side-of(red-cav, red);
		side-of(napoleon-1, red);
		side-of(blue-guard, blue);
		infantry(red-inf);
		artillery(red-art);
		cavalry(red-cav);
		napoleon(napoleon-1);
		stacked-with(red-guard, red-inf);
		stacked-with(red-guard, red-art);
		stacked-with(red-guard, red-cav);
		stacked-with(red-inf, napoleon-1);
	};
}

instance combat-mods-11-pilot {
	domain = combat-mods-11;
	non-fluents = combat-mods-11-nf;
	init-state {
		phase-combat = false;
		morale(fr1) = 8;
		morale(fr2) = 8;
		guard-morale-pending(fr2) = true;
		committed(red) = false;
		committed(blue) = false;
		die-roll = @d1;
	};
	max-nondef-actions = 1;
	horizon = 4;
	discount = 1.0;
}
