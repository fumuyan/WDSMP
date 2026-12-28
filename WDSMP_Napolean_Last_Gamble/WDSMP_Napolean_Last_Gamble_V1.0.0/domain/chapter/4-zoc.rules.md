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
# 4-zoc 多方言规则源

;; 【规则】4-zoc 领域声明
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
    (leader-blocked ?u - unit ?h - hex)
    (must-stop ?u - unit)
    (vehicle-blocked ?u - unit ?h - hex)
    (active ?s - side)
    (adjacent ?h1 ?h2 - hex)
    (at ?u - unit ?h - hex)
    (attacked ?u - combat-unit)
    (castle ?h - hex)
    (combat-done)
    (enemy ?s1 ?s2 - side)
    (ezoc ?s - side ?h - hex)
    (fortified ?h - hex)
    (fortification ?h - hex)
    (frozen-edge ?h1 ?h2 - hex)
    (river-edge ?h1 ?h2 - hex)
    (side-of ?u - unit ?s - side)
    (zoc ?s - side ?h - hex)
  )

;; 【规则】4-zoc 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：数值声明：本章无独立数值函数。
(:functions
  )

;; 【规则】4-zoc derived — 4.5：夜晚脱离接触（2.2A1）、将领（5.3）、撤退（12.31）、侦骑（16.25）、 / 补给线（无影响，17.44）、全体撤退（20.51）。
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：4.5：夜晚脱离接触（2.2A1）、将领（5.3）、撤退（12.31）、侦骑（16.25）、；补给线（无影响，17.44）、全体撤退（20.51）。
(:derived (zoc ?s - side ?h - hex)
    (exists (?u - zoc-unit ?h1 - hex)
      (and
        (at ?u ?h1)
        (side-of ?u ?s)
        (adjacent ?h1 ?h)
        ; 不能跨过未冻结的河流格边（桥梁、浅滩也不行）
        (not (and (river-edge ?h1 ?h) (not (frozen-edge ?h1 ?h))))
        ; 不能进入工事化阵地与城堡
        (not (fortified ?h))
        (not (fortification ?h))
        (not (castle ?h)))))

;; 【规则】4-zoc derived — 敌方控制区
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：敌方控制区
(:derived (ezoc ?s - side ?h - hex)
    (exists (?s2 - side)
      (and (enemy ?s ?s2) (zoc ?s2 ?h))))

;; 【规则】4-zoc derived — 4.31：进入敌方控制区后必须停止（仅战斗单位/侦骑）
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：4.31：进入敌方控制区后必须停止（仅战斗单位/侦骑）
(:derived (must-stop ?u - unit)
    (exists (?s - side ?h - hex)
      (and (at ?u ?h) (side-of ?u ?s) (ezoc ?s ?h)
           (or (exists (?c - combat-unit) (= ?c ?u))
               (exists (?v - vedette) (= ?v ?u))))))

;; 【规则】4-zoc derived — 4.32：车辆不能进入敌方控制区
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：4.32：车辆不能进入敌方控制区
(:derived (vehicle-blocked ?u - unit ?h - hex)
    (and (exists (?v - vehicle) (= ?v ?u))
         (exists (?s - side) (and (side-of ?u ?s) (ezoc ?s ?h)))))

;; 【规则】4-zoc derived — 4.32：将领不能进入敌方控制区，除非该格有己方战斗单位
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：4.32：将领不能进入敌方控制区，除非该格有己方战斗单位
(:derived (leader-blocked ?u - unit ?h - hex)
    (and (exists (?l - leader) (= ?l ?u))
         (exists (?s - side)
           (and (side-of ?u ?s) (ezoc ?s ?h)
                (not (exists (?c - combat-unit)
                       (and (at ?c ?h) (side-of ?c ?s))))))))

;; 【规则】4-zoc constraints — 4.4：战斗阶段末，处于敌方控制区的当前玩家战斗单位必须已进攻； / 位于己方控制区中的敌方战斗单位必须已被进攻（例外 10.31 / 10.2）
;; 【方言】[约束] PDDL3
;; 【代码】
;; 规则主干：4.4：战斗阶段末，处于敌方控制区的当前玩家战斗单位必须已进攻；位于己方控制区中的敌方战斗单位必须已被进攻（例外 10.31；10.2）
(:constraints
    (and
      (always
        (imply (combat-done)
          (forall (?u - combat-unit ?s - side ?h - hex)
            (imply
              (and (at ?u ?h) (side-of ?u ?s) (active ?s) (ezoc ?s ?h)
                   (not (fortification ?h)))
              (attacked ?u)))))
      (always
        (imply (combat-done)
          (forall (?v - combat-unit ?s - side ?h - hex ?s2 - side)
            (imply
              (and (at ?v ?h) (side-of ?v ?s) (active ?s2)
                   (enemy ?s2 ?s) (zoc ?s2 ?h))
              (attacked ?v)))))))

;; 【规则】4-zoc 认知层 — 控制区由公开位置派生；单位位置可感知、可公告
;; 【方言】[认知] E-PDDL
;; 【代码】
;; 规则主干：控制区由公开位置派生；单位位置可感知、可公告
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
;   - zoc / ezoc / must-stop / vehicle-blocked / leader-blocked 是 [派生] 公共规则，
;     由公开的 (at ...) / (side-of ...) 与问题数据派生（4.31/4.32 的进入限制随之为公共知识）。
;   - 本块让单个 agent 私有观察单位位置，并公开宣告位置。
;   - 4.4 阶段末“处于敌方控制区的战斗单位必须已进攻”是规范性检查，
;     由控制层/规范条件检查（NOTICE §5.2，不是不可落域）。
; 悬置: 本章无新增自然语言歧义。
(:action announce-unit-position
  :act_type announcement
  :parameters (?i - agent ?u - unit ?h - hex)
  :precondition (and
    (at ?u ?h)
    ([?i] (at ?u ?h)))
  :effect (at ?u ?h)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action sense-unit-position
  :act_type sensing
  :parameters (?i - agent ?u - unit ?s - side ?h - hex)
  :precondition (and
    (at ?u ?h)
    (side-of ?u ?s)
    ([?i] (active ?s)))
  :effect (at ?u ?h)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
; ============================================================

;; 【规则】4.4 战斗阶段末强制进攻义务（红蓝双方 agent 版阶段收束）
;; 【方言】[多智] MA-PDDL
;; 【代码】
;; 规则主干：4.4 战斗阶段末强制进攻义务（红蓝双方 agent 版阶段收束）
; zoc/ezoc/must-stop/vehicle-blocked/leader-blocked 由 [派生] 给出（agent-neutral 共享）。
; MA-PDDL 不支持 PDDL3 约束，4.4 的规范性义务写成双方 agent 可执行的阶段收束动作：
; 只有当前战斗阶段末的义务全部满足时才允许消费 combat-done。
(:agents red blue)

(:action close-combat-phase-red
  :agent red
  :parameters ()
  :precondition (and
    (combat-done)
    (forall (?u - combat-unit ?s - side ?h - hex)
      (imply
        (and (at ?u ?h) (side-of ?u ?s) (active ?s) (ezoc ?s ?h)
             (not (fortification ?h)))
        (attacked ?u)))
    (forall (?v - combat-unit ?s - side ?h - hex ?s2 - side)
      (imply
        (and (at ?v ?h) (side-of ?v ?s) (active ?s2)
             (enemy ?s2 ?s) (zoc ?s2 ?h))
        (attacked ?v))))
  :effect (not (combat-done))
)

(:action close-combat-phase-blue
  :agent blue
  :parameters ()
  :precondition (and
    (combat-done)
    (forall (?u - combat-unit ?s - side ?h - hex)
      (imply
        (and (at ?u ?h) (side-of ?u ?s) (active ?s) (ezoc ?s ?h)
             (not (fortification ?h)))
        (attacked ?u)))
    (forall (?v - combat-unit ?s - side ?h - hex ?s2 - side)
      (imply
        (and (at ?v ?h) (side-of ?v ?s) (active ?s2)
             (enemy ?s2 ?s) (zoc ?s2 ?h))
        (attacked ?v))))
  :effect (not (combat-done))
)

;; 【规则】4-zoc：本章没有固有随机分支；PPDDL 档的随机源由控制层骰子提供（NOTICE §5.3），本动作只在当前方 active 时登记一枚 D6 骰面，不改变控制区的确定性派生。
;; 【方言】[随机] PPDDL
;; 【代码】
;; 规则主干：4-zoc：本章没有固有随机分支；PPDDL 档的随机源由控制层骰子提供（NOTICE §5.3），本动作只在当前方 active 时登记一枚 D6 骰面，不改变控制区的确定性派生。
(:action roll-zoc-die
    :parameters (?s - side)
    :precondition (active ?s)
    :effect (probabilistic
      (/ 1 6) (roll-face r1 d1)
      (/ 1 6) (roll-face r2 d2)
      (/ 1 6) (roll-face r3 d3)
      (/ 1 6) (roll-face r4 d4)
      (/ 1 6) (roll-face r5 d5)
      (/ 1 6) (roll-face r6 d6)
    )
  )

;; 【规则】4.4 战斗阶段末的强制进攻检查：PDDL+ 事件在 combat-done 信号上校验强制进攻义务已履行，通过后消费该信号。
;; 【方言】[连续] PDDL+
;; 【代码】
;; 规则主干：4.4 战斗阶段末的强制进攻检查：PDDL+ 事件在 combat-done 信号上校验强制进攻义务已履行，通过后消费该信号。
(:event close-combat-window
    :parameters ()
    :precondition (and (combat-done)
      (forall (?u - combat-unit ?s - side ?h - hex)
        (imply
          (and (at ?u ?h) (side-of ?u ?s) (active ?s) (ezoc ?s ?h)
               (not (fortification ?h)))
          (attacked ?u)))
      (forall (?v - combat-unit ?s - side ?h - hex ?s2 - side)
        (imply
          (and (at ?v ?h) (side-of ?v ?s) (active ?s2)
               (enemy ?s2 ?s) (zoc ?s2 ?h))
          (attacked ?v))))
    :effect (not (combat-done))
  )


;; 【规则】4-zoc 行动层 HTN（HDDL 1.0）：控制区进入、停止、进攻义务
;; 【方言】[HDDL] 层次任务
;; 【代码】
;; 规则主干：4-zoc 行动层 HTN（HDDL 1.0）：控制区进入、停止、进攻义务
; ------------------------------------------------------------
; 4-zoc — HDDL 1.0（:typing :hierarchy :negative-preconditions）
; 输入谓词（问题数据/控制层预计算）：ezoc、must-stop、must-attack、can-enter、attacked。
; 派生 ZOC/EZOC 由控制层按 4.5 预计算后置为输入谓词；HDDL 不含派生谓词。
; ------------------------------------------------------------
(define (domain napoleon-zoc-hddl)
  (:requirements :typing :hierarchy :negative-preconditions)
  (:types
    hex side - object
    unit - object
    combat-unit - unit
    vedette - unit
  )
  (:predicates
    (at ?u - unit ?h - hex)
    (adjacent ?h1 ?h2 - hex)
    (side-of ?u - unit ?s - side)
    (active ?s - side)
    (ezoc ?s - side ?h - hex)
    (must-stop ?u - unit)
    (must-attack ?u - unit)
    (can-enter ?u - unit ?h - hex)
    (attacked ?u - unit)
    (phase-move)
    (combat-done)
    (stopped ?u - unit)
    (obligation-satisfied ?u - combat-unit)
    (obligation-violated ?u - combat-unit)
  )
  (:tasks
    (zoc-enter-task ?u - unit ?from ?to - hex)
    (zoc-stop-task ?u - unit ?h - hex)
    (zoc-attack-task ?u - unit ?h - hex)
    (zoc-obligation-task ?u - combat-unit)
    (zoc-phase ?u - combat-unit ?h - hex)
  )
  (:action enter-zoc-hex
    :parameters (?u - unit ?from ?to - hex)
    :precondition (and
      (phase-move)
      (at ?u ?from)
      (adjacent ?from ?to)
      (can-enter ?u ?to)
    )
    :effect (and (not (at ?u ?from)) (at ?u ?to))
  )
  (:action stop-in-ezoc
    :parameters (?u - unit ?h - hex)
    :precondition (and (must-stop ?u) (at ?u ?h))
    :effect (stopped ?u)
  )
  (:action record-attack
    :parameters (?u - unit ?h - hex ?s - side)
    :precondition (and
      (must-attack ?u)
      (at ?u ?h)
      (side-of ?u ?s)
      (active ?s)
    )
    :effect (attacked ?u)
  )
  (:action satisfy-obligation
    :parameters (?u - combat-unit)
    :precondition (and (combat-done) (must-attack ?u) (attacked ?u))
    :effect (obligation-satisfied ?u)
  )
  (:action violate-obligation
    :parameters (?u - combat-unit)
    :precondition (and (combat-done) (must-attack ?u) (not (attacked ?u)))
    :effect (obligation-violated ?u)
  )
  (:method m-zoc-enter
    :parameters (?u - unit ?from ?to - hex)
    :task (zoc-enter-task ?u ?from ?to)
    :precondition (and (phase-move) (at ?u ?from) (adjacent ?from ?to) (can-enter ?u ?to))
    :ordered-subtasks (and (t1 (enter-zoc-hex ?u ?from ?to)))
  )
  (:method m-zoc-stop
    :parameters (?u - unit ?h - hex)
    :task (zoc-stop-task ?u ?h)
    :precondition (and (must-stop ?u) (at ?u ?h))
    :ordered-subtasks (and (t1 (stop-in-ezoc ?u ?h)))
  )
  (:method m-zoc-attack-record
    :parameters (?u - unit ?h - hex ?s - side)
    :task (zoc-attack-task ?u ?h)
    :precondition (and (must-attack ?u) (at ?u ?h) (side-of ?u ?s) (active ?s))
    :ordered-subtasks (and (t1 (record-attack ?u ?h ?s)))
  )
  (:method m-zoc-obligation-ok
    :parameters (?u - combat-unit)
    :task (zoc-obligation-task ?u)
    :precondition (and (combat-done) (must-attack ?u) (attacked ?u))
    :ordered-subtasks (and (t1 (satisfy-obligation ?u)))
  )
  (:method m-zoc-obligation-bad
    :parameters (?u - combat-unit)
    :task (zoc-obligation-task ?u)
    :precondition (and (combat-done) (must-attack ?u) (not (attacked ?u)))
    :ordered-subtasks (and (t1 (violate-obligation ?u)))
  )
  (:method m-zoc-phase
    :parameters (?u - combat-unit ?h - hex ?s - side)
    :task (zoc-phase ?u ?h)
    :precondition (and (phase-move) (at ?u ?h) (side-of ?u ?s) (active ?s))
    :subtasks (and
      (t1 (zoc-stop-task ?u ?h))
      (t2 (zoc-attack-task ?u ?h))
      (t3 (zoc-obligation-task ?u))
    )
    :ordering (and (< t1 t2) (< t2 t3))
  )
)

;; 【规则】4-zoc — RDDL 2.0（IPPC 2011）自包含模型：控制区派生/进入即停/车辆与将领限制/强制进攻义务（4.1-4.4）
;; 【方言】[随机] RDDL
;; 【代码】
// 规则主干：RDDL 2.0（IPPC 2011）自包含模型：控制区派生/进入即停/车辆与将领限制/强制进攻义务（4.1-4.4）
// 4-zoc — RDDL 2.0 (IPPC 2011) self-contained model
// source: domain/chapter/4-zoc.rules.md
// 4.1/4.31/4.32: ZOC is derived from positions; the PDDL derived predicates are
// inlined at every use site (RDDL 2.0 has no derived-fluent readable by
// state-action-constraints):
//   * a hex is in the ZOC of a side when an enemy zoc-unit stands adjacent to
//     it, the edge is not an unfrozen river, and the hex is not fortified /
//     fortification / castle (4.1);
//   * a combat unit or vedette already in an enemy ZOC must stop (4.31);
//   * a vehicle may not enter an enemy ZOC (4.32 vehicle-blocked);
//   * a leader may not enter an enemy ZOC unless a friendly combat unit is in
//     that hex (4.32 leader-blocked).
// 4.4: at combat-done every combat unit standing in an enemy ZOC (including an
// enemy combat unit in our ZOC) must have been attacked (mark-attacked).
// move-unit / mark-attacked are the public movement/attack vocabulary of this
// self-contained chapter. NOTICE §5.2: phase signals and attack markers are
// control-layer inputs; no natural-language issue is decided by this block.
domain zoc-4 {
	requirements = { reward-deterministic };

	types {
		unit : object;
		hex : object;
		die-face : { @d1, @d2, @d3, @d4, @d5, @d6 };
	};

	pvariables {
		same-side(unit, unit) : { non-fluent, bool, default = false };
		zoc-unit(unit) : { non-fluent, bool, default = false };
		combat-unit(unit) : { non-fluent, bool, default = false };
		vehicle(unit) : { non-fluent, bool, default = false };
		leader(unit) : { non-fluent, bool, default = false };
		active-unit(unit) : { non-fluent, bool, default = false };
		adjacent(hex, hex) : { non-fluent, bool, default = false };
		river-edge(hex, hex) : { non-fluent, bool, default = false };
		frozen-edge(hex, hex) : { non-fluent, bool, default = false };
		fortified(hex) : { non-fluent, bool, default = false };
		fortification(hex) : { non-fluent, bool, default = false };
		castle(hex) : { non-fluent, bool, default = false };

		at(unit, hex) : { state-fluent, bool, default = false };
		attacked(unit) : { state-fluent, bool, default = false };
		combat-done : { state-fluent, bool, default = false };
		die-roll : { state-fluent, die-face, default = @d1 };

		move-unit(unit, hex) : { action-fluent, bool, default = false };
		mark-attacked(unit) : { action-fluent, bool, default = false };
		control-combat-done : { action-fluent, bool, default = false };
		roll-d6 : { action-fluent, bool, default = false };
	};

	cpfs {
		at'(?u, ?h) =
			if ( move-unit(?u, ?h) )
			then KronDelta(true)
			else if ( at(?u, ?h) ^ ( exists_{?to : hex} [ move-unit(?u, ?to) ] ) )
			then KronDelta(false)
			else KronDelta(at(?u, ?h));

		attacked'(?u) = if ( mark-attacked(?u) ) then KronDelta(true) else KronDelta(attacked(?u));
		combat-done' = if ( control-combat-done ) then KronDelta(true) else KronDelta(combat-done);

		die-roll' =
			if ( roll-d6 )
			then Discrete(die-face, @d1 : 1/6, @d2 : 1/6, @d3 : 1/6,
			                        @d4 : 1/6, @d5 : 1/6, @d6 : 1/6)
			else KronDelta(die-roll);
	};

	state-action-constraints {
		forall_{?u : unit, ?h : hex} [
			move-unit(?u, ?h) =>
				// 4.31 must-stop: a combat unit / vedette already in an EZOC may not move
				~( ( combat-unit(?u) | zoc-unit(?u) ) ^
				   ( exists_{?h0 : hex} [ at(?u, ?h0) ^ (
				exists_{?v : unit, ?h1 : hex} [
					zoc-unit(?v) ^ ~same-side(?u, ?v) ^ at(?v, ?h1) ^ adjacent(?h1, ?h0) ^
					~( river-edge(?h1, ?h0) ^ ~frozen-edge(?h1, ?h0) ) ^
					~fortified(?h0) ^ ~fortification(?h0) ^ ~castle(?h0)
				]
			) ] ) ) ^
				// destination not occupied by an enemy; move is adjacent
				~( exists_{?v : unit} [ at(?v, ?h) ^ ~same-side(?u, ?v) ] ) ^
				( exists_{?h0 : hex} [ at(?u, ?h0) ^ adjacent(?h0, ?h) ] ) ^
				// 4.32 vehicle-blocked
				~( vehicle(?u) ^ (
				exists_{?v : unit, ?h1 : hex} [
					zoc-unit(?v) ^ ~same-side(?u, ?v) ^ at(?v, ?h1) ^ adjacent(?h1, ?h) ^
					~( river-edge(?h1, ?h) ^ ~frozen-edge(?h1, ?h) ) ^
					~fortified(?h) ^ ~fortification(?h) ^ ~castle(?h)
				]
			) ) ^
				// 4.32 leader-blocked (unless a friendly combat unit is at the destination)
				~( leader(?u) ^ (
				exists_{?v : unit, ?h1 : hex} [
					zoc-unit(?v) ^ ~same-side(?u, ?v) ^ at(?v, ?h1) ^ adjacent(?h1, ?h) ^
					~( river-edge(?h1, ?h) ^ ~frozen-edge(?h1, ?h) ) ^
					~fortified(?h) ^ ~fortification(?h) ^ ~castle(?h)
				]
			) ^
				   ~( exists_{?c : unit} [ combat-unit(?c) ^ same-side(?c, ?u) ^ at(?c, ?h) ] ) ) ^
				~combat-done
		];

		// 4.4: attack audit (guard of control-combat-done + always invariant)
		forall_{?u : unit} [
			control-combat-done =>
				( ( combat-unit(?u) ^ ( exists_{?h : hex} [ at(?u, ?h) ^ (
				exists_{?v : unit, ?h1 : hex} [
					zoc-unit(?v) ^ ~same-side(?u, ?v) ^ at(?v, ?h1) ^ adjacent(?h1, ?h) ^
					~( river-edge(?h1, ?h) ^ ~frozen-edge(?h1, ?h) ) ^
					~fortified(?h) ^ ~fortification(?h) ^ ~castle(?h)
				]
			) ] ) )
				  => attacked(?u) )
		];
		combat-done =>
			( forall_{?u : unit} [
				( combat-unit(?u) ^ ( exists_{?h : hex} [ at(?u, ?h) ^ (
				exists_{?v : unit, ?h1 : hex} [
					zoc-unit(?v) ^ ~same-side(?u, ?v) ^ at(?v, ?h1) ^ adjacent(?h1, ?h) ^
					~( river-edge(?h1, ?h) ^ ~frozen-edge(?h1, ?h) ) ^
					~fortified(?h) ^ ~fortification(?h) ^ ~castle(?h)
				]
			) ] ) )
				=> attacked(?u)
			] );

		control-combat-done => ~combat-done;
		forall_{?u : unit} [ mark-attacked(?u) => ~combat-done ];
	};

	reward = ( if ( control-combat-done ) then 1 else 0 ) + ( if ( exists_{?u : unit} [ mark-attacked(?u) ] ) then 1 else 0 );
}

non-fluents zoc-4-nf {
	domain = zoc-4;
	objects {
		unit : { red-inf, red-ved, red-veh, red-lead, blue-inf, blue-ved };
		hex : { h1, h2, h3, h4 };
	};
	non-fluents {
		zoc-unit(red-inf);
		zoc-unit(red-ved);
		zoc-unit(blue-inf);
		zoc-unit(blue-ved);
		combat-unit(red-inf);
		combat-unit(blue-inf);
		vehicle(red-veh);
		leader(red-lead);
		active-unit(red-inf);
		active-unit(red-ved);
		active-unit(red-veh);
		active-unit(red-lead);
		same-side(red-inf, red-ved);
		same-side(red-inf, red-veh);
		same-side(red-inf, red-lead);
		same-side(red-ved, red-inf);
		same-side(red-ved, red-veh);
		same-side(red-ved, red-lead);
		same-side(red-veh, red-inf);
		same-side(red-veh, red-ved);
		same-side(red-veh, red-lead);
		same-side(red-lead, red-inf);
		same-side(red-lead, red-ved);
		same-side(red-lead, red-veh);
		same-side(blue-inf, blue-ved);
		same-side(blue-ved, blue-inf);
		same-side(red-inf, red-inf);
		same-side(red-ved, red-ved);
		same-side(red-veh, red-veh);
		same-side(red-lead, red-lead);
		same-side(blue-inf, blue-inf);
		same-side(blue-ved, blue-ved);
		adjacent(h1, h2);
		adjacent(h2, h1);
		adjacent(h2, h3);
		adjacent(h3, h2);
		adjacent(h3, h4);
		adjacent(h4, h3);
		// h2-h3 is an unfrozen river edge: ZOC does not cross it
		river-edge(h2, h3);
		river-edge(h3, h2);
	};
}

instance zoc-4-pilot {
	domain = zoc-4;
	non-fluents = zoc-4-nf;
	init-state {
		at(red-inf, h1);
		at(red-ved, h1);
		at(blue-inf, h2);
		at(red-veh, h3);
		at(blue-ved, h3);
		at(red-lead, h4);
		combat-done = false;
		die-roll = @d1;
	};
	max-nondef-actions = 1;
	horizon = 4;
	discount = 1.0;
}
