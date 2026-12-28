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
# 10-combat 多方言规则源

;; 【规则】10-combat 领域声明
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
    (charged-unit ?a - unit)
    (bridge-edge ?h1 ?h2 - hex)
    (engaged ?a - unit ?d - unit)
    (frozen-edge ?h1 ?h2 - hex)
    (no-pursuit ?a - unit)
    (river-edge ?h1 ?h2 - hex)
    (road-march ?u - unit)
    (adjacent ?h1 ?h2 - hex)
    (artillery ?u - unit)
    (at ?u - unit ?h - hex)
    (cavalry ?u - unit)
    (declared ?a - unit ?d - unit)
    (die ?d - die-face)
    (eliminated ?u - unit)
    (ezoc ?s - side ?h - hex)
    (ezoc-nonvedette ?s - side ?h - hex)
    (in-contact ?a - unit ?d - unit)
    (must-pre-retreat ?u - unit)
    (phase-combat)
    (phase-combat-start)
    (phase-pre-retreat-end)
    (pre-retreat-done ?u - unit)
    (resolved ?a - unit ?d - unit)
    (side-of ?u - unit ?s - side)
    (vehicle ?u - unit)
    (vedette ?u - unit)
  )

;; 【规则】10-combat 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：数值声明：本章无独立数值函数。
(:functions
  )

;; 【规则】10-combat derived — 16.26：与敌相邻且未与己方战斗单位同格的侦骑必须战前撤退
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：16.26：与敌相邻且未与己方战斗单位同格的侦骑必须战前撤退
(:derived (must-pre-retreat ?u - unit)
    (exists (?h - hex ?s - side)
      (and
        (at ?u ?h)
        (vedette ?u)
        (side-of ?u ?s)
        (exists (?e - unit ?he - hex)
          (and (at ?e ?he) (not (side-of ?e ?s)) (adjacent ?h ?he)))
        (not (exists (?c - combat-unit)
               (and (at ?c ?h) (side-of ?c ?s) (not (= ?c ?u))))))))

;; 【规则】10-combat action — apply-crt 动作消费，避免把 12 的表抄进 10。 / 规则 r10.2.1.1
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 规则主干：apply-crt 动作消费，避免把 12 的表抄进 10。
(:action pre-battle-retreat
    :parameters (?u - unit ?h ?to - hex ?s - side)
    :precondition (and
      (phase-combat-start)
      (at ?u ?h)
      (adjacent ?h ?to)
      (side-of ?u ?s)
      ; 16.26：敌方侦骑不能阻止敌方部队使用战前撤退，故用非侦骑控制区
      (ezoc-nonvedette ?s ?h)
      ; 10.21：骑兵、炮兵；16.26：与敌接触且未与己方战斗单位堆叠的侦骑
      (or (cavalry ?u) (artillery ?u) (vedette ?u))
      (not (pre-retreat-done ?u))  ; 同一回合只能一次
      (not (ezoc-nonvedette ?s ?to)) ; 撤退必须离开敌方控制区（10.21）
    )
    :effect (and
      (not (at ?u ?h))
      (at ?u ?to)
      (pre-retreat-done ?u)
    )
  )

;; 【规则】10-combat action — 10.21/16.26：骑兵或侦骑可一次退 1 或 2 格；这里给两格版本。 / 只能进入不在敌方（非侦骑）控制区中的格；中间格也不能在敌方控制区。
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 规则主干：10.21/16.26：骑兵或侦骑可一次退 1 或 2 格；这里给两格版本。只能进入不在敌方（非侦骑）控制区中的格；中间格也不能在敌方控制区。
(:action pre-battle-retreat-2
    :parameters (?u - unit ?h ?mid ?to - hex ?s - side)
    :precondition (and
      (phase-combat-start)
      (at ?u ?h)
      (adjacent ?h ?mid)
      (adjacent ?mid ?to)
      (side-of ?u ?s)
      (ezoc-nonvedette ?s ?h)
      (or (cavalry ?u) (vedette ?u))
      (not (pre-retreat-done ?u))
      (not (ezoc-nonvedette ?s ?mid))
      (not (ezoc-nonvedette ?s ?to))
    )
    :effect (and
      (not (at ?u ?h))
      (at ?u ?to)
      (pre-retreat-done ?u)
    )
  )

;; 【规则】10-combat action — 16.26 / 12.34：必须战前撤退的侦骑若没有可退入的非敌方控制区格， / 立即被消灭（由 22.25 转入等待回复栏）。
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 规则主干：16.26；12.34：必须战前撤退的侦骑若没有可退入的非敌方控制区格，立即被消灭（由 22.25 转入等待回复栏）。
(:action pre-retreat-eliminate
    :parameters (?u - unit ?h - hex ?s - side)
    :precondition (and
      (must-pre-retreat ?u)
      (at ?u ?h)
      (side-of ?u ?s)
      (not (exists (?to - hex)
             (and (adjacent ?h ?to) (not (ezoc-nonvedette ?s ?to)))))
    )
    :effect (and
      (not (at ?u ?h))
      (eliminated ?u)
      (pre-retreat-done ?u)
    )
  )

;; 【规则】10-combat action — 单位对单位的 declared，堆叠合并由 12 的战斗力聚合处理。 / 规则 r10.3.1.1
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 规则主干：单位对单位的 declared，堆叠合并由 12 的战斗力聚合处理。
(:action declare-attack
    :parameters (?a - unit ?d - unit ?ha ?hd - hex)
    :precondition (and
      (phase-combat)
      (at ?a ?ha)
      (at ?d ?hd)
      (in-contact ?a ?d)
      (not (road-march ?a))
      (not (charged-unit ?a))
      ; 16.24：侦骑是非战斗单位，不能进攻或防御
      (not (vedette ?a))
      (not (vedette ?d))
      ; 18.13：车辆无战斗力，不能进攻或防御
      (not (vehicle ?a))
      (not (vehicle ?d))
      ; 10.32：无桥不能进攻未冻结河流对岸（冻结或有桥可进攻）
      (or (not (river-edge ?ha ?hd))
          (frozen-edge ?ha ?hd)
          (bridge-edge ?ha ?hd))
      (not (declared ?a ?d))
    )
    :effect (and
      (declared ?a ?d)
      (engaged ?a ?d)
      ; 10.32：有桥可进攻但不能追击
      (when (bridge-edge ?ha ?hd) (no-pursuit ?a))
    )
  )

;; 【规则】10-combat action — 本动作只掷骰，结果由 12 的 apply-crt 消费 (die ?d)。 / 规则 r10.4.1
;; 【方言】[随机] PPDDL
;; 【代码】
;; 规则主干：本动作只掷骰，结果由 12 的 apply-crt 消费 (die ?d)。
(:action resolve-combat
    :parameters (?a - unit ?d - unit)
    :precondition (and
      (declared ?a ?d)
      (engaged ?a ?d)
      (not (resolved ?a ?d))
    )
    :effect (probabilistic
      (/ 1 6) (and (resolved ?a ?d) (die d1))
      (/ 1 6) (and (resolved ?a ?d) (die d2))
      (/ 1 6) (and (resolved ?a ?d) (die d3))
      (/ 1 6) (and (resolved ?a ?d) (die d4))
      (/ 1 6) (and (resolved ?a ?d) (die d5))
      (/ 1 6) (and (resolved ?a ?d) (die d6))
    )
  )

;; 【规则】10-combat constraints — 12 战斗结果表：本域只掷 D6；列×骰点的查表与结果执行在 12。 / 16.26：战前撤退步骤结束时，必须撤退的侦骑只能处于已退妥或已消灭
;; 【方言】[约束] PDDL3
;; 【代码】
;; 规则主干：12 战斗结果表：本域只掷 D6；列×骰点的查表与结果执行在 12。16.26：战前撤退步骤结束时，必须撤退的侦骑只能处于已退妥或已消灭
(:constraints
    (and
      (always
        (imply (phase-pre-retreat-end)
          (forall (?u - unit)
            (imply (must-pre-retreat ?u)
                   (or (pre-retreat-done ?u) (eliminated ?u))))))))

;; 【规则】10-combat 认知层 — 进攻宣告/掷骰结果的观察与公开
;; 【方言】[认知] E-PDDL
;; 【代码】
;; 规则主干：进攻宣告/掷骰结果的观察与公开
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
;   - declared / engaged / resolved / no-pursuit 是状态事实；10.3 的进攻宣告是公开的，
;     10.4 的 D6 骰点结果由 [随机] PPDDL 块枚举，在本轨道只能作为观察结果。
;   - 本块用 announcement 公开宣告进攻、sensing 观察是否已结算/已宣告，
;     并给出带知识前提的 declare-attack-knowingly（执行者知道自己已接触目标）。
;   - 10.2 战前撤退先后手与 10.31 阶段末强制进攻检查由控制层阶段信号驱动（NOTICE §2.7）。
;   - 10.33 多格/多堆叠战斗需要动态集合聚合（NOTICE §2.2）。
;   - 10.4 D6 随机结果 E-PDDL 无概率效果（NOTICE §2.8）。
; 悬置: 本章无新增自然语言歧义。
;; 【不可落域】10.2 :: 战前撤退的先后手顺序与展示/撤退窗口由控制层阶段信号驱动，E-PDDL 没有自动事件引擎 :: NOTICE 2.7
;; 【不可落域】10.31 :: 阶段末强制进攻的自动检查没有事件引擎，只能由控制层阶段信号触发与检查 :: NOTICE 2.7
;; 【不可落域】10.33 :: 多格/多堆叠战斗（最多 6 个进攻堆叠、堆叠整体进攻、一个堆叠进攻多个目标）需要动态堆叠集合与聚合，E-PDDL 无法表达 :: NOTICE 2.2
;; 【不可落域】10.4 :: 战斗结算的 D6 掷骰是随机结果，E-PDDL 没有概率效果，只能由控制层作为公开事件提供 :: NOTICE 2.8
(:action announce-attack-declaration
  :act_type announcement
  :parameters (?i - agent ?a ?d - unit ?ha ?hd - hex)
  :precondition (and
    (phase-combat)
    (declared ?a ?d)
    (at ?a ?ha)
    (at ?d ?hd)
    ([?i] (declared ?a ?d)))
  :effect (declared ?a ?d)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action observe-combat-roll
  :act_type sensing
  :parameters (?i - agent ?a ?d - unit)
  :precondition (and
    (engaged ?a ?d)
    ([?i] (declared ?a ?d)))
  :effect (resolved ?a ?d)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action declare-attack-knowingly
  :act_type ontic
  :parameters (?i - agent ?a ?d - unit ?ha ?hd - hex)
  :precondition (and
    (phase-combat)
    (at ?a ?ha)
    (at ?d ?hd)
    (in-contact ?a ?d)
    (not (declared ?a ?d))
    ([?i] (in-contact ?a ?d)))
  :effect (and
    (declared ?a ?d)
    (engaged ?a ?d))
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
; ============================================================

;; 【规则】r10.2.1.1 战前撤退与 r10.3.1.1 进攻宣告（红蓝双方 agent 版）；r10.4.1 掷骰为 NOTICE 天花板
;; 【方言】[多智] MA-PDDL
;; 【代码】
;; 规则主干：r10.2.1.1 战前撤退与 r10.3.1.1 进攻宣告（红蓝双方 agent 版）；r10.4.1 掷骰为 NOTICE 天花板
; MA-PDDL 确定性档。[经典] 的 pre-battle-retreat / declare-attack 为 agent-neutral 共享动作；
; 下面给出红/蓝双方 agent 版（agent 指明执行方，前置/效果的状态语义不变）。
(:agents red blue)

(:action pre-battle-retreat-red
  :agent red
  :parameters (?u - unit ?h ?to - hex ?s - side)
  :precondition (and
    (phase-combat-start)
    (at ?u ?h)
    (adjacent ?h ?to)
    (side-of ?u ?s)
    (ezoc-nonvedette ?s ?h)
    (or (cavalry ?u) (artillery ?u) (vedette ?u))
    (not (pre-retreat-done ?u))
    (not (ezoc-nonvedette ?s ?to))
  )
  :effect (and
    (not (at ?u ?h))
    (at ?u ?to)
    (pre-retreat-done ?u)
  )
)

(:action pre-battle-retreat-blue
  :agent blue
  :parameters (?u - unit ?h ?to - hex ?s - side)
  :precondition (and
    (phase-combat-start)
    (at ?u ?h)
    (adjacent ?h ?to)
    (side-of ?u ?s)
    (ezoc-nonvedette ?s ?h)
    (or (cavalry ?u) (artillery ?u) (vedette ?u))
    (not (pre-retreat-done ?u))
    (not (ezoc-nonvedette ?s ?to))
  )
  :effect (and
    (not (at ?u ?h))
    (at ?u ?to)
    (pre-retreat-done ?u)
  )
)

(:action declare-attack-red
  :agent red
  :parameters (?a - unit ?d - unit ?ha ?hd - hex)
  :precondition (and
    (phase-combat)
    (at ?a ?ha)
    (at ?d ?hd)
    (in-contact ?a ?d)
    (not (road-march ?a))
    (not (charged-unit ?a))
    (not (vedette ?a))
    (not (vedette ?d))
    (not (vehicle ?a))
    (not (vehicle ?d))
    (or (not (river-edge ?ha ?hd))
        (frozen-edge ?ha ?hd)
        (bridge-edge ?ha ?hd))
    (not (declared ?a ?d))
  )
  :effect (and
    (declared ?a ?d)
    (engaged ?a ?d)
    (when (bridge-edge ?ha ?hd) (no-pursuit ?a))
  )
)

(:action declare-attack-blue
  :agent blue
  :parameters (?a - unit ?d - unit ?ha ?hd - hex)
  :precondition (and
    (phase-combat)
    (at ?a ?ha)
    (at ?d ?hd)
    (in-contact ?a ?d)
    (not (road-march ?a))
    (not (charged-unit ?a))
    (not (vedette ?a))
    (not (vedette ?d))
    (not (vehicle ?a))
    (not (vehicle ?d))
    (or (not (river-edge ?ha ?hd))
        (frozen-edge ?ha ?hd)
        (bridge-edge ?ha ?hd))
    (not (declared ?a ?d))
  )
  :effect (and
    (declared ?a ?d)
    (engaged ?a ?d)
    (when (bridge-edge ?ha ?hd) (no-pursuit ?a))
  )
)

;; 【不可落域】r10.4.1 :: 战斗掷骰（die d1..d6 各 1/6）需要概率效果，MA-PDDL 确定性档不能表达 :: NOTICE 2.8
;; 【不可落域】10.33 :: 多格/多堆叠战斗（最多 6 个进攻堆叠、堆叠整体进攻、一个堆叠进攻多个目标）需要动态堆叠对象与聚合 :: NOTICE 2.2
;; 【不可落域】10.2 :: 战前撤退的先后手顺序与时点由控制层阶段驱动，MA-PDDL 无事件引擎 :: NOTICE 2.7

;; 【规则】16.26/10.21：战前撤退步骤结束时，必须撤退的侦骑若仍未退妥且未被消灭，由 PDDL+ 事件立即消灭（随后由 22.25 转入等待回复栏）。
;; 【方言】[连续] PDDL+
;; 【代码】
;; 规则主干：16.26/10.21：战前撤退步骤结束时，必须撤退的侦骑若仍未退妥且未被消灭，由 PDDL+ 事件立即消灭（随后由 22.25 转入等待回复栏）。
(:event enforce-pre-retreat-end
    :parameters (?u - unit)
    :precondition (and
      (phase-pre-retreat-end)
      (must-pre-retreat ?u)
      (not (pre-retreat-done ?u))
      (not (eliminated ?u)))
    :effect (eliminated ?u)
  )


;; 【规则】10-combat 行动层 HTN（HDDL 1.0）：战前撤退、战前撤退消灭、进攻宣告、战斗结算
;; 【方言】[HDDL] 层次任务
;; 【代码】
;; 规则主干：10-combat 行动层 HTN（HDDL 1.0）：战前撤退、战前撤退消灭、进攻宣告、战斗结算
; ------------------------------------------------------------
; 10-combat — HDDL 1.0（:typing :hierarchy :negative-preconditions）
; 输入谓词（问题数据/控制层预计算）：can-pre-retreat、can-pre-retreat-2、no-retreat-hex、
;   in-contact、can-declare-attack、die-outcome（D6 骰点结果）。
; 阶段谓词 phase-combat-start / phase-combat / phase-pre-retreat-end 由控制层置真。
; NOTICE §1.2 悬置：16.26/12.34 无法撤退的处置口径未定，本域按先置 eliminated 再转等待回复保守表示。
; ------------------------------------------------------------
(define (domain napoleon-combat-hddl)
  (:requirements :typing :hierarchy :negative-preconditions)
  (:types
    hex side - object
    unit - object
  )
  (:predicates
    (phase-combat-start)
    (phase-combat)
    (phase-pre-retreat-end)
    (at ?u - unit ?h - hex)
    (adjacent ?h1 ?h2 - hex)
    (side-of ?u - unit ?s - side)
    (must-pre-retreat ?u - unit)
    (pre-retreat-done ?u - unit)
    (eliminated ?u - unit)
    (can-pre-retreat ?u - unit ?h - hex ?to - hex)
    (can-pre-retreat-2 ?u - unit ?h - hex ?mid - hex ?to - hex)
    (no-retreat-hex ?u - unit ?h - hex)
    (in-contact ?a - unit ?d - unit)
    (can-declare-attack ?a - unit ?d - unit ?ha - hex ?hd - hex)
    (declared ?a - unit ?d - unit)
    (engaged ?a - unit ?d - unit)
    (resolved ?a - unit ?d - unit)
    (die-outcome ?a - unit ?d - unit)
  )
  ;; 【不可落域】r10.4.1 :: HDDL 无概率效果，D6 骰点由控制层随机源判定后以 die-outcome 输入 :: NOTICE 2.8
  ;; 【不可落域】10.33 :: 无一等堆叠对象与动态集合聚合，多格/多堆叠战斗由问题数据给定 :: NOTICE 2.2
  (:tasks
    (pre-retreat-step ?u - unit ?h ?to - hex ?s - side)
    (pre-retreat-step-2 ?u - unit ?h ?mid ?to - hex ?s - side)
    (pre-retreat-removal ?u - unit ?h - hex)
    (attack-declaration ?a - unit ?d - unit ?ha ?hd - hex)
    (combat-resolution ?a - unit ?d - unit)
    (combat-phase-step ?a - unit ?d - unit ?ha ?hd - hex)
  )
  (:action pre-battle-retreat
    :parameters (?u - unit ?h ?to - hex ?s - side)
    :precondition (and
      (phase-combat-start)
      (at ?u ?h)
      (adjacent ?h ?to)
      (side-of ?u ?s)
      (can-pre-retreat ?u ?h ?to)
      (not (pre-retreat-done ?u))
    )
    :effect (and (not (at ?u ?h)) (at ?u ?to) (pre-retreat-done ?u))
  )
  (:action pre-battle-retreat-2
    :parameters (?u - unit ?h ?mid ?to - hex ?s - side)
    :precondition (and
      (phase-combat-start)
      (at ?u ?h)
      (adjacent ?h ?mid)
      (adjacent ?mid ?to)
      (side-of ?u ?s)
      (can-pre-retreat-2 ?u ?h ?mid ?to)
      (not (pre-retreat-done ?u))
    )
    :effect (and (not (at ?u ?h)) (at ?u ?to) (pre-retreat-done ?u))
  )
  (:action pre-retreat-eliminate
    :parameters (?u - unit ?h - hex)
    :precondition (and
      (must-pre-retreat ?u)
      (at ?u ?h)
      (no-retreat-hex ?u ?h)
    )
    :effect (and
      (not (at ?u ?h))
      (eliminated ?u)
      (pre-retreat-done ?u)
    )
  )
  (:action declare-attack
    :parameters (?a - unit ?d - unit ?ha ?hd - hex)
    :precondition (and
      (phase-combat)
      (at ?a ?ha)
      (at ?d ?hd)
      (in-contact ?a ?d)
      (can-declare-attack ?a ?d ?ha ?hd)
      (not (declared ?a ?d))
    )
    :effect (and (declared ?a ?d) (engaged ?a ?d))
  )
  (:action resolve-combat
    :parameters (?a - unit ?d - unit)
    :precondition (and
      (declared ?a ?d)
      (engaged ?a ?d)
      (not (resolved ?a ?d))
      (die-outcome ?a ?d)
    )
    :effect (resolved ?a ?d)
  )
  (:method m-pre-retreat-step
    :parameters (?u - unit ?h ?to - hex ?s - side)
    :task (pre-retreat-step ?u ?h ?to ?s)
    :precondition (and
      (phase-combat-start)
      (at ?u ?h)
      (adjacent ?h ?to)
      (side-of ?u ?s)
      (can-pre-retreat ?u ?h ?to)
      (not (pre-retreat-done ?u))
    )
    :ordered-subtasks (and (t1 (pre-battle-retreat ?u ?h ?to ?s)))
  )
  (:method m-pre-retreat-step-2
    :parameters (?u - unit ?h ?mid ?to - hex ?s - side)
    :task (pre-retreat-step-2 ?u ?h ?mid ?to ?s)
    :precondition (and
      (phase-combat-start)
      (at ?u ?h)
      (adjacent ?h ?mid)
      (adjacent ?mid ?to)
      (side-of ?u ?s)
      (can-pre-retreat-2 ?u ?h ?mid ?to)
      (not (pre-retreat-done ?u))
    )
    :ordered-subtasks (and (t1 (pre-battle-retreat-2 ?u ?h ?mid ?to ?s)))
  )
  (:method m-pre-retreat-removal
    :parameters (?u - unit ?h - hex)
    :task (pre-retreat-removal ?u ?h)
    :precondition (and
      (must-pre-retreat ?u)
      (at ?u ?h)
      (no-retreat-hex ?u ?h)
    )
    :ordered-subtasks (and (t1 (pre-retreat-eliminate ?u ?h)))
  )
  (:method m-attack-declaration
    :parameters (?a - unit ?d - unit ?ha ?hd - hex)
    :task (attack-declaration ?a ?d ?ha ?hd)
    :precondition (and
      (phase-combat)
      (at ?a ?ha)
      (at ?d ?hd)
      (in-contact ?a ?d)
      (can-declare-attack ?a ?d ?ha ?hd)
      (not (declared ?a ?d))
    )
    :ordered-subtasks (and (t1 (declare-attack ?a ?d ?ha ?hd)))
  )
  (:method m-combat-resolution
    :parameters (?a - unit ?d - unit)
    :task (combat-resolution ?a ?d)
    :precondition (and
      (declared ?a ?d)
      (engaged ?a ?d)
      (not (resolved ?a ?d))
      (die-outcome ?a ?d)
    )
    :ordered-subtasks (and (t1 (resolve-combat ?a ?d)))
  )
  (:method m-combat-phase-step
    :parameters (?a - unit ?d - unit ?ha ?hd - hex)
    :task (combat-phase-step ?a ?d ?ha ?hd)
    :precondition (and
      (phase-combat)
      (at ?a ?ha)
      (at ?d ?hd)
      (in-contact ?a ?d)
      (can-declare-attack ?a ?d ?ha ?hd)
      (not (declared ?a ?d))
    )
    :subtasks (and
      (t1 (attack-declaration ?a ?d ?ha ?hd))
      (t2 (combat-resolution ?a ?d))
    )
    :ordering (and (< t1 t2))
  )
)

;; 【规则】10-combat — RDDL 2.0（IPPC 2011）自包含模型：r10.2 战前撤退、r10.3.1.1 划定战斗、r10.4.1 掷 D6 结算、16.26 战前撤退义务
;; 【方言】[随机] RDDL
;; 【代码】
// 规则主干：RDDL 2.0（IPPC 2011）自包含模型：r10.2 战前撤退、r10.3.1.1 划定战斗、r10.4.1 掷 D6 结算、16.26 战前撤退义务
// 【不可落域】10.33 :: RDDL 2.0 没有一等堆叠对象与动态集合聚合，多格/多堆叠战斗（最多 6 个进攻堆叠、堆叠整体进攻、一个堆叠进攻多个目标）只能近似为单位对单位的 declare-attack :: NOTICE 2.2
// ============================================================
// 《拿破仑的孤注一掷》10-combat — RDDL 2.0（IPPC 2011）试点模型
// 单动作层、无并发（max-nondef-actions = 1）、完全可观察、自包含。
// 规则源：domain/chapter/10-combat.rules.md
//
// 规则映射（10 章规则源里的块）：
//   r10.2  战前撤退：pre-battle-retreat / pre-battle-retreat-2 / pre-retreat-eliminate
//   r10.3.1.1 划定战斗：declare-attack（16.24 侦骑、18.13 车辆、10.32 河流/桥）
//   r10.4.1 战斗结算：resolve-combat 掷 D6（Discrete 六面等概率）
//   16.26  战前撤退步骤结束时的义务：must-pre-retreat 的派生等价式 + 约束
//   10.33  多格/多堆叠战斗：RDDL 无一等堆叠对象（见本块首行 NOTICE 2.2 标记）
//
// 共享常量映射（_shared.rules.md）：die-face 枚举值 @d1..@d6 对应
// _shared 的 die-face 对象常量 d1..d6。本域只掷骰；列×骰点查表
// apply-crt 在 12 章（12 的 RDDL 块另行实现），故不声明 result/roll 常量。
//
// 16.26 的 must-pre-retreat 与撤退判定用到的 ezoc-nonvedette：
//   RDDL 2.0（IPPC 2011）没有可被 state-action-constraints 引用的派生谓词
//   节点（interm-fluent 在选定动作后才求值），因此把这两个派生式在每个
//   使用点内联展开，公式与规则源 [派生] 块一致（见下方约束内的注释）。
//   ezoc-nonvedette 取“敌方非侦骑单位所在格及其相邻格”的保守解释，
//   即敌方单位所在格也不可作为撤退目的格。
//
// 阶段信号：phase-combat-start / phase-pre-retreat-end / phase-combat 是
// 状态流；control-begin-pre-retreat / control-end-pre-retreat /
// control-begin-combat / control-end-combat 是由控制层按契约 §8 / NOTICE §5.2
// 时机选用的控制动作（不是规则动作），在本 RDDL 模型内自包含地推进阶段。
//
// NOTICE §1.2 悬置（16.26/12.34 无法撤退的处置口径未定）：
//   本域按保守解释，无法撤退的 must-pre-retreat 侦骑由
//   pre-retreat-eliminate 置 eliminated（随后由 22 章处理等待回复栏）。
// NOTICE §1.12 悬置（18.16 唯一撤退格是否按完整 retreat-blocked 判定）：
//   本域按 10 章规则源的动作前置，只以相邻格且不在敌方非侦骑控制区判定。
// ============================================================

domain napoleon-combat-10 {

	requirements = {
		reward-deterministic
	};

	types {
		unit : object;
		hex : object;
		side : object;
		die-face : { @d1, @d2, @d3, @d4, @d5, @d6 };
	};

	pvariables {

		// ---------- 问题数据 / 控制层输入（非流） ----------
		side-of(unit, side) : { non-fluent, bool, default = false };
		enemy(side, side) : { non-fluent, bool, default = false };
		cavalry(unit) : { non-fluent, bool, default = false };
		artillery(unit) : { non-fluent, bool, default = false };
		vedette(unit) : { non-fluent, bool, default = false };
		vehicle(unit) : { non-fluent, bool, default = false };
		combat-unit(unit) : { non-fluent, bool, default = false };
		adjacent(hex, hex) : { non-fluent, bool, default = false };
		in-contact(unit, unit) : { non-fluent, bool, default = false };
		river-edge(hex, hex) : { non-fluent, bool, default = false };
		bridge-edge(hex, hex) : { non-fluent, bool, default = false };
		frozen-edge(hex, hex) : { non-fluent, bool, default = false };
		road-march(unit) : { non-fluent, bool, default = false };
		charged-unit(unit) : { non-fluent, bool, default = false };

		// ---------- 状态流 ----------
		at(unit, hex) : { state-fluent, bool, default = false };
		eliminated(unit) : { state-fluent, bool, default = false };
		pre-retreat-done(unit) : { state-fluent, bool, default = false };
		declared(unit, unit) : { state-fluent, bool, default = false };
		engaged(unit, unit) : { state-fluent, bool, default = false };
		resolved(unit, unit) : { state-fluent, bool, default = false };
		no-pursuit(unit) : { state-fluent, bool, default = false };
		die-roll : { state-fluent, die-face, default = @d1 };
		phase-combat : { state-fluent, bool, default = false };
		phase-combat-start : { state-fluent, bool, default = false };
		phase-pre-retreat-end : { state-fluent, bool, default = false };

		// ---------- 动作流（规则动作） ----------
		// 起源格 ?h / 中间格 ?mid 由 at 状态与相邻关系隐式给出；?to 是目的格
		pre-battle-retreat(unit, hex) : { action-fluent, bool, default = false };
		pre-battle-retreat-2(unit, hex) : { action-fluent, bool, default = false };
		pre-retreat-eliminate(unit) : { action-fluent, bool, default = false };
		declare-attack(unit, unit) : { action-fluent, bool, default = false };
		resolve-combat(unit, unit) : { action-fluent, bool, default = false };

		// ---------- 动作流（控制层阶段接口，不是规则动作） ----------
		control-begin-pre-retreat : { action-fluent, bool, default = false };
		control-end-pre-retreat : { action-fluent, bool, default = false };
		control-begin-combat : { action-fluent, bool, default = false };
		control-end-combat : { action-fluent, bool, default = false };
	};

	cpfs {

		// ---------- 单位位置与战前撤退 ----------
		at'(?u, ?h) =
			if ( pre-battle-retreat(?u, ?h) | pre-battle-retreat-2(?u, ?h) )
			then KronDelta(true)
			else if ( at(?u, ?h) ^
			          ( ( exists_{?to : hex} [ pre-battle-retreat(?u, ?to) ] ) |
			            ( exists_{?to : hex} [ pre-battle-retreat-2(?u, ?to) ] ) |
			            pre-retreat-eliminate(?u) ) )
			then KronDelta(false)
			else KronDelta(at(?u, ?h));

		eliminated'(?u) =
			if ( pre-retreat-eliminate(?u) )
			then KronDelta(true)
			else KronDelta(eliminated(?u));

		pre-retreat-done'(?u) =
			if ( ( exists_{?to : hex} [ pre-battle-retreat(?u, ?to) ] ) |
			     ( exists_{?to : hex} [ pre-battle-retreat-2(?u, ?to) ] ) |
			     pre-retreat-eliminate(?u) )
			then KronDelta(true)
			else KronDelta(pre-retreat-done(?u));

		// ---------- 划定战斗 ----------
		declared'(?a, ?d) =
			if ( declare-attack(?a, ?d) )
			then KronDelta(true)
			else KronDelta(declared(?a, ?d));

		engaged'(?a, ?d) =
			if ( declare-attack(?a, ?d) )
			then KronDelta(true)
			else KronDelta(engaged(?a, ?d));

		// 10.32：有桥可进攻但不能追击
		no-pursuit'(?a) =
			if ( ( exists_{?d : unit, ?ha : hex, ?hd : hex} [
			          declare-attack(?a, ?d) ^ at(?a, ?ha) ^ at(?d, ?hd) ^ bridge-edge(?ha, ?hd) ] ) )
			then KronDelta(true)
			else KronDelta(no-pursuit(?a));

		// ---------- 战斗结算：掷 D6 ----------
		resolved'(?a, ?d) =
			if ( resolve-combat(?a, ?d) )
			then KronDelta(true)
			else KronDelta(resolved(?a, ?d));

		// r10.4.1：六面等概率；die-roll 枚举对应 _shared 的 d1..d6
		die-roll' =
			if ( ( exists_{?a : unit, ?d : unit} [ resolve-combat(?a, ?d) ] ) )
			then Discrete(die-face,
			              @d1 : 1/6, @d2 : 1/6, @d3 : 1/6,
			              @d4 : 1/6, @d5 : 1/6, @d6 : 1/6)
			else KronDelta(die-roll);

		// ---------- 控制层阶段接口（NOTICE §5.2） ----------
		phase-combat-start' =
			if ( control-begin-pre-retreat )
			then KronDelta(true)
			else if ( control-end-pre-retreat )
			then KronDelta(false)
			else KronDelta(phase-combat-start);

		phase-pre-retreat-end' =
			if ( control-end-pre-retreat )
			then KronDelta(true)
			else if ( control-begin-pre-retreat | control-begin-combat )
			then KronDelta(false)
			else KronDelta(phase-pre-retreat-end);

		phase-combat' =
			if ( control-begin-combat )
			then KronDelta(true)
			else if ( control-begin-pre-retreat | control-end-combat )
			then KronDelta(false)
			else KronDelta(phase-combat);
	};

	state-action-constraints {

		// ---------- 控制层阶段接口的前置 ----------
		control-begin-pre-retreat => ~phase-combat-start;

		// 16.26：结束战前撤退步骤前，所有 must-pre-retreat 单位必须已退妥或已消灭。
		// 这里 MUST_U 是规则源 [派生] 块 must-pre-retreat 的内联展开：
		//   与敌相邻、且未与己方战斗单位（自己除外）同格的侦骑。
		control-end-pre-retreat =>
			phase-combat-start ^
			( forall_{?u : unit} [
				(
			exists_{?h : hex} [
				at(?u, ?h) ^ vedette(?u) ^
				( exists_{?e : unit} [
					( exists_{?he : hex} [
						at(?e, ?he) ^ adjacent(?h, ?he) ^
						( exists_{?s : side, ?se : side} [
							side-of(?u, ?s) ^ side-of(?e, ?se) ^ enemy(?s, ?se)
						] )
					] )
				] ) ^
				~(
					exists_{?c : unit} [
						at(?c, ?h) ^ combat-unit(?c) ^
						( exists_{?s : side} [ side-of(?u, ?s) ^ side-of(?c, ?s) ] )
					]
				)
			]
		) => ( pre-retreat-done(?u) | eliminated(?u) )
			] );

		control-begin-combat => phase-pre-retreat-end;
		control-end-combat => phase-combat;

		// 16.26 的 always 约束（PDDL3 always 的 RDDL 等价式）
		phase-pre-retreat-end =>
			( forall_{?u : unit} [
				(
			exists_{?h : hex} [
				at(?u, ?h) ^ vedette(?u) ^
				( exists_{?e : unit} [
					( exists_{?he : hex} [
						at(?e, ?he) ^ adjacent(?h, ?he) ^
						( exists_{?s : side, ?se : side} [
							side-of(?u, ?s) ^ side-of(?e, ?se) ^ enemy(?s, ?se)
						] )
					] )
				] ) ^
				~(
					exists_{?c : unit} [
						at(?c, ?h) ^ combat-unit(?c) ^
						( exists_{?s : side} [ side-of(?u, ?s) ^ side-of(?c, ?s) ] )
					]
				)
			]
		) => ( pre-retreat-done(?u) | eliminated(?u) )
			] );

		// ---------- r10.2 战前撤退（10.21） ----------
		// 骑兵/炮兵/侦骑可退 1 格；须在敌方（非侦骑）控制区中、未退过、
		// 目的格不在敌方非侦骑控制区。EZOC 是 ezoc-nonvedette 的内联展开。
		forall_{?u : unit, ?to : hex} [
			pre-battle-retreat(?u, ?to) =>
				phase-combat-start ^ ~pre-retreat-done(?u) ^
				exists_{?h : hex, ?s : side} [
					at(?u, ?h) ^ side-of(?u, ?s) ^ adjacent(?h, ?to) ^
					( cavalry(?u) | artillery(?u) | vedette(?u) ) ^
					(
			exists_{?e : unit} [
				~vedette(?e) ^
				( exists_{?se : side} [ side-of(?e, ?se) ^ enemy(?s, ?se) ] ) ^
				( at(?e, ?h) | ( exists_{?he : hex} [ at(?e, ?he) ^ adjacent(?h, ?he) ] ) )
			]
		) ^ ~(
			exists_{?e : unit} [
				~vedette(?e) ^
				( exists_{?se : side} [ side-of(?e, ?se) ^ enemy(?s, ?se) ] ) ^
				( at(?e, ?to) | ( exists_{?he : hex} [ at(?e, ?he) ^ adjacent(?to, ?he) ] ) )
			]
		)
				]
		];

		// 10.21/16.26：骑兵或侦骑可退 2 格；中间格与目的格都不能在敌方控制区。
		forall_{?u : unit, ?to : hex} [
			pre-battle-retreat-2(?u, ?to) =>
				phase-combat-start ^ ~pre-retreat-done(?u) ^
				exists_{?h : hex, ?s : side} [
					at(?u, ?h) ^ side-of(?u, ?s) ^
					( cavalry(?u) | vedette(?u) ) ^
					(
			exists_{?e : unit} [
				~vedette(?e) ^
				( exists_{?se : side} [ side-of(?e, ?se) ^ enemy(?s, ?se) ] ) ^
				( at(?e, ?h) | ( exists_{?he : hex} [ at(?e, ?he) ^ adjacent(?h, ?he) ] ) )
			]
		) ^
					( exists_{?mid : hex} [
						adjacent(?h, ?mid) ^ adjacent(?mid, ?to) ^
						~(
			exists_{?e : unit} [
				~vedette(?e) ^
				( exists_{?se : side} [ side-of(?e, ?se) ^ enemy(?s, ?se) ] ) ^
				( at(?e, ?mid) | ( exists_{?he : hex} [ at(?e, ?he) ^ adjacent(?mid, ?he) ] ) )
			]
		)
					] ) ^
					~(
			exists_{?e : unit} [
				~vedette(?e) ^
				( exists_{?se : side} [ side-of(?e, ?se) ^ enemy(?s, ?se) ] ) ^
				( at(?e, ?to) | ( exists_{?he : hex} [ at(?e, ?he) ^ adjacent(?to, ?he) ] ) )
			]
		)
				]
		];

		// 16.26/12.34：必须战前撤退且无相邻可退格的侦骑被消灭
		forall_{?u : unit} [
			pre-retreat-eliminate(?u) =>
				(
			exists_{?h : hex} [
				at(?u, ?h) ^ vedette(?u) ^
				( exists_{?e : unit} [
					( exists_{?he : hex} [
						at(?e, ?he) ^ adjacent(?h, ?he) ^
						( exists_{?s : side, ?se : side} [
							side-of(?u, ?s) ^ side-of(?e, ?se) ^ enemy(?s, ?se)
						] )
					] )
				] ) ^
				~(
					exists_{?c : unit} [
						at(?c, ?h) ^ combat-unit(?c) ^
						( exists_{?s : side} [ side-of(?u, ?s) ^ side-of(?c, ?s) ] )
					]
				)
			]
		) ^
				exists_{?h : hex, ?s : side} [
					at(?u, ?h) ^ side-of(?u, ?s) ^
					~( exists_{?to : hex} [
						adjacent(?h, ?to) ^ ~(
			exists_{?e : unit} [
				~vedette(?e) ^
				( exists_{?se : side} [ side-of(?e, ?se) ^ enemy(?s, ?se) ] ) ^
				( at(?e, ?to) | ( exists_{?he : hex} [ at(?e, ?he) ^ adjacent(?to, ?he) ] ) )
			]
		)
					] )
				]
		];

		// ---------- r10.3.1.1 划定战斗 ----------
		// r10.3.1.1 + 16.24（侦骑不能攻防）+ 18.13（车辆不能攻防）
		// + 10.32（无桥不能进攻未冻结河流对岸，冻结或有桥可进攻）。
		forall_{?a : unit, ?d : unit} [
			declare-attack(?a, ?d) =>
				phase-combat ^ in-contact(?a, ?d) ^
				~road-march(?a) ^ ~charged-unit(?a) ^
				~vedette(?a) ^ ~vedette(?d) ^
				~vehicle(?a) ^ ~vehicle(?d) ^
				~declared(?a, ?d) ^
				( exists_{?ha : hex, ?hd : hex} [
					at(?a, ?ha) ^ at(?d, ?hd) ^
					( ~river-edge(?ha, ?hd) | frozen-edge(?ha, ?hd) | bridge-edge(?ha, ?hd) )
				] )
		];

		// ---------- r10.4.1 战斗结算 ----------
		forall_{?a : unit, ?d : unit} [
			resolve-combat(?a, ?d) =>
				declared(?a, ?d) ^ engaged(?a, ?d) ^ ~resolved(?a, ?d)
		];
	};

	// 控制层进度 shaping reward（不是规则计分，规则计分在 12 章）：
	// 完成战前撤退步骤 +1；每次结算掷骰 +1；所有已宣告战斗已结算后
	// 关闭战斗阶段 +10。
	reward =
		  ( if ( control-end-pre-retreat ) then 1 else 0 )
		+ ( sum_{?a : unit, ?d : unit} [ if ( resolve-combat(?a, ?d) ) then 1 else 0 ] )
		+ ( if ( control-end-combat ^
		        ( forall_{?a : unit, ?d : unit} [ declared(?a, ?d) => resolved(?a, ?d) ] ) )
		    then 10 else 0 );
}

// ============================================================
// 试点想定：互不连通的训练场（仅用于验证，不是规则数据）
// ============================================================
non-fluents napoleon-combat-10-pilot-nf {

	domain = napoleon-combat-10;

	objects {
		unit : {
			red-cav, red-art, red-ved-b, red-ved-g,
			red-inf-c, red-inf-d, red-inf-e, red-inf-f,
			red-inf-h, red-inf-i, red-inf-j, red-inf-k,
			blue-inf-a, blue-inf-b, blue-inf-g,
			blue-inf-c, blue-inf-d, blue-inf-e, blue-inf-f,
			blue-inf-h, blue-inf-j, blue-inf-k,
			blue-ved-h, blue-veh-i
		};
		hex : {
			a1, a2, a3, a4,
			b1, b2,
			g1, g2, g3,
			c1, c2,
			d1, d2,
			e1, e2,
			f1, f2,
			h1, h2,
			i1, i2,
			j1, j2,
			k1, k2
		};
		side : { red, blue };
	};

	non-fluents {

		// 双方阵营
		side-of(red-cav, red);
		side-of(red-art, red);
		side-of(red-ved-b, red);
		side-of(red-ved-g, red);
		side-of(red-inf-c, red);
		side-of(red-inf-d, red);
		side-of(red-inf-e, red);
		side-of(red-inf-f, red);
		side-of(red-inf-h, red);
		side-of(red-inf-i, red);
		side-of(red-inf-j, red);
		side-of(red-inf-k, red);
		side-of(blue-inf-a, blue);
		side-of(blue-inf-b, blue);
		side-of(blue-inf-g, blue);
		side-of(blue-inf-c, blue);
		side-of(blue-inf-d, blue);
		side-of(blue-inf-e, blue);
		side-of(blue-inf-f, blue);
		side-of(blue-inf-h, blue);
		side-of(blue-inf-j, blue);
		side-of(blue-inf-k, blue);
		side-of(blue-ved-h, blue);
		side-of(blue-veh-i, blue);
		enemy(red, blue);
		enemy(blue, red);

		// 兵种/单位类型（combat-unit = 步兵/骑兵/炮兵；侦骑与车辆不是）
		cavalry(red-cav);
		artillery(red-art);
		vedette(red-ved-b);
		vedette(red-ved-g);
		vedette(blue-ved-h);
		vehicle(blue-veh-i);
		combat-unit(red-cav);
		combat-unit(red-art);
		combat-unit(red-inf-c);
		combat-unit(red-inf-d);
		combat-unit(red-inf-e);
		combat-unit(red-inf-f);
		combat-unit(red-inf-h);
		combat-unit(red-inf-i);
		combat-unit(red-inf-j);
		combat-unit(red-inf-k);
		combat-unit(blue-inf-a);
		combat-unit(blue-inf-b);
		combat-unit(blue-inf-g);
		combat-unit(blue-inf-c);
		combat-unit(blue-inf-d);
		combat-unit(blue-inf-e);
		combat-unit(blue-inf-f);
		combat-unit(blue-inf-h);
		combat-unit(blue-inf-j);
		combat-unit(blue-inf-k);

		// 相邻关系（对称）
		adjacent(a1, a2);
		adjacent(a2, a1);
		adjacent(a2, a3);
		adjacent(a3, a2);
		adjacent(a3, a4);
		adjacent(a4, a3);
		adjacent(b1, b2);
		adjacent(b2, b1);
		adjacent(g1, g2);
		adjacent(g2, g1);
		adjacent(g2, g3);
		adjacent(g3, g2);
		adjacent(c1, c2);
		adjacent(c2, c1);
		adjacent(d1, d2);
		adjacent(d2, d1);
		adjacent(e1, e2);
		adjacent(e2, e1);
		adjacent(f1, f2);
		adjacent(f2, f1);
		adjacent(h1, h2);
		adjacent(h2, h1);
		adjacent(i1, i2);
		adjacent(i2, i1);
		adjacent(j1, j2);
		adjacent(j2, j1);
		adjacent(k1, k2);
		adjacent(k2, k1);

		// 接触关系（可宣告攻击的单位对）
		in-contact(red-inf-c, blue-inf-c);
		in-contact(blue-inf-c, red-inf-c);
		in-contact(red-inf-d, blue-inf-d);
		in-contact(blue-inf-d, red-inf-d);
		in-contact(red-inf-e, blue-inf-e);
		in-contact(blue-inf-e, red-inf-e);
		in-contact(red-inf-f, blue-inf-f);
		in-contact(blue-inf-f, red-inf-f);
		in-contact(red-inf-h, blue-ved-h);
		in-contact(blue-ved-h, red-inf-h);
		in-contact(red-inf-i, blue-veh-i);
		in-contact(blue-veh-i, red-inf-i);
		in-contact(red-inf-j, blue-inf-j);
		in-contact(blue-inf-j, red-inf-j);
		in-contact(red-inf-k, blue-inf-k);
		in-contact(blue-inf-k, red-inf-k);

		// 河流/桥/冻结：d 对有桥，e 对无桥未冻结，f 对冻结
		river-edge(d1, d2);
		river-edge(d2, d1);
		bridge-edge(d1, d2);
		bridge-edge(d2, d1);
		river-edge(e1, e2);
		river-edge(e2, e1);
		river-edge(f1, f2);
		river-edge(f2, f1);
		frozen-edge(f1, f2);
		frozen-edge(f2, f1);

		// 10.3.1.1 的限制状态：道路行军与冲锋中的单位不能宣告进攻
		road-march(red-inf-j);
		charged-unit(red-inf-k);
	};
}

instance napoleon-combat-10-pilot {

	domain = napoleon-combat-10;
	non-fluents = napoleon-combat-10-pilot-nf;

	init-state {
		// 战前撤退测试：a 线（蓝军在 a1，红军骑兵/炮兵在 a2）
		at(red-cav, a2);
		at(red-art, a2);
		at(blue-inf-a, a1);

		// 16.26：无路可退的红侦骑（b1-b2 死口袋）
		at(red-ved-b, b2);
		at(blue-inf-b, b1);

		// 16.26：可退的侦骑（g2 与蓝军 g1 相邻，可退到 g3）
		at(red-ved-g, g2);
		at(blue-inf-g, g1);

		// 普通接触
		at(red-inf-c, c1);
		at(blue-inf-c, c2);
		// 有桥河流
		at(red-inf-d, d1);
		at(blue-inf-d, d2);
		// 无桥未冻结河流
		at(red-inf-e, e1);
		at(blue-inf-e, e2);
		// 冻结河流
		at(red-inf-f, f1);
		at(blue-inf-f, f2);
		// 侦骑不能被攻击（蓝侦骑与己方步兵 h2 同格，故不必战前撤退）
		at(red-inf-h, h1);
		at(blue-inf-h, h2);
		at(blue-ved-h, h2);
		// 车辆不能被攻击
		at(red-inf-i, i1);
		at(blue-veh-i, i2);
		// 道路行军不能进攻
		at(red-inf-j, j1);
		at(blue-inf-j, j2);
		// 已冲锋单位不能进攻
		at(red-inf-k, k1);
		at(blue-inf-k, k2);

		// 想定从战前撤退步骤开始
		phase-combat-start;
		phase-combat = false;
		phase-pre-retreat-end = false;
		die-roll = @d1;
	};

	max-nondef-actions = 1;
	horizon = 40;
	discount = 1.0;
}
