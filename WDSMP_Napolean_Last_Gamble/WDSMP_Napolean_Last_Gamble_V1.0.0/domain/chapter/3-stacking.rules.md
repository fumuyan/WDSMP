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
# 3-stacking 多方言规则源

;; 【规则】3-stacking 领域声明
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
    (has-officer ?h - hex)
    (in ?u - unit ?h - hex)
    (no-vehicle-stack ?h - hex)
    (phase-end)
    (pontoon ?u - unit)
    (road-march ?u - unit)
    (same-division-hex ?h - hex)
    (same-division-unit ?u1 ?u2 - combat-unit)
    (stack-legal ?h - hex)
    (train ?u - unit)
  )

;; 【规则】3-stacking 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：数值声明：本章使用的数值函数。
(:functions
    (infantry-count ?h - hex)
    (stack-count ?h - hex)
    (vedette-count ?h - hex)
  )

;; 【规则】3-stacking derived — 3.1 的代价、3.3 的道路行军/浮桥限制是对 7 移动与 18 移开动作的 / 接口，写在文件末尾的注释里，不在本域新增动作。
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：3.1 的代价、3.3 的道路行军/浮桥限制是对 7 移动与 18 移开动作的；接口，写在文件末尾的注释里，不在本域新增动作。
(:derived (same-division-hex ?h - hex)
    (forall (?u1 ?u2 - combat-unit)
      (or (not (and (in ?u1 ?h) (in ?u2 ?h)))
          (same-division-unit ?u1 ?u2))))

;; 【规则】3-stacking derived — 3.3：浮桥与辎重车不能与任何类型的单位堆叠（含其他车辆）
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：3.3：浮桥与辎重车不能与任何类型的单位堆叠（含其他车辆）
(:derived (no-vehicle-stack ?h - hex)
    (not (exists (?u ?v - unit)
           (and (in ?u ?h) (in ?v ?h) (not (= ?u ?v))
                (or (pontoon ?u) (train ?u) (pontoon ?v) (train ?v))))))

;; 【规则】3-stacking derived — 3.21 / 3.22 / 3.23 / 3.24 的合取
;; 【方言】[派生] PDDL2.2；[数值] PDDL2.1
;; 【代码】
;; 规则主干：3.21；3.22；3.23；3.24 的合取
(:derived (stack-legal ?h - hex)
    (and
      (no-vehicle-stack ?h)
      ; 总数：基本 2；同师无将 3；有军官 5
      (or (<= (stack-count ?h) 2)
          (and (same-division-hex ?h) (<= (stack-count ?h) 3))
          (and (has-officer ?h) (<= (stack-count ?h) 5)))
      ; 步兵：有军官时最多 2，整堆同师则 3
      (or (not (has-officer ?h))
          (and (same-division-hex ?h) (<= (infantry-count ?h) 3))
          (and (not (same-division-hex ?h)) (<= (infantry-count ?h) 2)))
      ; 3.24：额外侦骑最多 3
      (<= (vedette-count ?h) 3)))

;; 【规则】3-stacking constraints — 3.1：仅在一个阶段结束时检查堆叠上限
;; 【方言】[约束] PDDL3
;; 【代码】
;; 规则主干：3.1：仅在一个阶段结束时检查堆叠上限
(:constraints
    (and
      (always
        (imply (phase-end)
               (forall (?h - hex) (stack-legal ?h))))))

;; 【规则】3-stacking 认知层 — 堆叠组成与军官在场是阶段末可观察/可公告的信息
;; 【方言】[认知] E-PDDL
;; 【代码】
;; 规则主干：堆叠组成与军官在场是阶段末可观察/可公告的信息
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
;   - 3.1 堆叠上限只在阶段末检查；phase-end 由控制层阶段信号置真（NOTICE §5.2）。
;   - stack-legal / same-division-hex / no-vehicle-stack 是 [派生] 的公共规则，
;     由公开的位置事实与问题数据给出；本块让 agent 私有观察“某单位在某格”
;     “该格有军官”，并把堆叠组成公开宣告。
;   - 3.2/3.3 的动态堆叠基数与集合聚合是 E-PDDL 固定对象模型表达不了的
;     方言天花板（见下方标记，引 NOTICE §2.2）。
; 悬置: 本章无新增自然语言歧义。
;; 【不可落域】3.2 :: 同格堆叠上限与同师整堆需要动态堆叠集合、集合基数与聚合，E-PDDL 没有一等堆叠/集合对象，只能用同格谓词与问题数据近似 :: NOTICE 2.2
;; 【不可落域】3.3 :: 浮桥/辎重车“不能与任何类型单位同格”要对同格全部单位做动态集合判定，E-PDDL 无法聚合计数 :: NOTICE 2.2
(:action announce-stack-composition
  :act_type announcement
  :parameters (?i - agent ?u - unit ?h - hex)
  :precondition (and
    (phase-end)
    (in ?u ?h)
    ([?i] (in ?u ?h)))
  :effect (in ?u ?h)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action sense-in-stack
  :act_type sensing
  :parameters (?i - agent ?u - unit ?h - hex)
  :precondition (and
    (in ?u ?h)
    ([?i] (phase-end)))
  :effect (in ?u ?h)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action sense-officer-present
  :act_type sensing
  :parameters (?i - agent ?h - hex)
  :precondition (and
    (phase-end)
    ([?i] (phase-end)))
  :effect (has-officer ?h)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
; ============================================================

;; 【规则】3.1/3.21–3.24/3.3 阶段末堆叠上限检查（红蓝双方 agent 版阶段收束）
;; 【方言】[多智] MA-PDDL
;; 【代码】
;; 规则主干：3.1/3.21–3.24/3.3 阶段末堆叠上限检查（红蓝双方 agent 版阶段收束）
; MA-PDDL 确定性档（含 :numeric-fluents）。stack-legal 由 [派生] 给出（数值计数 + 同格/同师谓词近似）；
; MA-PDDL 不支持 PDDL3 约束，故把“仅在一个阶段结束时检查堆叠上限”写成双方 agent 可执行的
; 阶段收束动作：只有全部格满足 stack-legal 才允许消费 phase-end。
; NOTICE §1.1 悬置：16.12/16.22 的暂态超堆叠窗口由 16 章口径给出，本块只做阶段末检查。

(:agents red blue)

(:action end-phase-stack-check-red
  :agent red
  :parameters ()
  :precondition (and (phase-end) (forall (?h - hex) (stack-legal ?h)))
  :effect (not (phase-end))
)

(:action end-phase-stack-check-blue
  :agent blue
  :parameters ()
  :precondition (and (phase-end) (forall (?h - hex) (stack-legal ?h)))
  :effect (not (phase-end))
)

;; 【不可落域】3.2 :: 堆叠上限需要一等“堆叠”对象与动态集合计数，MA-PDDL 无集合/基数运算符，只能以 stack-count 数值近似 :: NOTICE 2.2
;; 【不可落域】3.3 :: 同师整堆与车辆/浮桥车不得堆叠依赖动态堆叠身份 :: NOTICE 2.2

;; 【规则】3-stacking 3.1：本章没有固有随机分支；PPDDL 档要求概率效果，这里把控制层在阶段末掷的 D6 骰面登记为唯一随机源（NOTICE §5.3），不改变堆叠上限与同师整堆的判定。
;; 【方言】[随机] PPDDL
;; 【代码】
;; 规则主干：3-stacking 3.1：本章没有固有随机分支；PPDDL 档要求概率效果，这里把控制层在阶段末掷的 D6 骰面登记为唯一随机源（NOTICE §5.3），不改变堆叠上限与同师整堆的判定。
(:action roll-stacking-die
    :parameters ()
    :precondition (phase-end)
    :effect (probabilistic
      (/ 1 6) (roll-face r1 d1)
      (/ 1 6) (roll-face r2 d2)
      (/ 1 6) (roll-face r3 d3)
      (/ 1 6) (roll-face r4 d4)
      (/ 1 6) (roll-face r5 d5)
      (/ 1 6) (roll-face r6 d6)
    )
  )

;; 【规则】3.1 只在阶段结束时检查堆叠上限：PDDL+ 事件在 phase-end 信号上做合法性检查，只有全部格 stack-legal 时阶段才能收尾。
;; 【方言】[连续] PDDL+
;; 【代码】
;; 规则主干：3.1 只在阶段结束时检查堆叠上限：PDDL+ 事件在 phase-end 信号上做合法性检查，只有全部格 stack-legal 时阶段才能收尾。
(:event close-phase-with-legal-stacks
    :parameters ()
    :precondition (and (phase-end)
                       (forall (?h - hex) (stack-legal ?h)))
    :effect (not (phase-end))
  )


;; 【规则】3-stacking 行动层 HTN（HDDL 1.0）：堆叠上限检查、进入格、道路行军、侦骑堆叠
;; 【方言】[HDDL] 层次任务
;; 【代码】
;; 规则主干：3-stacking 行动层 HTN（HDDL 1.0）：堆叠上限检查、进入格、道路行军、侦骑堆叠
; ------------------------------------------------------------
; 3-stacking — HDDL 1.0（:typing :hierarchy :negative-preconditions）
; 动作层任务/方法：与 2-rules-chain 的规则链互补，本域只做本章原子动作的分解。
; 输入谓词（问题数据/控制层预计算）：stack-legal、stack-allowed、vedette-slot。
; 阶段谓词 phase-end 由控制层在阶段末置真。
; NOTICE §1.1 悬置：16.12/16.22 暂态超堆叠窗口未定义，本域按 3.24 上限保守表示。
; ------------------------------------------------------------
(define (domain napoleon-stacking-hddl)
  (:requirements :typing :hierarchy :negative-preconditions)
  (:types
    hex - object
    unit - object
    infantry leader officer vedette vehicle - unit
  )
  (:predicates
    (at ?u - unit ?h - hex)
    (adjacent ?h1 ?h2 - hex)
    (same-division ?u1 ?u2 - unit)
    (has-officer ?h - hex)
    (phase-end)
    (stack-legal ?h - hex)
    (stack-allowed ?u - unit ?h - hex)
    (vedette-slot ?h - hex)
    (pontoon ?u - unit)
    (train ?u - unit)
    (road-march ?u - unit)
    (stack-checked ?h - hex)
    (stack-violation ?h - hex)
    (vedette-stacked ?v - vedette)
  )
  ;; 【不可落域】3.2 :: 无一等堆叠对象与动态集合计数，堆叠上限只能由问题数据谓词 stack-legal 预计算 :: NOTICE 2.2
  ;; 【不可落域】3.3 :: 无一等堆叠对象与动态集合聚合，浮桥/辎重车与同格单位的关系由问题数据给定 :: NOTICE 2.2
  (:tasks
    (stack-limit-check ?h - hex)
    (enter-hex-task ?u - unit ?from ?to - hex)
    (road-march-task ?u - unit ?h - hex)
    (road-march-end-task ?u - unit)
    (vedette-stack-task ?v - vedette ?h - hex)
    (stacking-phase ?h - hex)
  )
  (:action accept-stack
    :parameters (?h - hex)
    :precondition (and (phase-end) (stack-legal ?h))
    :effect (stack-checked ?h)
  )
  (:action flag-stack-violation
    :parameters (?h - hex)
    :precondition (and (phase-end) (not (stack-legal ?h)))
    :effect (stack-violation ?h)
  )
  (:action enter-hex
    :parameters (?u - unit ?from ?to - hex)
    :precondition (and
      (at ?u ?from)
      (adjacent ?from ?to)
      (stack-allowed ?u ?to)
      (not (pontoon ?u))
      (not (train ?u))
    )
    :effect (and (not (at ?u ?from)) (at ?u ?to))
  )
  (:action join-road-march
    :parameters (?u - unit ?h - hex)
    :precondition (and (at ?u ?h) (not (pontoon ?u)) (not (train ?u)))
    :effect (road-march ?u)
  )
  (:action leave-road-march
    :parameters (?u - unit)
    :precondition (and (road-march ?u))
    :effect (not (road-march ?u))
  )
  (:action attach-vedette
    :parameters (?v - vedette ?h - hex)
    :precondition (and (at ?v ?h) (vedette-slot ?h))
    :effect (vedette-stacked ?v)
  )
  (:method m-stack-accept
    :parameters (?h - hex)
    :task (stack-limit-check ?h)
    :precondition (and (phase-end) (stack-legal ?h))
    :ordered-subtasks (and (t1 (accept-stack ?h)))
  )
  (:method m-stack-violation
    :parameters (?h - hex)
    :task (stack-limit-check ?h)
    :precondition (and (phase-end) (not (stack-legal ?h)))
    :ordered-subtasks (and (t1 (flag-stack-violation ?h)))
  )
  (:method m-enter-hex
    :parameters (?u - unit ?from ?to - hex)
    :task (enter-hex-task ?u ?from ?to)
    :precondition (and (at ?u ?from) (adjacent ?from ?to) (stack-allowed ?u ?to))
    :ordered-subtasks (and (t1 (enter-hex ?u ?from ?to)))
  )
  (:method m-road-march
    :parameters (?u - unit ?h - hex)
    :task (road-march-task ?u ?h)
    :precondition (and (at ?u ?h) (not (pontoon ?u)) (not (train ?u)))
    :ordered-subtasks (and (t1 (join-road-march ?u ?h)))
  )
  (:method m-road-march-end
    :parameters (?u - unit)
    :task (road-march-end-task ?u)
    :precondition (and (road-march ?u))
    :ordered-subtasks (and (t1 (leave-road-march ?u)))
  )
  (:method m-vedette-stack
    :parameters (?v - vedette ?h - hex)
    :task (vedette-stack-task ?v ?h)
    :precondition (and (at ?v ?h) (vedette-slot ?h))
    :ordered-subtasks (and (t1 (attach-vedette ?v ?h)))
  )
  (:method m-stacking-phase
    :parameters (?h - hex ?v - vedette)
    :task (stacking-phase ?h)
    :precondition (and (phase-end) (vedette-slot ?h) (at ?v ?h))
    :subtasks (and
      (t1 (stack-limit-check ?h))
      (t2 (vedette-stack-task ?v ?h))
    )
    :ordering (and (< t1 t2))
  )
)

;; 【规则】3-stacking — RDDL 2.0（IPPC 2011）自包含模型：阶段末堆叠上限/同师整堆/车辆禁堆叠（3.1/3.21-3.24/3.3）
;; 【方言】[随机] RDDL
;; 【代码】
// 规则主干：RDDL 2.0（IPPC 2011）自包含模型：阶段末堆叠上限/同师整堆/车辆禁堆叠（3.1/3.21-3.24/3.3）
// 3-stacking — RDDL 2.0 (IPPC 2011) self-contained model
// source: domain/chapter/3-stacking.rules.md
// 3.1/3.21-3.24/3.3: stacking limits are checked at phase end.  RDDL sum
// aggregates replace the PDDL numeric functions stack-count / infantry-count /
// vedette-count, so the rule is checked on state-action-constraints.
//   * no pontoon/train (vehicle) may share a hex with any other unit (3.3);
//   * total <= 2, or <= 3 when all combat units in the hex are same-division,
//     or <= 5 in a hex with an officer (3.21);
//   * with an officer: infantry <= 3 if same-division, else <= 2 (3.22);
//   * vedettes <= 3 (3.24).
// No rule action exists in this chapter: control-end-phase sets phase-end and
// roll-d6 is the control-layer entropy action (NOTICE §5.3).
// NOTICE §1.1 悬置：16.12/16.22 的侦骑暂态超堆叠窗口未定；本模型只按 3.24
// 的 3 骑上限检查，暂态例外由 16 章/控制层处理。
domain stacking-3 {
	requirements = { reward-deterministic };

	types {
		unit : object;
		hex : object;
		die-face : { @d1, @d2, @d3, @d4, @d5, @d6 };
	};

	pvariables {
		same-division(unit, unit) : { non-fluent, bool, default = false };
		has-officer(hex) : { non-fluent, bool, default = false };
		pontoon(unit) : { non-fluent, bool, default = false };
		train(unit) : { non-fluent, bool, default = false };
		combat-unit(unit) : { non-fluent, bool, default = false };
		infantry(unit) : { non-fluent, bool, default = false };
		vedette(unit) : { non-fluent, bool, default = false };

		at(unit, hex) : { state-fluent, bool, default = false };
		phase-end : { state-fluent, bool, default = false };
		die-roll : { state-fluent, die-face, default = @d1 };

		control-end-phase : { action-fluent, bool, default = false };
		roll-d6 : { action-fluent, bool, default = false };
	};

	cpfs {
		at'(?u, ?h) = KronDelta(at(?u, ?h));
		phase-end' = if ( control-end-phase ) then KronDelta(true) else KronDelta(phase-end);
		die-roll' =
			if ( roll-d6 )
			then Discrete(die-face, @d1 : 1/6, @d2 : 1/6, @d3 : 1/6,
			                        @d4 : 1/6, @d5 : 1/6, @d6 : 1/6)
			else KronDelta(die-roll);
	};

	state-action-constraints {
		// only checked at phase end (3.1)
		phase-end =>
			( forall_{?h : hex} [
				// 3.3: vehicle (pontoon/train) cannot stack with any unit
				( ( ( sum_{?u : unit} [ if ( at(?u, ?h) ^ ( pontoon(?u) | train(?u) ) ) then 1 else 0 ] ) >= 1 )
				  => ( ( sum_{?u : unit} [ if ( at(?u, ?h) ) then 1 else 0 ] ) <= 1 ) ) ^
				// 3.21: total stack limit
				( ( ( sum_{?u : unit} [ if ( at(?u, ?h) ) then 1 else 0 ] ) <= 2 ) |
				  ( ( forall_{?u1 : unit, ?u2 : unit} [
				        ( at(?u1, ?h) ^ at(?u2, ?h) ^ combat-unit(?u1) ^ combat-unit(?u2) ) => same-division(?u1, ?u2)
				      ] ) ^ ( ( sum_{?u : unit} [ if ( at(?u, ?h) ) then 1 else 0 ] ) <= 3 ) ) |
				  ( has-officer(?h) ^ ( ( sum_{?u : unit} [ if ( at(?u, ?h) ) then 1 else 0 ] ) <= 5 ) ) ) ^
				// 3.22: infantry sub-limit with an officer
				( ~has-officer(?h) |
				  ( ( forall_{?u1 : unit, ?u2 : unit} [
				        ( at(?u1, ?h) ^ at(?u2, ?h) ^ combat-unit(?u1) ^ combat-unit(?u2) ) => same-division(?u1, ?u2)
				      ] ) ^ ( ( sum_{?u : unit} [ if ( at(?u, ?h) ^ infantry(?u) ) then 1 else 0 ] ) <= 3 ) ) |
				  ( ~( forall_{?u1 : unit, ?u2 : unit} [
				        ( at(?u1, ?h) ^ at(?u2, ?h) ^ combat-unit(?u1) ^ combat-unit(?u2) ) => same-division(?u1, ?u2)
				      ] ) ^ ( ( sum_{?u : unit} [ if ( at(?u, ?h) ^ infantry(?u) ) then 1 else 0 ] ) <= 2 ) ) ) ^
				// 3.24: at most 3 vedettes in a hex
				( ( sum_{?u : unit} [ if ( at(?u, ?h) ^ vedette(?u) ) then 1 else 0 ] ) <= 3 )
			] );

		control-end-phase => ~phase-end;
	};

	reward = ( if ( control-end-phase ) then 1 else 0 );
}

non-fluents stacking-3-nf {
	domain = stacking-3;
	objects {
		unit : {
			red-inf1, red-inf2, red-inf3, red-cav, red-art, red-off, red-ved,
			blue-inf1, blue-inf2
		};
		hex : { h1, h2, h3 };
	};
	non-fluents {
		has-officer(h1);
		pontoon(red-off);
		combat-unit(red-inf1);
		combat-unit(red-inf2);
		combat-unit(red-inf3);
		combat-unit(red-cav);
		combat-unit(red-art);
		combat-unit(blue-inf1);
		combat-unit(blue-inf2);
		infantry(red-inf1);
		infantry(red-inf2);
		infantry(red-inf3);
		infantry(blue-inf1);
		infantry(blue-inf2);
		vedette(red-ved);
		// same division: all red units, and blue infantry
		same-division(red-inf1, red-inf1);
		same-division(red-inf1, red-inf2);
		same-division(red-inf1, red-inf3);
		same-division(red-inf1, red-cav);
		same-division(red-inf1, red-art);
		same-division(red-inf2, red-inf1);
		same-division(red-inf2, red-inf2);
		same-division(red-inf2, red-inf3);
		same-division(red-inf2, red-cav);
		same-division(red-inf2, red-art);
		same-division(red-inf3, red-inf1);
		same-division(red-inf3, red-inf2);
		same-division(red-inf3, red-inf3);
		same-division(red-inf3, red-cav);
		same-division(red-inf3, red-art);
		same-division(red-cav, red-inf1);
		same-division(red-cav, red-inf2);
		same-division(red-cav, red-inf3);
		same-division(red-cav, red-cav);
		same-division(red-cav, red-art);
		same-division(red-art, red-inf1);
		same-division(red-art, red-inf2);
		same-division(red-art, red-inf3);
		same-division(red-art, red-cav);
		same-division(red-art, red-art);
		same-division(blue-inf1, blue-inf1);
		same-division(blue-inf1, blue-inf2);
		same-division(blue-inf2, blue-inf1);
		same-division(blue-inf2, blue-inf2);
	};
}

instance stacking-3-pilot {
	domain = stacking-3;
	non-fluents = stacking-3-nf;
	init-state {
		// h1: 3 same-division units with an officer -> legal (cap 3)
		at(red-inf1, h1);
		at(red-inf2, h1);
		at(red-cav, h1);
		// h2: 2 units without an officer -> legal (cap 2)
		at(red-inf3, h2);
		at(blue-inf1, h2);
		at(red-ved, h1);
		// h3: a pontoon alone -> legal
		at(red-off, h3);
		phase-end = false;
		die-roll = @d1;
	};
	max-nondef-actions = 1;
	horizon = 4;
	discount = 1.0;
}
