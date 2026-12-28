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
# 7-movement 多方言规则源

;; 【规则】7-movement 领域声明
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
    (card-mp-active ?s - side)
    (cavalry ?u - unit)
    (leader-blocked ?u - unit ?h - hex)
    (must-stop ?u - unit)
    (vehicle-blocked ?u - unit ?h - hex)
    (vehicle-move-blocked ?u - unit ?to - hex)
    (vehicle-terrain-blocked ?u - unit ?from - hex ?to - hex)
    (adjacent ?h1 ?h2 - hex)
    (at ?u - unit ?h - hex)
    (enemy-occupied ?h - hex)
    (leader ?u - unit)
    (light-cavalry ?u - unit)
    (march-order ?u - unit)
    (march-step-allowed ?u - unit ?from - hex ?to - hex)
    (may-move ?u - unit)
    (night)
    (night-move-allowed ?u - unit)
    (moved ?u - unit)
    (phase-move)
    (road-edge ?h1 ?h2 - hex)
    (road-march ?u - unit)
    (side-of ?u - unit ?s - side)
    (stacked__movement ?u - unit)
    (trail-edge ?h1 ?h2 - hex)
    (phase-move-start)
    (vedette ?u - unit)
    (infantry ?u - unit)
      (may-enter ?u - unit ?from - hex ?to - hex)
)

;; 【规则】7-movement 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：数值声明：本章使用的数值函数。
(:functions
    (side-cav-mp ?s - side)
    (side-inf-mp ?s - side)
    (march-speed ?u - unit)
    (mp ?u - unit)
    (terrain-cost ?u - unit ?h - hex)
    (printed-mp ?u - unit)
  )

;; 【规则】7-movement action — may-move（由 6.2 派生）作为前置。 / 7.2：阶段开始时移动力重置为印刷值、moved 清零（未用移动力作废）
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：may-move（由 6.2 派生）作为前置。7.2：阶段开始时移动力重置为印刷值、moved 清零（未用移动力作废）
(:action begin-move-phase
    :parameters ()
    :precondition (phase-move-start)
    :effect (and
      (not (phase-move-start))
      (forall (?u - unit) (assign (mp ?u) (printed-mp ?u)))
      ; 24.4/24.41：卡牌移动力覆盖印刷值；将领、侦骑、乘骑侦察兵除外；
      ; 轻骑兵在卡牌骑兵移动力上再 +1；夜间由 20.41 的夜间移动力接管。
      (forall (?u - unit ?s - side)
        (when (and (card-mp-active ?s) (side-of ?u ?s) (active ?s)
                   (not (night)) (not (leader ?u)) (not (vedette ?u))
                   (infantry ?u))
          (assign (mp ?u) (side-inf-mp ?s))))
      (forall (?u - unit ?s - side)
        (when (and (card-mp-active ?s) (side-of ?u ?s) (active ?s)
                   (not (night)) (not (leader ?u)) (not (vedette ?u))
                   (cavalry ?u) (light-cavalry ?u))
          (assign (mp ?u) (+ (side-cav-mp ?s) 1))))
      (forall (?u - unit ?s - side)
        (when (and (card-mp-active ?s) (side-of ?u ?s) (active ?s)
                   (not (night)) (not (leader ?u)) (not (vedette ?u))
                   (cavalry ?u) (not (light-cavalry ?u)))
          (assign (mp ?u) (side-cav-mp ?s))))
      ; 20.22：行军命令下按最慢单位速度；问题数据给出每单位/部队的行军速度
      (forall (?u - unit)
        (when (march-order ?u)
          (assign (mp ?u) (march-speed ?u))))
      (forall (?u - unit) (not (moved ?u)))
    )
  )

;; 【规则】7-movement action — 规则 r7.1.1
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：7.1.1 单格移动：单位消耗移动力进入相邻非道路/小径格。
(:action move-one-hex
    :parameters (?u - unit ?from ?to - hex)
    :precondition (and
      (phase-move)
      (at ?u ?from)
      (not (must-stop ?u))
      (not (leader-blocked ?u ?to))
      (not (vehicle-blocked ?u ?to))
      (not (vehicle-move-blocked ?u ?to))
      (not (vehicle-terrain-blocked ?u ?from ?to))
      (adjacent ?from ?to)
      (may-move ?u)
      (night-move-allowed ?u)
      (march-step-allowed ?u ?from ?to)
      (not (enemy-occupied ?to))
      (not (road-edge ?from ?to))        ; 道路格走 move-road-*（7.52）
      (not (trail-edge ?from ?to))
      (>= (mp ?u) (terrain-cost ?u ?to))
    )
    :effect (and
      (not (at ?u ?from))
      (at ?u ?to)
      (decrease (mp ?u) (terrain-cost ?u ?to))
      (moved ?u)
    )
  )

;; 【规则】7-movement action — ---------- 7.52：非道路行军单位沿道路/小径，每格 1 ---------- / 规则 r7.1.1
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：7.52：非道路行军单位沿道路/小径，每格 1
(:action move-road-normal
    :parameters (?u - unit ?from ?to - hex)
    :precondition (and
      (phase-move)
      (at ?u ?from)
      (not (must-stop ?u))
      (not (leader-blocked ?u ?to))
      (not (vehicle-blocked ?u ?to))
      (not (vehicle-move-blocked ?u ?to))
      (not (vehicle-terrain-blocked ?u ?from ?to))
      (adjacent ?from ?to)
      (or (road-edge ?from ?to) (trail-edge ?from ?to))
      (not (road-march ?u))
      (may-move ?u)
      (night-move-allowed ?u)
      (march-step-allowed ?u ?from ?to)
      (not (enemy-occupied ?to))
      (>= (mp ?u) 1)
    )
    :effect (and
      (not (at ?u ?from))
      (at ?u ?to)
      (decrease (mp ?u) 1)
      (moved ?u)
    )
  )

;; 【规则】7-movement action — ---------- 7.52：道路行军单位沿道路，每格 0.5 ---------- / 规则 r7.1.1
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：7.52：道路行军单位沿道路，每格 0.5
(:action move-road-march
    :parameters (?u - unit ?from ?to - hex)
    :precondition (and
      (phase-move)
      (at ?u ?from)
      (not (must-stop ?u))
      (not (leader-blocked ?u ?to))
      (not (vehicle-blocked ?u ?to))
      (not (vehicle-move-blocked ?u ?to))
      (not (vehicle-terrain-blocked ?u ?from ?to))
      (adjacent ?from ?to)
      (road-edge ?from ?to)
      (road-march ?u)
      (may-move ?u)
      (night-move-allowed ?u)
      (march-step-allowed ?u ?from ?to)
      (not (enemy-occupied ?to))
      (not (stacked__movement ?u))                 ; 7.53：不能堆叠或作为堆叠移动
      (not (exists (?v - unit)           ; 7.53：不能穿过其他道路行军单位
             (and (at ?v ?to) (road-march ?v))))
      (>= (mp ?u) 0.5)
    )
    :effect (and
      (not (at ?u ?from))
      (at ?u ?to)
      (decrease (mp ?u) 0.5)
      (moved ?u)
    )
  )

;; 【规则】7-movement action — ---------- 7.3：最小移动（第一个格代价 > 移动力） ---------- / 规则 r7.1.1
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：7.3：最小移动（第一个格代价 > 移动力）
(:action move-minimum
    :parameters (?u - unit ?from ?to - hex)
    :precondition (and
      (phase-move)
      (at ?u ?from)
      (not (must-stop ?u))
      (not (leader-blocked ?u ?to))
      (not (vehicle-blocked ?u ?to))
      (not (vehicle-move-blocked ?u ?to))
      (not (vehicle-terrain-blocked ?u ?from ?to))
      (adjacent ?from ?to)
      (may-move ?u)
      (night-move-allowed ?u)
      (march-step-allowed ?u ?from ?to)
      (not (enemy-occupied ?to))
      (not (moved ?u))                   ; 必须是本阶段的第一次移动
      (> (terrain-cost ?u ?to) (mp ?u))
    )
    :effect (and
      (not (at ?u ?from))
      (at ?u ?to)
      (assign (mp ?u) 0)
      (moved ?u)
    )
  )

;; 【规则】7-movement action — ---------- r7.5.1.1：宣告道路行军（7.5.1） ---------- / 规则 r7.5.1.1
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 规则主干：r7.5.1.1：宣告道路行军（7.5.1）
(:action declare-road-march
    :parameters (?u - unit ?h - hex)
    :precondition (and
      (phase-move)
      (at ?u ?h)
      (may-move ?u)
      (not (road-march ?u))
      (not (leader ?u))                  ; 7.57：将领与侦骑无需标记
      (not (vedette ?u))
      (exists (?h2 - hex) (road-edge ?h ?h2))
    )
    :effect (and (road-march ?u))
  )

;; 【规则】7-movement action — ---------- r7.5.6.1：结束道路行军（7.5.6，花 1 MP） ---------- / 规则 r7.5.6.1
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：r7.5.6.1：结束道路行军（7.5.6，花 1 MP）
(:action end-road-march
    :parameters (?u - unit)
    :precondition (and
      (phase-move)
      (road-march ?u)
      (>= (mp ?u) 1)
    )
    :effect (and
      (not (road-march ?u))
      (decrease (mp ?u) 1)
    )
  )

;; 【规则】7-movement 认知层 — 移动/道路行军状态的公开与可观察性
;; 【方言】[认知] E-PDDL
;; 【代码】
;; 规则主干：移动/道路行军状态的公开与可观察性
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
;   - road-march / moved / march-step-allowed 等移动状态是双方可见的；
;     本块用 sensing 观察可走的一步、用 announcement 公开宣告进入道路行军。
;   - 7.53/7.55 的道路行军堆叠/纵队限制需要动态堆叠集合（NOTICE §2.2 标记）。
;   - 7.6 桥梁/浮桥的边相关通行代价需要按边与单位类型选择，数值条件效果难以表达
;     （NOTICE §2.4 标记）。
; 悬置: 本章无新增自然语言歧义。
;; 【不可落域】7.53 :: 道路行军的堆叠/纵队限制需要动态堆叠集合与基数，E-PDDL 固定对象模型无法表达 :: NOTICE 2.2
;; 【不可落域】7.55 :: 道路行军的纵队限制需要对同格/同路单位做动态集合判定，E-PDDL 无法聚合 :: NOTICE 2.2
;; 【不可落域】7.6 :: 桥梁/浮桥的通行代价随边、单位类型与是否道路行军而变，PDDL 数值效果缺少通用条件选择，E-PDDL 不能精确表达 :: NOTICE 2.4
(:action announce-road-march
  :act_type announcement
  :parameters (?i - agent ?u - unit)
  :precondition (and
    (road-march ?u)
    ([?i] (road-march ?u)))
  :effect (road-march ?u)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action sense-move-option
  :act_type sensing
  :parameters (?i - agent ?u - unit ?from ?to - hex)
  :precondition (and
    (phase-move)
    (at ?u ?from)
    ([?i] (phase-move)))
  :effect (march-step-allowed ?u ?from ?to)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
; ============================================================

;; 【规则】r7.1.1 一格移动与 r7.5.1.1 宣告道路行军（红蓝双方 agent 版）
;; 【方言】[多智] MA-PDDL
;; 【代码】
;; 规则主干：r7.1.1 一格移动与 r7.5.1.1 宣告道路行军（红蓝双方 agent 版）
; MA-PDDL 确定性档（含 :numeric-fluents）。[数值] move-one-hex / [经典] declare-road-march
; 为 agent-neutral 共享动作；下面给出红/蓝双方 agent 版。
; NOTICE §1.4 悬置：20.22 最短路径/最慢速度/通行性沿用问题数据与保守解释。
(:agents red blue)

(:action move-one-hex-red
  :agent red
  :parameters (?u - unit ?from ?to - hex)
  :precondition (and
    (phase-move)
    (at ?u ?from)
    (not (must-stop ?u))
    (not (leader-blocked ?u ?to))
    (not (vehicle-blocked ?u ?to))
    (not (vehicle-move-blocked ?u ?to))
    (not (vehicle-terrain-blocked ?u ?from ?to))
    (adjacent ?from ?to)
    (may-move ?u)
    (night-move-allowed ?u)
    (march-step-allowed ?u ?from ?to)
    (not (enemy-occupied ?to))
    (not (road-edge ?from ?to))
    (not (trail-edge ?from ?to))
    (>= (mp ?u) (terrain-cost ?u ?to))
  )
  :effect (and
    (not (at ?u ?from))
    (at ?u ?to)
    (decrease (mp ?u) (terrain-cost ?u ?to))
    (moved ?u)
  )
)

(:action move-one-hex-blue
  :agent blue
  :parameters (?u - unit ?from ?to - hex)
  :precondition (and
    (phase-move)
    (at ?u ?from)
    (not (must-stop ?u))
    (not (leader-blocked ?u ?to))
    (not (vehicle-blocked ?u ?to))
    (not (vehicle-move-blocked ?u ?to))
    (not (vehicle-terrain-blocked ?u ?from ?to))
    (adjacent ?from ?to)
    (may-move ?u)
    (night-move-allowed ?u)
    (march-step-allowed ?u ?from ?to)
    (not (enemy-occupied ?to))
    (not (road-edge ?from ?to))
    (not (trail-edge ?from ?to))
    (>= (mp ?u) (terrain-cost ?u ?to))
  )
  :effect (and
    (not (at ?u ?from))
    (at ?u ?to)
    (decrease (mp ?u) (terrain-cost ?u ?to))
    (moved ?u)
  )
)

(:action declare-road-march-red
  :agent red
  :parameters (?u - unit ?h - hex)
  :precondition (and
    (phase-move)
    (at ?u ?h)
    (may-move ?u)
    (not (road-march ?u))
    (not (leader ?u))
    (not (vedette ?u))
    (exists (?h2 - hex) (road-edge ?h ?h2))
  )
  :effect (and (road-march ?u))
)

(:action declare-road-march-blue
  :agent blue
  :parameters (?u - unit ?h - hex)
  :precondition (and
    (phase-move)
    (at ?u ?h)
    (may-move ?u)
    (not (road-march ?u))
    (not (leader ?u))
    (not (vedette ?u))
    (exists (?h2 - hex) (road-edge ?h ?h2))
  )
  :effect (and (road-march ?u))
)

;; 【不可落域】7.53 :: 道路行军的堆叠/纵队限制需要动态堆叠身份，MA-PDDL 无一等堆叠对象 :: NOTICE 2.2
;; 【不可落域】7.6 :: 桥梁/浮桥的通行代价是条件化/边相关数值代价，MA-PDDL 数值效果只能按动作变体或问题数据近似 :: NOTICE 2.4

;; 【规则】7.3/7.5 移动准入：may-enter 合并 4 的控制区限制、车辆堆叠/地形限制与敌方占据格，均在移动动作前由派生重新求值。
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：7.3/7.5 移动准入：may-enter 合并 4 的控制区限制、车辆堆叠/地形限制与敌方占据格，均在移动动作前由派生重新求值。
(:derived (may-enter ?u - unit ?from - hex ?to - hex)
    (and
      (adjacent ?from ?to)
      (not (leader-blocked ?u ?to))
      (not (vehicle-blocked ?u ?to))
      (not (vehicle-move-blocked ?u ?to))
      (not (vehicle-terrain-blocked ?u ?from ?to))
      (not (enemy-occupied ?to))))

;; 【规则】7.57 将领与侦骑不进入道路行军状态；7.5 道路行军标记只在 7 的宣告/结束动作中维护。
;; 【方言】[约束] PDDL3
;; 【代码】
;; 规则主干：7.57 将领与侦骑不进入道路行军状态；7.5 道路行军标记只在 7 的宣告/结束动作中维护。
(:constraints
  (and
    (always (forall (?u - unit)
      (imply (road-march ?u) (not (leader ?u)))))
    (always (forall (?u - unit)
      (imply (road-march ?u) (not (vedette ?u)))))))

;; 【规则】7-movement：本章没有固有随机分支；PPDDL 档要求概率效果，这里把控制层在移动阶段掷的 D6 骰面登记为唯一随机源（NOTICE §5.3），不改变移动力与地形代价的确定性计算。
;; 【方言】[随机] PPDDL
;; 【代码】
;; 规则主干：7-movement：本章没有固有随机分支；PPDDL 档要求概率效果，这里把控制层在移动阶段掷的 D6 骰面登记为唯一随机源（NOTICE §5.3），不改变移动力与地形代价的确定性计算。
(:action roll-movement-die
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

;; 【规则】7.3 最小移动（第一个格代价 > 移动力仍可进 1 格）：PDDL+ 把这次移动建模为 1 时间单位的 durative-action，结束时落位并把移动力清零。
;; 【方言】[连续] PDDL+
;; 【代码】
;; 规则主干：7.3 最小移动（第一个格代价 > 移动力仍可进 1 格）：PDDL+ 把这次移动建模为 1 时间单位的 durative-action，结束时落位并把移动力清零。
(:durative-action timed-move-minimum
    :parameters (?u - unit ?from ?to - hex)
    :duration (= ?duration 1)
    :condition (and
      (at start (phase-move))
      (at start (at ?u ?from))
      (at start (not (must-stop ?u)))
      (at start (not (leader-blocked ?u ?to)))
      (at start (not (vehicle-blocked ?u ?to)))
      (at start (not (vehicle-move-blocked ?u ?to)))
      (at start (not (vehicle-terrain-blocked ?u ?from ?to)))
      (at start (adjacent ?from ?to))
      (at start (may-move ?u))
      (at start (night-move-allowed ?u))
      (at start (march-step-allowed ?u ?from ?to))
      (at start (not (enemy-occupied ?to)))
      (at start (not (moved ?u)))
      (at start (> (terrain-cost ?u ?to) (mp ?u)))
      (over all (phase-move))
      (over all (at ?u ?from)))
    :effect (and
      (at end (not (at ?u ?from)))
      (at end (at ?u ?to))
      (at end (assign (mp ?u) 0))
      (at end (moved ?u)))
  )

;; 【规则】7-movement 行动层 HTN（HDDL 1.0）：移动阶段重置、单格移动、道路移动、最小移动、道路行军
;; 【方言】[HDDL] 层次任务
;; 【代码】
;; 规则主干：7-movement 行动层 HTN（HDDL 1.0）：移动阶段重置、单格移动、道路移动、最小移动、道路行军
; ------------------------------------------------------------
; 7-movement — HDDL 1.0（:typing :hierarchy :negative-preconditions）
; 输入谓词（问题数据/控制层预计算）：may-move、can-move-one、can-road-move、
;   can-road-march-step、can-minimum-move、can-declare-road-march、can-end-road-march、
;   enemy-occupied、road-edge、trail-edge。
; HDDL 不含数值：MP 与地形代价由控制层按 7.1/7.2/7.52/7.3 预计算成上述许可谓词。
; ------------------------------------------------------------
(define (domain napoleon-movement-hddl)
  (:requirements :typing :hierarchy :negative-preconditions)
  (:types
    hex - object
    unit - object
    infantry cavalry leader officer vedette vehicle - unit
  )
  (:predicates
    (phase-move-start)
    (phase-move)
    (at ?u - unit ?h - hex)
    (adjacent ?h1 ?h2 - hex)
    (road-edge ?h1 ?h2 - hex)
    (trail-edge ?h1 ?h2 - hex)
    (enemy-occupied ?h - hex)
    (road-march ?u - unit)
    (moved ?u - unit)
    (may-move ?u - unit)
    (leader ?u - unit)
    (vedette ?u - unit)
    (can-move-one ?u - unit ?from - hex ?to - hex)
    (can-road-move ?u - unit ?from - hex ?to - hex)
    (can-road-march-step ?u - unit ?from - hex ?to - hex)
    (can-minimum-move ?u - unit ?from - hex ?to - hex)
    (can-declare-road-march ?u - unit ?h - hex)
    (can-end-road-march ?u - unit)
    (mp-reset ?u - unit)
    (mp-exhausted ?u - unit)
  )
  ;; 【不可落域】7.53 :: 无一等堆叠对象与动态集合计数，道路行军堆叠/纵队限制由控制层预计算成许可谓词 :: NOTICE 2.2
  (:tasks
    (movement-reset ?u - unit)
    (move-one ?u - unit ?from ?to - hex)
    (road-move ?u - unit ?from ?to - hex)
    (minimum-move ?u - unit ?from ?to - hex)
    (declare-road-march-task ?u - unit ?h - hex)
    (end-road-march-task ?u - unit)
    (movement-phase ?u - unit ?from ?to - hex)
  )
  (:action begin-move-phase-unit
    :parameters (?u - unit)
    :precondition (and (phase-move-start))
    :effect (and (not (moved ?u)) (mp-reset ?u))
  )
  (:action move-one-hex
    :parameters (?u - unit ?from ?to - hex)
    :precondition (and
      (phase-move)
      (at ?u ?from)
      (adjacent ?from ?to)
      (may-move ?u)
      (can-move-one ?u ?from ?to)
      (not (enemy-occupied ?to))
    )
    :effect (and (not (at ?u ?from)) (at ?u ?to) (moved ?u))
  )
  (:action move-road-normal
    :parameters (?u - unit ?from ?to - hex)
    :precondition (and
      (phase-move)
      (at ?u ?from)
      (adjacent ?from ?to)
      (may-move ?u)
      (can-road-move ?u ?from ?to)
      (not (road-march ?u))
      (not (enemy-occupied ?to))
    )
    :effect (and (not (at ?u ?from)) (at ?u ?to) (moved ?u))
  )
  (:action move-road-march
    :parameters (?u - unit ?from ?to - hex)
    :precondition (and
      (phase-move)
      (at ?u ?from)
      (adjacent ?from ?to)
      (road-march ?u)
      (can-road-march-step ?u ?from ?to)
      (not (enemy-occupied ?to))
    )
    :effect (and (not (at ?u ?from)) (at ?u ?to) (moved ?u))
  )
  (:action move-minimum
    :parameters (?u - unit ?from ?to - hex)
    :precondition (and
      (phase-move)
      (at ?u ?from)
      (adjacent ?from ?to)
      (may-move ?u)
      (not (moved ?u))
      (can-minimum-move ?u ?from ?to)
      (not (enemy-occupied ?to))
    )
    :effect (and (not (at ?u ?from)) (at ?u ?to) (moved ?u) (mp-exhausted ?u))
  )
  (:action declare-road-march
    :parameters (?u - unit ?h - hex)
    :precondition (and
      (phase-move)
      (at ?u ?h)
      (may-move ?u)
      (not (road-march ?u))
      (not (leader ?u))
      (not (vedette ?u))
      (can-declare-road-march ?u ?h)
    )
    :effect (road-march ?u)
  )
  (:action end-road-march
    :parameters (?u - unit)
    :precondition (and
      (phase-move)
      (road-march ?u)
      (can-end-road-march ?u)
    )
    :effect (not (road-march ?u))
  )
  (:method m-movement-reset
    :parameters (?u - unit)
    :task (movement-reset ?u)
    :precondition (and (phase-move-start))
    :ordered-subtasks (and (t1 (begin-move-phase-unit ?u)))
  )
  (:method m-move-one
    :parameters (?u - unit ?from ?to - hex)
    :task (move-one ?u ?from ?to)
    :precondition (and
      (phase-move)
      (at ?u ?from)
      (adjacent ?from ?to)
      (may-move ?u)
      (can-move-one ?u ?from ?to)
    )
    :ordered-subtasks (and (t1 (move-one-hex ?u ?from ?to)))
  )
  (:method m-road-move-normal
    :parameters (?u - unit ?from ?to - hex)
    :task (road-move ?u ?from ?to)
    :precondition (and
      (phase-move)
      (at ?u ?from)
      (adjacent ?from ?to)
      (may-move ?u)
      (can-road-move ?u ?from ?to)
      (not (road-march ?u))
    )
    :ordered-subtasks (and (t1 (move-road-normal ?u ?from ?to)))
  )
  (:method m-road-move-march
    :parameters (?u - unit ?from ?to - hex)
    :task (road-move ?u ?from ?to)
    :precondition (and
      (phase-move)
      (at ?u ?from)
      (adjacent ?from ?to)
      (road-march ?u)
      (can-road-march-step ?u ?from ?to)
    )
    :ordered-subtasks (and (t1 (move-road-march ?u ?from ?to)))
  )
  (:method m-minimum-move
    :parameters (?u - unit ?from ?to - hex)
    :task (minimum-move ?u ?from ?to)
    :precondition (and
      (phase-move)
      (at ?u ?from)
      (adjacent ?from ?to)
      (may-move ?u)
      (not (moved ?u))
      (can-minimum-move ?u ?from ?to)
    )
    :ordered-subtasks (and (t1 (move-minimum ?u ?from ?to)))
  )
  (:method m-declare-road-march
    :parameters (?u - unit ?h - hex)
    :task (declare-road-march-task ?u ?h)
    :precondition (and
      (phase-move)
      (at ?u ?h)
      (may-move ?u)
      (not (road-march ?u))
      (not (leader ?u))
      (not (vedette ?u))
      (can-declare-road-march ?u ?h)
    )
    :ordered-subtasks (and (t1 (declare-road-march ?u ?h)))
  )
  (:method m-end-road-march
    :parameters (?u - unit)
    :task (end-road-march-task ?u)
    :precondition (and (phase-move) (road-march ?u) (can-end-road-march ?u))
    :ordered-subtasks (and (t1 (end-road-march ?u)))
  )
  (:method m-movement-phase
    :parameters (?u - unit ?from ?to - hex)
    :task (movement-phase ?u ?from ?to)
    :precondition (and
      (phase-move)
      (at ?u ?from)
      (adjacent ?from ?to)
      (may-move ?u)
      (can-move-one ?u ?from ?to)
    )
    :ordered-subtasks (and (t1 (move-one ?u ?from ?to)))
  )
)

;; 【规则】7-movement — RDDL 2.0（IPPC 2011）自包含模型：移动力/移动/道路行军/最小移动（7.1-7.6）
;; 【方言】[随机] RDDL
;; 【代码】
// 规则主干：RDDL 2.0（IPPC 2011）自包含模型：移动力/移动/道路行军/最小移动（7.1-7.6）
// 7-movement — RDDL 2.0 (IPPC 2011) self-contained model
// source: domain/chapter/7-movement.rules.md
// 7.2 begin-move-phase resets mp to printed-mp and clears moved.  r7.1.1
// move-one-hex: adjacent, non-road move, mp >= terrain-cost.  7.52
// move-road-normal (road/trail, 1 MP), move-road-march (road-march state,
// 0.5 MP, no stacking / no road-march unit at the destination).
// 7.3 move-minimum: first move of the phase when cost > mp, ends with mp = 0.
// r7.5.1.1 declare-road-march (not leader/vedette, needs a road edge);
// r7.5.6.1 end-road-march costs 1 MP.
// may-move, must-stop, night-move-allowed, leader/vehicle-blocked,
// enemy-occupied and march-step-forbidden are problem data (chapters 4/6/20
// and the control layer provide them; NOTICE §5.1).  terrain-cost / printed-mp
// are numeric data (7.6 conditional costs are data-driven, not a ceiling here).
// NOTICE §1.x: no natural-language issue is decided by this block.
domain movement-7 {
	requirements = { reward-deterministic };

	types {
		unit : object;
		hex : object;
		die-face : { @d1, @d2, @d3, @d4, @d5, @d6 };
	};

	pvariables {
		adjacent(hex, hex) : { non-fluent, bool, default = false };
		road-edge(hex, hex) : { non-fluent, bool, default = false };
		trail-edge(hex, hex) : { non-fluent, bool, default = false };
		terrain-cost(unit, hex) : { non-fluent, real, default = 1.0 };
		printed-mp(unit) : { non-fluent, real, default = 0.0 };
		must-stop(unit) : { non-fluent, bool, default = false };
		leader-blocked(unit, hex) : { non-fluent, bool, default = false };
		vehicle-blocked(unit, hex) : { non-fluent, bool, default = false };
		enemy-occupied(hex) : { non-fluent, bool, default = false };
		may-move(unit) : { non-fluent, bool, default = false };
		night-move-allowed(unit) : { non-fluent, bool, default = false };
		march-step-forbidden(unit, hex, hex) : { non-fluent, bool, default = false };
		leader(unit) : { non-fluent, bool, default = false };
		vedette(unit) : { non-fluent, bool, default = false };
		light-cavalry(unit) : { non-fluent, bool, default = false };
		cavalry(unit) : { non-fluent, bool, default = false };
		infantry(unit) : { non-fluent, bool, default = false };
		stacked-move(unit) : { non-fluent, bool, default = false };

		at(unit, hex) : { state-fluent, bool, default = false };
		mp(unit) : { state-fluent, real, default = 0.0 };
		moved(unit) : { state-fluent, bool, default = false };
		road-march(unit) : { state-fluent, bool, default = false };
		phase-move : { state-fluent, bool, default = false };
		phase-move-start : { state-fluent, bool, default = false };
		die-roll : { state-fluent, die-face, default = @d1 };

		begin-move-phase : { action-fluent, bool, default = false };
		control-end-move-phase : { action-fluent, bool, default = false };
		move-one-hex(unit, hex) : { action-fluent, bool, default = false };
		move-road-normal(unit, hex) : { action-fluent, bool, default = false };
		move-road-march(unit, hex) : { action-fluent, bool, default = false };
		move-minimum(unit, hex) : { action-fluent, bool, default = false };
		declare-road-march(unit) : { action-fluent, bool, default = false };
		end-road-march(unit) : { action-fluent, bool, default = false };
		roll-d6 : { action-fluent, bool, default = false };
	};

	cpfs {
		at'(?u, ?h) =
			if ( move-one-hex(?u, ?h) | move-road-normal(?u, ?h) | move-road-march(?u, ?h) | move-minimum(?u, ?h) )
			then KronDelta(true)
			else if ( at(?u, ?h) ^
			          ( exists_{?to : hex} [
			              move-one-hex(?u, ?to) | move-road-normal(?u, ?to) |
			              move-road-march(?u, ?to) | move-minimum(?u, ?to)
			            ] ) )
			then KronDelta(false)
			else KronDelta(at(?u, ?h));

		// real-valued deterministic CPFs are written as plain expressions (RDDL 2.0
		// Dirac-valued; the reference simulator's KronDelta only accepts bool/int)
		mp'(?u) =
			if ( begin-move-phase )
			then printed-mp(?u)
			else if ( ( exists_{?to : hex} [ move-minimum(?u, ?to) ] ) )
			then 0.0
			else (
				mp(?u) - (
					( sum_{?to : hex} [ if ( move-one-hex(?u, ?to) ) then terrain-cost(?u, ?to) else 0.0 ] ) +
					( sum_{?to : hex} [ if ( move-road-normal(?u, ?to) ) then 1.0 else 0.0 ] ) +
					( sum_{?to : hex} [ if ( move-road-march(?u, ?to) ) then 0.5 else 0.0 ] ) +
					( if ( end-road-march(?u) ) then 1.0 else 0.0 )
				)
			);

		moved'(?u) =
			if ( begin-move-phase )
			then KronDelta(false)
			else if ( ( exists_{?to : hex} [
			              move-one-hex(?u, ?to) | move-road-normal(?u, ?to) |
			              move-road-march(?u, ?to) | move-minimum(?u, ?to)
			            ] ) )
			then KronDelta(true)
			else KronDelta(moved(?u));

		road-march'(?u) =
			if ( declare-road-march(?u) )
			then KronDelta(true)
			else if ( end-road-march(?u) )
			then KronDelta(false)
			else KronDelta(road-march(?u));

		phase-move' =
			if ( begin-move-phase ) then KronDelta(true)
			else if ( control-end-move-phase ) then KronDelta(false)
			else KronDelta(phase-move);
		phase-move-start' = if ( begin-move-phase ) then KronDelta(false) else KronDelta(phase-move-start);

		die-roll' =
			if ( roll-d6 )
			then Discrete(die-face, @d1 : 1/6, @d2 : 1/6, @d3 : 1/6,
			                        @d4 : 1/6, @d5 : 1/6, @d6 : 1/6)
			else KronDelta(die-roll);
	};

	state-action-constraints {
		begin-move-phase => phase-move-start;
		control-end-move-phase => phase-move;

		// r7.1.1 move-one-hex (non-road)
		forall_{?u : unit, ?to : hex} [
			move-one-hex(?u, ?to) =>
				phase-move ^ ~must-stop(?u) ^ ~leader-blocked(?u, ?to) ^
				~vehicle-blocked(?u, ?to) ^ may-move(?u) ^ night-move-allowed(?u) ^
				~enemy-occupied(?to) ^
				( mp(?u) >= terrain-cost(?u, ?to) ) ^
				( exists_{?h : hex} [
					at(?u, ?h) ^ adjacent(?h, ?to) ^
					~road-edge(?h, ?to) ^ ~trail-edge(?h, ?to) ^
					~march-step-forbidden(?u, ?h, ?to)
				] )
		];

		// 7.52 non-road-march unit along road/trail: 1 MP
		forall_{?u : unit, ?to : hex} [
			move-road-normal(?u, ?to) =>
				phase-move ^ ~must-stop(?u) ^ ~leader-blocked(?u, ?to) ^
				~vehicle-blocked(?u, ?to) ^ ~road-march(?u) ^ may-move(?u) ^
				night-move-allowed(?u) ^ ~enemy-occupied(?to) ^
				( mp(?u) >= 1.0 ) ^
				( exists_{?h : hex} [
					at(?u, ?h) ^ adjacent(?h, ?to) ^
					( road-edge(?h, ?to) | trail-edge(?h, ?to) ) ^
					~march-step-forbidden(?u, ?h, ?to)
				] )
		];

		// 7.52 road-march unit along road: 0.5 MP, no stacking / no passing road-marchers
		forall_{?u : unit, ?to : hex} [
			move-road-march(?u, ?to) =>
				phase-move ^ ~must-stop(?u) ^ ~leader-blocked(?u, ?to) ^
				~vehicle-blocked(?u, ?to) ^ road-march(?u) ^ may-move(?u) ^
				night-move-allowed(?u) ^ ~enemy-occupied(?to) ^
				~stacked-move(?u) ^
				( mp(?u) >= 0.5 ) ^
				~( exists_{?v : unit} [ at(?v, ?to) ^ road-march(?v) ] ) ^
				( exists_{?h : hex} [
					at(?u, ?h) ^ adjacent(?h, ?to) ^ road-edge(?h, ?to) ^
					~march-step-forbidden(?u, ?h, ?to)
				] )
		];

		// 7.3 minimum move: first move of the phase when the first hex costs more than mp
		forall_{?u : unit, ?to : hex} [
			move-minimum(?u, ?to) =>
				phase-move ^ ~must-stop(?u) ^ ~leader-blocked(?u, ?to) ^
				~vehicle-blocked(?u, ?to) ^ may-move(?u) ^ night-move-allowed(?u) ^
				~enemy-occupied(?to) ^ ~moved(?u) ^
				( terrain-cost(?u, ?to) > mp(?u) ) ^
				( exists_{?h : hex} [
					at(?u, ?h) ^ adjacent(?h, ?to) ^
					~march-step-forbidden(?u, ?h, ?to)
				] )
		];

		// r7.5.1.1 declare road march
		forall_{?u : unit} [
			declare-road-march(?u) =>
				phase-move ^ may-move(?u) ^ ~road-march(?u) ^ ~leader(?u) ^ ~vedette(?u) ^
				( exists_{?h : hex, ?h2 : hex} [ at(?u, ?h) ^ road-edge(?h, ?h2) ] )
		];

		// r7.5.6.1 end road march (costs 1 MP)
		forall_{?u : unit} [
			end-road-march(?u) => phase-move ^ road-march(?u) ^ ( mp(?u) >= 1.0 )
		];

		// 7.57: leaders and vedettes never enter road-march state
		forall_{?u : unit} [ road-march(?u) => ~leader(?u) ^ ~vedette(?u) ];
	};

	reward = ( sum_{?u : unit, ?to : hex} [
		if ( move-one-hex(?u, ?to) | move-road-normal(?u, ?to) | move-road-march(?u, ?to) | move-minimum(?u, ?to) )
		then 1 else 0
	] );
}

non-fluents movement-7-nf {
	domain = movement-7;
	objects {
		unit : { red-inf, red-road, red-cav };
		hex : { h1, h2, h3, h4 };
	};
	non-fluents {
		adjacent(h1, h2);
		adjacent(h2, h1);
		adjacent(h2, h3);
		adjacent(h3, h2);
		adjacent(h3, h4);
		adjacent(h4, h3);
		adjacent(h1, h3);
		adjacent(h3, h1);
		road-edge(h1, h2);
		road-edge(h2, h1);
		road-edge(h2, h3);
		road-edge(h3, h2);
		road-edge(h3, h4);
		road-edge(h4, h3);
		infantry(red-inf);
		infantry(red-road);
		cavalry(red-cav);
		light-cavalry(red-cav);
		terrain-cost(red-inf, h2) = 1.0;
		terrain-cost(red-inf, h3) = 1.0;
		terrain-cost(red-inf, h4) = 1.0;
		terrain-cost(red-road, h2) = 1.0;
		terrain-cost(red-road, h3) = 1.0;
		terrain-cost(red-road, h4) = 3.0;
		terrain-cost(red-cav, h2) = 1.0;
		terrain-cost(red-cav, h3) = 1.0;
		terrain-cost(red-cav, h4) = 2.0;
		printed-mp(red-inf) = 3.0;
		printed-mp(red-road) = 3.0;
		printed-mp(red-cav) = 4.0;
		may-move(red-inf);
		may-move(red-road);
		may-move(red-cav);
		night-move-allowed(red-inf);
		night-move-allowed(red-road);
		night-move-allowed(red-cav);
	};
}

instance movement-7-pilot {
	domain = movement-7;
	non-fluents = movement-7-nf;
	init-state {
		at(red-inf, h1);
		at(red-road, h1);
		at(red-cav, h4);
		phase-move-start = true;
		phase-move = false;
		mp(red-inf) = 0.0;
		mp(red-road) = 0.0;
		mp(red-cav) = 2.0;
		die-roll = @d1;
	};
	max-nondef-actions = 1;
	horizon = 5;
	discount = 1.0;
}
