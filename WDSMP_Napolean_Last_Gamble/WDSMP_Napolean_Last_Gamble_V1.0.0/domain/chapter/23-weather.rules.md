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
# 23-weather 多方言规则源

;; 【规则】23-weather 领域声明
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
(:constants
    los-adj bombard-forbidden pontoon-forbidden fortification-forbidden
    charge-plus-1 river-frozen arstar-to-melee
    move-double infantry-factor-low artillery-factor-low
    artillery-factor-adjacent-low bombard-mod-2 bombard-mod-1
    extinguishes-fire - effect-kind
  )
(:predicates
    (arstar-to-melee)
    (artillery-factor-adjacent-low)
    (artillery-factor-low)
    (bombard-forbidden)
    (bombard-mod-1)
    (bombard-mod-2)
    (between ?h1 ?hm ?h2 - hex)
    (charge-plus-1)
    (fire ?h - hex)
    (fire-arstar-to-melee ?h - hex)
    (fire-bombard-forbidden ?h - hex)
    (fire-charge-forbidden ?h - hex)
    (fire-fortification-forbidden ?h - hex)
    (fire-los-blocked ?h1 - hex ?h2 - hex)
    (fire-move-plus-1 ?h - hex)
    (fire-pontoon-forbidden ?h - hex)
    (fortification-forbidden)
    (infantry-factor-low)
    (los-adjacent)
    (move-double)
    (pontoon-forbidden)
    (river-frozen)
    (weather-extinguishes-fire)
    (weather ?w - weather-kind)
    (weather-effect ?w - weather-kind ?e - effect-kind)
  )

;; 【规则】23-weather 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：数值声明：本章无独立数值函数。
(:functions
  )

;; 【规则】23-weather derived — 代码是“天气 -> 效果”的派生，表的内容用静态谓词 / weather-effect 表示（问题文件按 25 页的表填）。
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：代码是“天气 -> 效果”的派生，表的内容用静态谓词；weather-effect 表示（问题文件按 25 页的表填）。
(:derived (los-adjacent)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w los-adj))))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：23-weather derived
(:derived (bombard-forbidden)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w bombard-forbidden))))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：23-weather derived
(:derived (pontoon-forbidden)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w pontoon-forbidden))))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：23-weather derived
(:derived (fortification-forbidden)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w fortification-forbidden))))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：23-weather derived
(:derived (charge-plus-1)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w charge-plus-1))))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：23-weather derived
(:derived (river-frozen)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w river-frozen))))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：23-weather derived
(:derived (arstar-to-melee)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w arstar-to-melee))))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：23-weather derived
(:derived (move-double)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w move-double))))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：23-weather derived
(:derived (infantry-factor-low)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w infantry-factor-low))))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：23-weather derived
(:derived (artillery-factor-low)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w artillery-factor-low))))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：23-weather derived
(:derived (artillery-factor-adjacent-low)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w artillery-factor-adjacent-low))))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：23-weather derived
(:derived (bombard-mod-2)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w bombard-mod-2))))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：23-weather derived
(:derived (bombard-mod-1)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w bombard-mod-1))))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：23-weather derived
(:derived (weather-extinguishes-fire)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w extinguishes-fire))))

;; 【规则】23-weather derived — 23.15：着火格逐格的禁止/修正
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：23.15：着火格逐格的禁止/修正
(:derived (fire-bombard-forbidden ?h - hex) (fire ?h))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：23-weather derived
(:derived (fire-pontoon-forbidden ?h - hex) (fire ?h))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：23-weather derived
(:derived (fire-fortification-forbidden ?h - hex) (fire ?h))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：23-weather derived
(:derived (fire-charge-forbidden ?h - hex) (fire ?h))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：23-weather derived
(:derived (fire-arstar-to-melee ?h - hex) (fire ?h))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：23-weather derived
(:derived (fire-move-plus-1 ?h - hex) (fire ?h))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：23-weather derived
(:derived (fire-los-blocked ?h1 - hex ?h2 - hex)
    (exists (?h - hex)
      (and (fire ?h) (between ?h1 ?h ?h2))))

;; 【规则】23-weather action — 23.15：下雨/雷暴立刻熄灭火；是否熄灭由天气表的 extinguishes-fire 给出
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 规则主干：23.15：下雨/雷暴立刻熄灭火；是否熄灭由天气表的 extinguishes-fire 给出
(:action extinguish-fire
    :parameters (?h - hex)
    :precondition (and (fire ?h) (weather-extinguishes-fire))
    :effect (not (fire ?h))
  )

;; 【规则】23-weather 认知层 — 天气/着火格的观察与公告
;; 【方言】[认知] E-PDDL
;; 【代码】
;; 规则主干：天气/着火格的观察与公告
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
;   - weather / weather-effect / fire 是状态/问题数据事实；weather-effect 表是问题数据。
;   - 本块用 sensing 观察当前天气与着火格，用 announcement 公告天气。
;   - 23.11/23.12/23.16 的天气掷骰与持续回合是隐藏随机结果/时序（NOTICE §2.8 标记；
;     时序另见 §2.7）。
;   - 23.13 的 0.75/0.5 因子、移动加倍需要取整（NOTICE §2.3），且是条件化边/单位代价
;     （NOTICE §2.4）。
; 悬置（NOTICE §1，保守解释，不写 [不可落域]）:
;   - §1.11 23.14/23.16 天气时序：最后一个白天回合为雷暴/泥泞则夜晚为泥泞，
;     与雷暴后“接下来 2 个回合为下雨加泥泞”的叠加顺序未明确；
;     “雷暴仅持续 1 小时”与回合/小时的映射未给出固定口径；
;     当前域只提供 weather / weather-effect 表与派生标志，具体时序由问题数据/控制层补充。
;; 【不可落域】23.11 :: 天气掷骰是随机结果，E-PDDL 没有概率效果，只能由控制层作为公开事件提供 :: NOTICE 2.8
;; 【不可落域】23.12 :: 天气掷骰与逐回合持续是随机/时序过程，E-PDDL 没有概率效果与自动事件引擎 :: NOTICE 2.8
;; 【不可落域】23.13 :: 天气的 0.75/0.5 因子与移动加倍需要取整，E-PDDL 数值语言没有 floor/ceil 与派生数值函数 :: NOTICE 2.3
;; 【不可落域】23.13 :: 车辆/炮兵移动消耗加倍随天气/地形/单位类型而变，数值效果缺少通用条件选择 :: NOTICE 2.4
;; 【不可落域】23.16 :: 雷暴后“接下来 2 个回合为下雨加泥泞”的持续与叠加是随机时序，E-PDDL 没有概率与自动事件引擎 :: NOTICE 2.8
(:action announce-weather
  :act_type announcement
  :parameters (?i - agent ?w - weather-kind)
  :precondition (and
    (weather ?w)
    ([?i] (weather ?w)))
  :effect (weather ?w)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action sense-weather
  :act_type sensing
  :parameters (?i - agent ?w - weather-kind)
  :precondition (and
    (weather ?w)
    ([?i] (weather ?w)))
  :effect (weather ?w)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action sense-fire
  :act_type sensing
  :parameters (?i - agent ?h - hex ?w - weather-kind)
  :precondition (and
    (weather ?w)
    ([?i] (weather ?w)))
  :effect (fire ?h)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
; ============================================================

;; 【规则】23.15 熄火（extinguish-fire，红蓝双方 agent 版）；天气掷骰/持续为 NOTICE 天花板
;; 【方言】[多智] MA-PDDL
;; 【代码】
;; 规则主干：23.15 熄火（extinguish-fire，红蓝双方 agent 版）；天气掷骰/持续为 NOTICE 天花板
; MA-PDDL 确定性档。天气表与效果以 weather / weather-effect 静态谓词 + [派生] 标志给出。
; NOTICE §1.11 悬置：23.14/23.16 天气时序与叠加顺序未定（沿用 weather-effect 表与保守解释）。
(:agents red blue)

(:action extinguish-fire-red
  :agent red
  :parameters (?h - hex)
  :precondition (and (fire ?h) (weather-extinguishes-fire))
  :effect (not (fire ?h))
)

(:action extinguish-fire-blue
  :agent blue
  :parameters (?h - hex)
  :precondition (and (fire ?h) (weather-extinguishes-fire))
  :effect (not (fire ?h))
)

;; 【不可落域】23.11 :: 天气掷骰与持续（每小时/回合的随机结果）为概率效果，MA-PDDL 确定性档不能表达（由 PPDDL/控制层承载） :: NOTICE 2.8
;; 【不可落域】23.12 :: 天气掷骰与持续同上 :: NOTICE 2.8
;; 【不可落域】23.16 :: 雷暴后“接下来 2 个回合下雨加泥泞”的随机持续与叠加需要概率/时序，MA-PDDL 确定性档不能表达 :: NOTICE 2.8
;; 【不可落域】23.13 :: 天气的 0.75/0.5 因子与移动加倍需要比例运算与取整/派生数值，MA-PDDL 数值语言无 floor/ceil :: NOTICE 2.3
;; 【不可落域】23.15 :: 火源点燃/熄灭的自动触发时点由控制层阶段驱动，MA-PDDL 无事件引擎 :: NOTICE 2.7

;; 【规则】23.15：熄灭火的天气下，着火格最终必须熄灭；着火格必然带有着火禁止/修正；视线阻挡必然来自某个着火格。
;; 【方言】[约束] PDDL3
;; 【代码】
;; 规则主干：23.15：熄灭火的天气下，着火格最终必须熄灭；着火格必然带有着火禁止/修正；视线阻挡必然来自某个着火格。
(:constraints
  (and
    (forall (?h - hex)
      (sometime-after (and (fire ?h) (weather-extinguishes-fire)) (not (fire ?h))))
    (always (forall (?h - hex)
      (imply (fire-charge-forbidden ?h) (fire ?h))))
    (always (forall (?h1 ?h2 - hex)
      (imply (fire-los-blocked ?h1 ?h2)
        (exists (?h - hex) (and (fire ?h) (between ?h1 ?h ?h2))))))))

;; 【规则】23.11/23.12 天气掷骰与持续：PPDDL 可枚举有限独立 D6 骰面；本动作枚举该骰面，天气表查表与持续回合由控制层执行（完整天气/时序模型受 NOTICE §2.8 与 §1.11 悬置限制）。
;; 【方言】[随机] PPDDL
;; 【代码】
;; 规则主干：23.11/23.12 天气掷骰与持续：PPDDL 可枚举有限独立 D6 骰面；本动作枚举该骰面，天气表查表与持续回合由控制层执行（完整天气/时序模型受 NOTICE §2.8 与 §1.11 悬置限制）。
(:action roll-weather-die
    :parameters ()
    :precondition (exists (?w - weather-kind) (weather ?w))
    :effect (probabilistic
      (/ 1 6) (roll-face r1 d1)
      (/ 1 6) (roll-face r2 d2)
      (/ 1 6) (roll-face r3 d3)
      (/ 1 6) (roll-face r4 d4)
      (/ 1 6) (roll-face r5 d5)
      (/ 1 6) (roll-face r6 d6)
    )
  )

;; 【规则】23.15 下雨/雷暴立刻熄灭火：PDDL+ 事件在 fire 成立且天气表给出 extinguishes-fire 时自动熄灭火（消费该事实，不循环）。
;; 【方言】[连续] PDDL+
;; 【代码】
;; 规则主干：23.15 下雨/雷暴立刻熄灭火：PDDL+ 事件在 fire 成立且天气表给出 extinguishes-fire 时自动熄灭火（消费该事实，不循环）。
(:event extinguish-fires
    :parameters (?h - hex)
    :precondition (and (fire ?h) (weather-extinguishes-fire))
    :effect (not (fire ?h))
  )

;; 【规则】23-weather 行动层 HTN（HDDL 1.0）：天气效果标志、着火格禁止效果、熄灭火
;; 【方言】[HDDL] 层次任务
;; 【代码】
;; 规则主干：23-weather 行动层 HTN（HDDL 1.0）：天气效果标志、着火格禁止效果、熄灭火
; ------------------------------------------------------------
; 23-weather — HDDL 1.0（:typing :hierarchy :negative-preconditions）
; 输入谓词（问题数据/控制层预计算）：weather 输入谓词（天气表 weather-effect 的查询结果）、
;   fire、fire-path-blocked。
; NOTICE §1.11 悬置：23.14/23.16 天气时序叠加与雷暴持续时间未定义，本域用 weather 输入谓词
;   输入谓词保守表示控制层查表结果。
; ------------------------------------------------------------
(define (domain napoleon-weather-hddl)
  (:requirements :typing :hierarchy :negative-preconditions)
  (:types
    hex - object
  )
  (:predicates
    (weather-los-adjacent-input)
    (weather-bombard-forbidden-input)
    (weather-pontoon-forbidden-input)
    (weather-fortification-forbidden-input)
    (weather-river-frozen-input)
    (weather-move-double-input)
    (weather-extinguishes-fire-input)
    (los-adjacent)
    (bombard-forbidden)
    (pontoon-forbidden)
    (fortification-forbidden)
    (river-frozen)
    (move-double)
    (weather-extinguishes-fire)
    (fire ?h - hex)
    (fire-bombard-forbidden ?h - hex)
    (fire-pontoon-forbidden ?h - hex)
    (fire-fortification-forbidden ?h - hex)
    (fire-charge-forbidden ?h - hex)
    (fire-path-blocked ?h1 - hex ?h2 - hex)
    (fire-los-blocked ?h1 - hex ?h2 - hex)
    (weather-flag-applied)
  )
  ;; 【不可落域】23.11 :: HDDL 无概率效果，天气掷骰由控制层随机源判定后以 weather 输入谓词 提供 :: NOTICE 2.8
  ;; 【不可落域】23.12 :: HDDL 无概率效果，天气持续时间由控制层随机源与问题数据提供 :: NOTICE 2.8
  ;; 【不可落域】23.16 :: 雷暴后续 2 个回合的天气时序依赖控制层阶段驱动，HDDL 无事件引擎 :: NOTICE 2.7
  (:tasks
    (weather-los-adjacent-task)
    (weather-bombard-forbidden-task)
    (weather-pontoon-forbidden-task)
    (weather-fortification-forbidden-task)
    (weather-river-frozen-task)
    (weather-move-double-task)
    (weather-extinguishes-fire-task)
    (fire-hex-effects ?h - hex)
    (fire-blocks-los ?h1 - hex ?h2 - hex)
    (extinguish-fire-task ?h - hex)
    (weather-phase ?h - hex)
  )
  (:action mark-los-adjacent
    :parameters ()
    :precondition (and (weather-los-adjacent-input))
    :effect (los-adjacent)
  )
  (:action mark-bombard-forbidden
    :parameters ()
    :precondition (and (weather-bombard-forbidden-input))
    :effect (bombard-forbidden)
  )
  (:action mark-pontoon-forbidden
    :parameters ()
    :precondition (and (weather-pontoon-forbidden-input))
    :effect (pontoon-forbidden)
  )
  (:action mark-fortification-forbidden
    :parameters ()
    :precondition (and (weather-fortification-forbidden-input))
    :effect (fortification-forbidden)
  )
  (:action mark-river-frozen
    :parameters ()
    :precondition (and (weather-river-frozen-input))
    :effect (river-frozen)
  )
  (:action mark-move-double
    :parameters ()
    :precondition (and (weather-move-double-input))
    :effect (move-double)
  )
  (:action mark-weather-extinguishes-fire
    :parameters ()
    :precondition (and (weather-extinguishes-fire-input))
    :effect (weather-extinguishes-fire)
  )
  (:action mark-fire-bombard-forbidden
    :parameters (?h - hex)
    :precondition (and (fire ?h))
    :effect (fire-bombard-forbidden ?h)
  )
  (:action mark-fire-pontoon-forbidden
    :parameters (?h - hex)
    :precondition (and (fire ?h))
    :effect (fire-pontoon-forbidden ?h)
  )
  (:action mark-fire-fortification-forbidden
    :parameters (?h - hex)
    :precondition (and (fire ?h))
    :effect (fire-fortification-forbidden ?h)
  )
  (:action mark-fire-charge-forbidden
    :parameters (?h - hex)
    :precondition (and (fire ?h))
    :effect (fire-charge-forbidden ?h)
  )
  (:action mark-fire-los-blocked
    :parameters (?h1 ?h2 - hex)
    :precondition (and (fire-path-blocked ?h1 ?h2))
    :effect (fire-los-blocked ?h1 ?h2)
  )
  (:action extinguish-fire
    :parameters (?h - hex)
    :precondition (and (fire ?h) (weather-extinguishes-fire))
    :effect (not (fire ?h))
  )
  (:method m-weather-los-adjacent
    :parameters ()
    :task (weather-los-adjacent-task)
    :precondition (and (weather-los-adjacent-input))
    :ordered-subtasks (and (t1 (mark-los-adjacent)))
  )
  (:method m-weather-bombard-forbidden
    :parameters ()
    :task (weather-bombard-forbidden-task)
    :precondition (and (weather-bombard-forbidden-input))
    :ordered-subtasks (and (t1 (mark-bombard-forbidden)))
  )
  (:method m-weather-pontoon-forbidden
    :parameters ()
    :task (weather-pontoon-forbidden-task)
    :precondition (and (weather-pontoon-forbidden-input))
    :ordered-subtasks (and (t1 (mark-pontoon-forbidden)))
  )
  (:method m-weather-fortification-forbidden
    :parameters ()
    :task (weather-fortification-forbidden-task)
    :precondition (and (weather-fortification-forbidden-input))
    :ordered-subtasks (and (t1 (mark-fortification-forbidden)))
  )
  (:method m-weather-river-frozen
    :parameters ()
    :task (weather-river-frozen-task)
    :precondition (and (weather-river-frozen-input))
    :ordered-subtasks (and (t1 (mark-river-frozen)))
  )
  (:method m-weather-move-double
    :parameters ()
    :task (weather-move-double-task)
    :precondition (and (weather-move-double-input))
    :ordered-subtasks (and (t1 (mark-move-double)))
  )
  (:method m-weather-extinguishes-fire
    :parameters ()
    :task (weather-extinguishes-fire-task)
    :precondition (and (weather-extinguishes-fire-input))
    :ordered-subtasks (and (t1 (mark-weather-extinguishes-fire)))
  )
  (:method m-fire-hex-effects
    :parameters (?h - hex)
    :task (fire-hex-effects ?h)
    :precondition (and (fire ?h))
    :ordered-subtasks (and
      (t1 (mark-fire-bombard-forbidden ?h))
      (t2 (mark-fire-pontoon-forbidden ?h))
      (t3 (mark-fire-fortification-forbidden ?h))
      (t4 (mark-fire-charge-forbidden ?h))
    )
  )
  (:method m-fire-blocks-los
    :parameters (?h1 ?h2 - hex)
    :task (fire-blocks-los ?h1 ?h2)
    :precondition (and (fire-path-blocked ?h1 ?h2))
    :ordered-subtasks (and (t1 (mark-fire-los-blocked ?h1 ?h2)))
  )
  (:method m-extinguish-fire
    :parameters (?h - hex)
    :task (extinguish-fire-task ?h)
    :precondition (and (fire ?h) (weather-extinguishes-fire))
    :ordered-subtasks (and (t1 (extinguish-fire ?h)))
  )
  (:method m-weather-phase
    :parameters (?h - hex)
    :task (weather-phase ?h)
    :precondition (and (weather-move-double-input) (fire ?h))
    :subtasks (and
      (t1 (weather-move-double-task))
      (t2 (fire-hex-effects ?h))
    )
    :ordering (and (< t1 t2))
  )
)

;; 【规则】23-weather — RDDL 2.0（IPPC 2011）自包含模型：天气效果表/熄火（23.11-23.15）
;; 【方言】[随机] RDDL
;; 【代码】
// 规则主干：RDDL 2.0（IPPC 2011）自包含模型：天气效果表/熄火（23.11-23.15）
// 23-weather — RDDL 2.0 (IPPC 2011) self-contained model
// source: domain/chapter/23-weather.rules.md
// 23.10 weather(w) is the current weather; weather-effect(w, e) is the static
// mapping table (problem data).  The derived effect predicates of the chapter
// (los-adjacent, bombard-forbidden, pontoon-forbidden,
// fortification-forbidden, charge-plus-1, river-frozen, arstar-to-melee,
// move-double, infantry-factor-low, artillery-factor-low,
// artillery-factor-adjacent-low, bombard-mod-2/1, extinguishes-fire) are all
// exists_w [ weather(w) ^ weather-effect(w, e) ] and are inlined where consumed.
// 23.15 extinguish-fire: a fire hex is cleared when the current weather table
// contains extinguishes-fire; control-ignite-fire is the control-layer fire
// source (NOTICE §5.2).  23.15 fire-los-blocked / fire-* forbidden are derived
// from fire(hex) and between/geometry data in the other chapters; the public
// fire state is encoded here.
// 23.11/23.12 weather rolls and duration: roll-weather-die samples the D6
// entropy source (Discrete, uniform 1/6); the full persistence/timing table is
// control-layer data (NOTICE §2.8/§5.3).  NOTICE §1.11 悬置：23.14/23.16 的
// 雷暴/泥泞叠加与小时映射未定；本块只编码当前天气/火/效果表查询。
// NOTICE §5.1: weather-effect, fire, between and all effect-kind data are
// problem data.  No natural-language issue is converted into [不可落域].
domain weather-23 {
	requirements = { reward-deterministic };

	types {
		hex : object;
		weather-kind : object;
		effect-kind : object;
		die-face : { @d1, @d2, @d3, @d4, @d5, @d6 };
	};

	pvariables {
		weather-effect(weather-kind, effect-kind) : { non-fluent, bool, default = false };
		between(hex, hex, hex) : { non-fluent, bool, default = false };

		weather(weather-kind) : { state-fluent, bool, default = false };
		fire(hex) : { state-fluent, bool, default = false };
		die-roll : { state-fluent, die-face, default = @d1 };

		control-set-weather(weather-kind) : { action-fluent, bool, default = false };
		control-ignite-fire(hex) : { action-fluent, bool, default = false };
		extinguish-fire(hex) : { action-fluent, bool, default = false };
		roll-weather-die : { action-fluent, bool, default = false };
	};

	cpfs {
		weather'(?w) =
			if ( control-set-weather(?w) ) then KronDelta(true)
			else if ( ( exists_{?w2 : weather-kind} [ control-set-weather(?w2) ] ) ) then KronDelta(false)
			else KronDelta(weather(?w));

		fire'(?h) =
			if ( extinguish-fire(?h) ) then KronDelta(false)
			else if ( control-ignite-fire(?h) ) then KronDelta(true)
			else KronDelta(fire(?h));

		die-roll' =
			if ( roll-weather-die )
			then Discrete(die-face, @d1 : 1/6, @d2 : 1/6, @d3 : 1/6,
			                        @d4 : 1/6, @d5 : 1/6, @d6 : 1/6)
			else KronDelta(die-roll);
	};

	state-action-constraints {
		// 23.15 extinguish-fire requires fire and an extinguishing weather
		forall_{?h : hex} [
			extinguish-fire(?h) =>
				fire(?h) ^
				( exists_{?w : weather-kind} [ weather(?w) ^ weather-effect(?w, extinguishes-fire) ] )
		];
		forall_{?h : hex} [ control-ignite-fire(?h) => ~fire(?h) ];
		forall_{?w : weather-kind} [ control-set-weather(?w) => ~weather(?w) ];

		roll-weather-die => ( exists_{?w : weather-kind} [ weather(?w) ] );

		// exactly one current weather kind
		( ( sum_{?w : weather-kind} [ if ( weather(?w) ) then 1 else 0 ] ) >= 1 ) ^
		( ( sum_{?w : weather-kind} [ if ( weather(?w) ) then 1 else 0 ] ) <= 1 );

	};

	reward = ( if ( ( exists_{?h : hex} [ extinguish-fire(?h) | control-ignite-fire(?h) ] ) ) then 1 else 0 )
	       + ( if ( ( exists_{?w : weather-kind} [ control-set-weather(?w) ] ) ) then 1 else 0 );
}

non-fluents weather-23-nf {
	domain = weather-23;
	objects {
		hex : { h1, h2, h3 };
		weather-kind : { w-clear, w-rain, w-storm };
		effect-kind : { e-los-adj, e-extinguishes, e-bombard-forbidden, e-charge-plus-1 };
	};
	non-fluents {
		between(h1, h2, h3);
		weather-effect(w-rain, e-extinguishes);
		weather-effect(w-storm, e-extinguishes);
		weather-effect(w-rain, e-los-adj);
		weather-effect(w-storm, e-bombard-forbidden);
		weather-effect(w-rain, e-charge-plus-1);
	};
}

instance weather-23-pilot {
	domain = weather-23;
	non-fluents = weather-23-nf;
	init-state {
		weather(w-clear) = true;
		fire(h2) = true;
		die-roll = @d1;
	};
	max-nondef-actions = 1;
	horizon = 5;
	discount = 1.0;
}
