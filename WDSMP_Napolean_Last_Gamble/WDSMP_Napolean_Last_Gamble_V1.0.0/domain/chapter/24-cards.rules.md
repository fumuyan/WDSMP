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
# 24-cards 多方言规则源

;; 【规则】24-cards 领域声明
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
    (card-played ?s - side)
    (card-type ?c - card ?t - card-type)
    (combat-card-played ?s - side)
    (discarded ?c - card)
    (first-round ?s - side)
    (in-hand ?c - card ?s - side)
    (in-deck ?c - card)
    (long-term ?c - card)
    (night)
    (phase-card)
    (phase-card-end)
    (phase-card-start)
    (phase-combat)
    (phase-combat-start)
    (played ?c - card)
    (reward-card ?c - card)
      (normal-card-playable ?c - card ?s - side)
)

;; 【规则】24-cards 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：数值声明：本章使用的数值函数。
(:functions
    (cav-mp ?c - card)
    (inf-mp ?c - card)
    (score ?s - side)
    (side-cav-mp ?s - side)
    (side-inf-mp ?s - side)
    (vp ?c - card)
  )

;; 【规则】24-cards action — 类型另加条件效果（本域给出骨架）。 / ---------- 24.31–24.33：卡牌环节开始，清空本回合已打出的牌与旧移动力 ----------
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：类型另加条件效果（本域给出骨架）。24.31–24.33：卡牌环节开始，清空本回合已打出的牌与旧移动力
(:action begin-card-phase
    :parameters (?s - side)
    :precondition (and (phase-card-start) (active ?s))
    :effect (and
      (not (phase-card-start))
      (not (card-played ?s))
      (not (card-mp-active ?s))
    )
  )

;; 【规则】24-cards action — 24.33：每个己方卡牌环节至多一张牌；24.34/24.36 的例外由前置处理 / 规则 r24.3.5.1
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：24.33：每个己方卡牌环节至多一张牌；24.34/24.36 的例外由前置处理
(:action play-card
    :parameters (?c - card ?s - side)
    :precondition (and
      (phase-card)
      (in-hand ?c ?s)
      (not (played ?c))
      (not (card-type ?c mode))
      (not (card-played ?s))
      (or (not (night)) (reward-card ?c))
    )
    :effect (and
      (played ?c)
      (not (in-hand ?c ?s))
      (card-played ?s)
      (card-mp-active ?s)
      ; 24.37：效果持续到下一个己方卡牌环节（由 begin-card-phase 清除）
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (increase (score ?s) (vp ?c))
      ; 24.38：长期生效卡（★）放地图边缘，效果持续到结束
      (when (not (long-term ?c)) (discarded ?c))
    )
  )

;; 【规则】24-cards action — 最后一张模式卡决定第一回合移动力：每次都写入第一回合移动力， / 后打的牌覆盖先打的牌。
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：最后一张模式卡决定第一回合移动力：每次都写入第一回合移动力，后打的牌覆盖先打的牌。
(:action play-mode-card
    :parameters (?c - card ?s - side)
    :precondition (and
      (phase-card)
      (in-hand ?c ?s)
      (card-type ?c mode)
      (not (played ?c))
      (not (night))
    )
    :effect (and
      (played ?c)
      (not (in-hand ?c ?s))
      (card-mp-active ?s)
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (increase (score ?s) (vp ?c))
      (when (not (long-term ?c)) (discarded ?c))
    )
  )

;; 【规则】24-cards action — ---------- 24.3：从牌堆顶抓牌（自动流程的非规则动作） ---------- / 牌堆顶由问题文件给出 in-deck；一次只把一张牌移入手牌。
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 规则主干：24.3：从牌堆顶抓牌（自动流程的非规则动作）；牌堆顶由问题文件给出 in-deck；一次只把一张牌移入手牌。
(:action draw-card
    :parameters (?c - card ?s - side)
    :precondition (and
      (phase-card)
      (in-deck ?c)
      (not (in-hand ?c ?s))
      (not (played ?c))
    )
    :effect (and
      (not (in-deck ?c))
      (in-hand ?c ?s)
    )
  )

;; 【规则】24-cards action — 战斗阶段每方每阶段最多一张战术卡；此时忽略卡牌的移动力，不设置 / side-*-mp，只登记 played/combat-card-played 与胜利点数。
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：战斗阶段每方每阶段最多一张战术卡；此时忽略卡牌的移动力，不设置；side-*-mp，只登记 played/combat-card-played 与胜利点数。
(:action play-tactical-card-combat
    :parameters (?c - card ?s - side)
    :precondition (and
      (phase-combat)
      (in-hand ?c ?s)
      (card-type ?c tactical)
      (not (played ?c))
      (not (combat-card-played ?s))
    )
    :effect (and
      (played ?c)
      (not (in-hand ?c ?s))
      (combat-card-played ?s)
      (increase (score ?s) (vp ?c))
      (when (not (long-term ?c)) (discarded ?c))
    )
  )

;; 【规则】24-cards action — 24.8：每个战斗阶段清空战术卡已打出标记（由控制层在阶段开始调用）
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 规则主干：24.8：每个战斗阶段清空战术卡已打出标记（由控制层在阶段开始调用）
(:action begin-combat-card-phase
    :parameters ()
    :precondition (phase-combat-start)
    :effect (forall (?s - side) (not (combat-card-played ?s)))
  )

;; 【规则】24-cards constraints — 24.33/24.35：非第一回合，每个己方卡牌环节必须打出一张牌； / phase-card-end 由控制层在该玩家准备结束卡牌环节时置真。
;; 【方言】[约束] PDDL3
;; 【代码】
;; 规则主干：24.33/24.35：非第一回合，每个己方卡牌环节必须打出一张牌；phase-card-end 由控制层在该玩家准备结束卡牌环节时置真。
(:constraints
    (and
      (always
        (imply (phase-card-end)
          (forall (?s - side)
            (imply (and (active ?s) (not (first-round ?s)))
                   (card-played ?s)))))))

;; 【规则】24-cards 认知层 — 手牌/牌堆/出牌的隐藏信息层（24.22 手牌暗置、24.23 洗回、24.3 抓牌）
;; 【方言】[认知] E-PDDL
;; 【代码】
;; 规则主干：手牌/牌堆/出牌的隐藏信息层（24.22 手牌暗置、24.23 洗回、24.3 抓牌）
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
;   - 24.22 手牌暗置、24.23 牌堆洗回、24.3 抓牌：目标是隐藏信息，由 [认知] 承载；
;     完全可观察方言按 NOTICE §2.1 处理。
;   - 本块用 peek-own-hand 让执行者私有观察自己的手牌；draw-card-privately 把抓牌写成
;     private-effect ontic 动作（他人只知道抓了一张牌、不知道是哪张，p_observers）；
;     announce-card-played 公开发布打出的牌（出牌是公开事件）。
;   - 24.2 洗牌、24.3 抓牌、24.31 模式卡抓取是随机/隐藏随机结果（NOTICE §2.8 标记）；
;     24.8 战斗阶段战术卡清理与 24.36 战斗阶段战术卡时点由控制层阶段信号驱动
;     （NOTICE §2.7 标记）；卡牌自然语言效果无法自动解释（NOTICE §2.9 标记）。
;   - 24.33 强制出牌义务由控制层用 phase-card-end 检查（NOTICE §5.2，不是不可落域）。
; 悬置（NOTICE §1，保守解释，不写 [不可落域]）:
;   - §1.8 24.31/24.33/24.36：第一回合模式卡是否受“必须打 1 张”约束、
;     “必须打 1 张”与战斗阶段战术卡是否互斥/替代、战术卡是否计胜利点数未明确；
;     保守解释：普通牌 card-played 每阶段最多 1 张；第一回合模式卡不受 card-played 限制；
;     战术卡在战斗阶段单独用 combat-card-played 限制每阶段 1 张；
;     phase-card-end 约束非第一回合必须有 card-played。
;   - §1.13 24.4/24.39 车辆是否随卡牌移动力移动未单列；保守解释：7 只对步兵/骑兵应用，
;     车辆仍用印刷移动力。
;; 【不可落域】24.2 :: 洗牌是对牌堆排列的隐藏随机过程，E-PDDL 没有概率效果且无法枚举排列，只能由控制层提供 :: NOTICE 2.8
;; 【不可落域】24.3 :: 从牌堆顶抓牌依赖隐藏随机牌序，E-PDDL 没有概率效果，牌堆顶顺序只能由控制层/问题数据提供 :: NOTICE 2.8
;; 【不可落域】24.31 :: 模式卡抓取依赖牌堆随机顺序，E-PDDL 没有概率效果 :: NOTICE 2.8
;; 【不可落域】24.8 :: 战斗阶段战术卡的清理/使用时点由控制层阶段信号驱动，E-PDDL 没有自动事件引擎 :: NOTICE 2.7
;; 【不可落域】24.36 :: 战斗阶段也可以打战术卡（时点与计数）由控制层阶段信号驱动，E-PDDL 没有自动事件引擎 :: NOTICE 2.7
;; 【不可落域】chapter:24-cards :: 100 张卡牌的自然语言效果不能由 PDDL 自动解释，需逐卡人工翻译为动作/条件效果或问题数据 :: NOTICE 2.9
(:action announce-card-played
  :act_type announcement
  :parameters (?i - agent ?c - card)
  :precondition (and
    (played ?c)
    ([?i] (played ?c)))
  :effect (played ?c)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action peek-own-hand
  :act_type sensing
  :parameters (?i - agent ?c - card ?s - side)
  :precondition (and
    (phase-card)
    (in-hand ?c ?s)
    ([?i] (phase-card)))
  :effect (in-hand ?c ?s)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action draw-card-privately
  :act_type ontic
  :parameters (?i - agent ?c - card ?s - side)
  :precondition (and
    (phase-card)
    (in-deck ?c)
    (not (in-hand ?c ?s))
    (not (played ?c))
    ([?i] (phase-card)))
  :effect (and
    (not (in-deck ?c))
    (in-hand ?c ?s))
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action play-tactical-card-observed
  :act_type ontic
  :parameters (?i - agent ?c - card ?s - side)
  :precondition (and
    (phase-combat)
    (in-hand ?c ?s)
    (card-type ?c tactical)
    (not (played ?c))
    (not (combat-card-played ?s))
    ([?i] (in-hand ?c ?s)))
  :effect (and
    (played ?c)
    (not (in-hand ?c ?s))
    (combat-card-played ?s))
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
; ============================================================

;; 【规则】24.33 打牌与 24.36/24.8 战斗阶段战术卡（红蓝双方 agent 版）；随机/隐藏/卡面文本见 NOTICE 天花板
;; 【方言】[多智] MA-PDDL
;; 【代码】
;; 规则主干：24.33 打牌与 24.36/24.8 战斗阶段战术卡（红蓝双方 agent 版）；随机/隐藏/卡面文本见 NOTICE 天花板
; MA-PDDL 确定性档（含 :numeric-fluents）。
; NOTICE §1.8 悬置：24.31/24.33/24.36 打牌次数与模式卡口径未定（沿用 card-played/combat-card-played 保守解释）。
; NOTICE §1.13 悬置：24.4/24.39 车辆与将领/侦骑的卡牌移动力口径未定（沿用 7 的保守解释）。
(:agents red blue)

(:action play-card-red
  :agent red
  :parameters (?c - card ?s - side)
  :precondition (and
    (phase-card)
    (in-hand ?c ?s)
    (not (played ?c))
    (not (card-type ?c mode))
    (not (card-played ?s))
    (or (not (night)) (reward-card ?c))
  )
  :effect (and
    (played ?c)
    (not (in-hand ?c ?s))
    (card-played ?s)
    (card-mp-active ?s)
    (assign (side-inf-mp ?s) (inf-mp ?c))
    (assign (side-cav-mp ?s) (cav-mp ?c))
    (increase (score ?s) (vp ?c))
    (when (not (long-term ?c)) (discarded ?c))
  )
)

(:action play-card-blue
  :agent blue
  :parameters (?c - card ?s - side)
  :precondition (and
    (phase-card)
    (in-hand ?c ?s)
    (not (played ?c))
    (not (card-type ?c mode))
    (not (card-played ?s))
    (or (not (night)) (reward-card ?c))
  )
  :effect (and
    (played ?c)
    (not (in-hand ?c ?s))
    (card-played ?s)
    (card-mp-active ?s)
    (assign (side-inf-mp ?s) (inf-mp ?c))
    (assign (side-cav-mp ?s) (cav-mp ?c))
    (increase (score ?s) (vp ?c))
    (when (not (long-term ?c)) (discarded ?c))
  )
)

(:action play-tactical-card-combat-red
  :agent red
  :parameters (?c - card ?s - side)
  :precondition (and
    (phase-combat)
    (in-hand ?c ?s)
    (card-type ?c tactical)
    (not (played ?c))
    (not (combat-card-played ?s))
  )
  :effect (and
    (played ?c)
    (not (in-hand ?c ?s))
    (combat-card-played ?s)
    (increase (score ?s) (vp ?c))
    (when (not (long-term ?c)) (discarded ?c))
  )
)

(:action play-tactical-card-combat-blue
  :agent blue
  :parameters (?c - card ?s - side)
  :precondition (and
    (phase-combat)
    (in-hand ?c ?s)
    (card-type ?c tactical)
    (not (played ?c))
    (not (combat-card-played ?s))
  )
  :effect (and
    (played ?c)
    (not (in-hand ?c ?s))
    (combat-card-played ?s)
    (increase (score ?s) (vp ?c))
    (when (not (long-term ?c)) (discarded ?c))
  )
)

;; 【不可落域】24.22 :: 手牌暗置与牌堆顺序在完全可观察的 MA-PDDL 中只是 in-hand/in-deck 状态谓词，不能阻止求解器推理 :: NOTICE 2.1
;; 【不可落域】24.23 :: 牌堆洗回/洗牌的隐藏随机观察不能由确定性 MA-PDDL 表达 :: NOTICE 2.1
;; 【不可落域】24.2 :: 洗牌与牌堆随机顺序为概率效果，MA-PDDL 确定性档不能表达（由 PPDDL/控制层承载） :: NOTICE 2.8
;; 【不可落域】24.3 :: 抓牌/卡牌阶段的自动流程与随机抽牌时点由控制层驱动 :: NOTICE 2.7
;; 【不可落域】24.8 :: 战斗阶段战术卡的具体随机结果与时点由控制层驱动 :: NOTICE 2.7
;; 【不可落域】24.39 :: 逐张卡牌的指示文本/长期效果需要自然语言翻译，PDDL 不能自动解释 :: NOTICE 2.9

;; 【规则】24.31/24.33/24.34/24.36 普通牌可打性：在手、未打出/未弃置、夜间只允许奖励卡、且本卡牌环节未打过牌；模式卡与战斗阶段战术卡走各自数值动作。
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：24.31/24.33/24.34/24.36 普通牌可打性：在手、未打出/未弃置、夜间只允许奖励卡、且本卡牌环节未打过牌；模式卡与战斗阶段战术卡走各自数值动作。
(:derived (normal-card-playable ?c - card ?s - side)
    (and
      (in-hand ?c ?s)
      (not (played ?c))
      (not (discarded ?c))
      (or (not (night)) (reward-card ?c))
      (not (card-played ?s))))

;; 【规则】24.2/24.3/24.31 洗牌与抓牌的随机性：PPDDL 只能枚举有限独立概率结果，本动作在卡牌环节枚举一枚 D6 骰面作为控制层抽取熵源；牌堆顺序/洗牌受 NOTICE §2.8 限制，由控制层维护。
;; 【方言】[随机] PPDDL
;; 【代码】
;; 规则主干：24.2/24.3/24.31 洗牌与抓牌的随机性：PPDDL 只能枚举有限独立概率结果，本动作在卡牌环节枚举一枚 D6 骰面作为控制层抽取熵源；牌堆顺序/洗牌受 NOTICE §2.8 限制，由控制层维护。
(:action roll-card-die
    :parameters ()
    :precondition (phase-card)
    :effect (probabilistic
      (/ 1 6) (roll-face r1 d1)
      (/ 1 6) (roll-face r2 d2)
      (/ 1 6) (roll-face r3 d3)
      (/ 1 6) (roll-face r4 d4)
      (/ 1 6) (roll-face r5 d5)
      (/ 1 6) (roll-face r6 d6)
    )
  )

;; 【规则】24.31/24.33 卡牌环节开始自动重置旧移动力与已打牌标记：PDDL+ 事件消费 phase-card-start（镜像数值版 begin-card-phase）。
;; 【方言】[连续] PDDL+
;; 【代码】
;; 规则主干：24.31/24.33 卡牌环节开始自动重置旧移动力与已打牌标记：PDDL+ 事件消费 phase-card-start（镜像数值版 begin-card-phase）。
(:event reset-card-phase
    :parameters (?s - side)
    :precondition (and (phase-card-start) (active ?s))
    :effect (and
      (not (phase-card-start))
      (not (card-played ?s))
      (not (card-mp-active ?s)))
  )

;; 【规则】24-cards 行动层 HTN（HDDL 1.0）：卡牌环节、抓牌、打牌、模式卡、战斗战术卡、弃牌
;; 【方言】[HDDL] 层次任务
;; 【代码】
;; 规则主干：24-cards 行动层 HTN（HDDL 1.0）：卡牌环节、抓牌、打牌、模式卡、战斗战术卡、弃牌
; ------------------------------------------------------------
; 24-cards — HDDL 1.0（:typing :hierarchy :negative-preconditions）
; 输入谓词（问题数据/控制层预计算）：in-hand、in-deck、card-play-allowed、card-mode、
;   card-tactical、reward-card、long-term、first-round。
; NOTICE §1.8 悬置：24.31/24.33/24.36 打牌次数与模式卡口径未定义，本域按普通牌每阶段 1 张、
;   模式卡与战斗战术卡独立计数保守表示。
; ------------------------------------------------------------
(define (domain napoleon-cards-hddl)
  (:requirements :typing :hierarchy :negative-preconditions)
  (:types
    side - object
    card - object
  )
  (:predicates
    (phase-card-start)
    (phase-card)
    (phase-card-end)
    (phase-combat)
    (phase-combat-start)
    (active ?s - side)
    (in-hand ?c - card ?s - side)
    (in-deck ?c - card)
    (card-played ?s - side)
    (card-mp-active ?s - side)
    (combat-card-played ?s - side)
    (played ?c - card)
    (discarded ?c - card)
    (reward-card ?c - card)
    (long-term ?c - card)
    (night)
    (first-round ?s - side)
    (card-mode ?c - card)
    (card-tactical ?c - card)
    (card-play-allowed ?c - card ?s - side)
    (card-effect-applied ?c - card ?s - side)
    (first-round-card-played ?s - side)
  )
  ;; 【不可落域】24.1 :: 卡牌自然语言效果不能由 HDDL 自动解释，逐卡效果由问题数据/控制层提供 :: NOTICE 2.9
  ;; 【不可落域】24.22 :: HDDL 完全可观察，手牌暗置不能表达对手不可知 :: NOTICE 2.1
  ;; 【不可落域】24.23 :: HDDL 完全可观察，牌堆洗回顺序不能表达对手不可知 :: NOTICE 2.1
  ;; 【不可落域】24.2 :: HDDL 无概率效果，洗牌随机顺序由控制层随机源与问题数据提供 :: NOTICE 2.8
  ;; 【不可落域】24.3 :: HDDL 无概率效果，抓牌顺序与牌堆随机由控制层随机源与问题数据提供 :: NOTICE 2.8
  ;; 【不可落域】24.36 :: 战斗阶段战术卡的触发时机依赖控制层阶段时序，HDDL 无事件引擎 :: NOTICE 2.7
  ;; 【不可落域】24.8 :: 各战斗阶段一张战术卡的重置时机依赖控制层阶段时序，HDDL 无事件引擎 :: NOTICE 2.7
  (:tasks
    (card-phase-begin ?s - side)
    (card-play-task ?c - card ?s - side)
    (card-mode-play-task ?c - card ?s - side)
    (card-draw-task ?c - card ?s - side)
    (tactical-card-task ?c - card ?s - side)
    (combat-card-phase-begin-task ?s - side)
    (card-discard-task ?c - card)
    (card-phase ?c - card ?s - side)
  )
  (:action begin-card-phase
    :parameters (?s - side)
    :precondition (and (phase-card-start) (active ?s))
    :effect (and
      (not (phase-card-start))
      (not (card-played ?s))
      (not (card-mp-active ?s))
    )
  )
  (:action play-card
    :parameters (?c - card ?s - side)
    :precondition (and
      (phase-card)
      (active ?s)
      (in-hand ?c ?s)
      (not (played ?c))
      (not (card-mode ?c))
      (not (card-played ?s))
      (card-play-allowed ?c ?s)
    )
    :effect (and
      (played ?c)
      (not (in-hand ?c ?s))
      (card-played ?s)
      (card-mp-active ?s)
      (card-effect-applied ?c ?s)
    )
  )
  (:action play-mode-card
    :parameters (?c - card ?s - side)
    :precondition (and
      (phase-card)
      (in-hand ?c ?s)
      (card-mode ?c)
      (not (played ?c))
      (not (night))
    )
    :effect (and
      (played ?c)
      (not (in-hand ?c ?s))
      (card-mp-active ?s)
      (card-effect-applied ?c ?s)
      (first-round-card-played ?s)
    )
  )
  (:action draw-card
    :parameters (?c - card ?s - side)
    :precondition (and
      (phase-card)
      (in-deck ?c)
      (not (in-hand ?c ?s))
      (not (played ?c))
    )
    :effect (and (not (in-deck ?c)) (in-hand ?c ?s))
  )
  (:action play-tactical-card-combat
    :parameters (?c - card ?s - side)
    :precondition (and
      (phase-combat)
      (in-hand ?c ?s)
      (card-tactical ?c)
      (not (played ?c))
      (not (combat-card-played ?s))
    )
    :effect (and
      (played ?c)
      (not (in-hand ?c ?s))
      (combat-card-played ?s)
      (card-effect-applied ?c ?s)
    )
  )
  (:action begin-combat-card-phase
    :parameters (?s - side)
    :precondition (and (phase-combat-start))
    :effect (not (combat-card-played ?s))
  )
  (:action discard-card
    :parameters (?c - card)
    :precondition (and
      (played ?c)
      (not (long-term ?c))
      (not (discarded ?c))
    )
    :effect (discarded ?c)
  )
  (:method m-begin-card-phase
    :parameters (?s - side)
    :task (card-phase-begin ?s)
    :precondition (and (phase-card-start) (active ?s))
    :ordered-subtasks (and (t1 (begin-card-phase ?s)))
  )
  (:method m-play-card
    :parameters (?c - card ?s - side)
    :task (card-play-task ?c ?s)
    :precondition (and
      (phase-card)
      (active ?s)
      (in-hand ?c ?s)
      (not (played ?c))
      (not (card-mode ?c))
      (not (card-played ?s))
      (card-play-allowed ?c ?s)
    )
    :ordered-subtasks (and (t1 (play-card ?c ?s)))
  )
  (:method m-play-mode-card
    :parameters (?c - card ?s - side)
    :task (card-mode-play-task ?c ?s)
    :precondition (and
      (phase-card)
      (in-hand ?c ?s)
      (card-mode ?c)
      (not (played ?c))
      (not (night))
    )
    :ordered-subtasks (and (t1 (play-mode-card ?c ?s)))
  )
  (:method m-draw-card
    :parameters (?c - card ?s - side)
    :task (card-draw-task ?c ?s)
    :precondition (and
      (phase-card)
      (in-deck ?c)
      (not (in-hand ?c ?s))
      (not (played ?c))
    )
    :ordered-subtasks (and (t1 (draw-card ?c ?s)))
  )
  (:method m-tactical-card
    :parameters (?c - card ?s - side)
    :task (tactical-card-task ?c ?s)
    :precondition (and
      (phase-combat)
      (in-hand ?c ?s)
      (card-tactical ?c)
      (not (played ?c))
      (not (combat-card-played ?s))
    )
    :ordered-subtasks (and (t1 (play-tactical-card-combat ?c ?s)))
  )
  (:method m-combat-card-phase-begin
    :parameters (?s - side)
    :task (combat-card-phase-begin-task ?s)
    :precondition (and (phase-combat-start))
    :ordered-subtasks (and (t1 (begin-combat-card-phase ?s)))
  )
  (:method m-discard-card
    :parameters (?c - card)
    :task (card-discard-task ?c)
    :precondition (and
      (played ?c)
      (not (long-term ?c))
      (not (discarded ?c))
    )
    :ordered-subtasks (and (t1 (discard-card ?c)))
  )
  (:method m-card-phase
    :parameters (?c - card ?s - side)
    :task (card-phase ?c ?s)
    :precondition (and
      (phase-card)
      (active ?s)
      (in-hand ?c ?s)
      (not (played ?c))
      (not (card-mode ?c))
      (not (card-played ?s))
      (card-play-allowed ?c ?s)
    )
    :subtasks (and
      (t1 (card-play-task ?c ?s))
      (t2 (card-discard-task ?c))
    )
    :ordering (and (< t1 t2))
  )
)

;; 【规则】24-cards — RDDL 2.0（IPPC 2011）自包含模型：卡牌环节/抓牌/打牌/模式卡/战斗战术卡（24.2-24.8；NOTICE 2.1/2.8）
;; 【方言】[随机] RDDL
;; 【代码】
// 规则主干：RDDL 2.0（IPPC 2011）自包含模型：卡牌环节/抓牌/打牌/模式卡/战斗战术卡（24.2-24.8；NOTICE 2.1/2.8）
// 24-cards — RDDL 2.0 (IPPC 2011) self-contained model
// source: domain/chapter/24-cards.rules.md
// 24.31-24.33 begin-card-phase: clears card-played(s) and card-mp-active(s) for
// the active side; draw-card moves one in-deck card into the hand.
// play-card (normal card): in-hand, not played/discarded, not a mode card,
// not night unless reward-card, and the side has not yet played a card in this
// card phase; it sets the side's inf/cav movement from the card, awards VP,
// discards unless long-term, and activates card-mp.
// play-mode-card: a mode card in hand during the card phase (not at night);
// it overwrites the side's first-turn movement (last mode card wins, 24.34).
// play-tactical-card-combat (24.36/24.8): at most one tactical card per side
// per combat phase; ignores card MP, awards VP; begin-combat-card-phase clears
// the combat-card-played flag.
// 24.33 constraint: at phase-card-end, a non-first-round active side must have
// card-played (the 'must play a card' normative rule; PDDL3 constraint in the
// source, state-action-constraint here).
// NOTICE §2.1: hands/deck are hidden information in the real game; RDDL is
// fully observable, so only public in-hand/in-deck/played/discarded state is
// encoded (hidden knowledge is carried by [认知]).
// NOTICE §2.8: the complete shuffle/random deck order is not modelled; a D6
// entropy roll-card-die is the control-layer source and deck order is data.
// NOTICE §1.8 悬置：24.31/24.33/24.36 第一回合模式卡与打牌义务/战斗阶段战术卡
// 的关系未定；本块按 24.33 的逐阶段 card-played、第一回合 first-round 例外、
// 战斗阶段独立的 combat-card-played 保守区分。
// NOTICE §5.1: card-type, mp, vp, long-term, reward-card, first-round, active
// and the deck/hand initial placement are problem data.
// 【不可落域】24.22 :: 手牌暗置/牌堆顺序是隐藏信息；RDDL 完全可观察，本块只编码公开的 in-hand/in-deck/played 状态，隐藏语义由 [认知] 承载 :: NOTICE 2.1
// 【不可落域】24.2 :: 洗牌与牌堆随机顺序的完整模型超出本块；以 roll-card-die 登记控制层 D6 熵源，牌序由控制层维护 :: NOTICE 2.8
domain cards-24 {
	requirements = { reward-deterministic };

	types {
		card : object;
		side : object;
		card-type : { @mode, @tactical, @game, @arrival, @march, @leader-card };
		die-face : { @d1, @d2, @d3, @d4, @d5, @d6 };
	};

	pvariables {
		card-type(card, card-type) : { non-fluent, bool, default = false };
		inf-mp(card) : { non-fluent, real, default = 0.0 };
		cav-mp(card) : { non-fluent, real, default = 0.0 };
		vp(card) : { non-fluent, real, default = 0.0 };
		long-term(card) : { non-fluent, bool, default = false };
		reward-card(card) : { non-fluent, bool, default = false };
		active(side) : { non-fluent, bool, default = false };
		first-round(side) : { non-fluent, bool, default = false };

		in-hand(card, side) : { state-fluent, bool, default = false };
		in-deck(card) : { state-fluent, bool, default = false };
		played(card) : { state-fluent, bool, default = false };
		discarded(card) : { state-fluent, bool, default = false };
		card-played(side) : { state-fluent, bool, default = false };
		combat-card-played(side) : { state-fluent, bool, default = false };
		card-mp-active(side) : { state-fluent, bool, default = false };
		side-inf-mp(side) : { state-fluent, real, default = 0.0 };
		side-cav-mp(side) : { state-fluent, real, default = 0.0 };
		score(side) : { state-fluent, real, default = 0.0 };
		phase-card : { state-fluent, bool, default = false };
		phase-card-start : { state-fluent, bool, default = false };
		phase-card-end : { state-fluent, bool, default = false };
		phase-combat : { state-fluent, bool, default = false };
		phase-combat-start : { state-fluent, bool, default = false };
		night : { state-fluent, bool, default = false };
		die-roll : { state-fluent, die-face, default = @d1 };

		begin-card-phase(side) : { action-fluent, bool, default = false };
		draw-card(card, side) : { action-fluent, bool, default = false };
		play-card(card, side) : { action-fluent, bool, default = false };
		play-mode-card(card, side) : { action-fluent, bool, default = false };
		play-tactical-card-combat(card, side) : { action-fluent, bool, default = false };
		begin-combat-card-phase : { action-fluent, bool, default = false };
		control-begin-card-start : { action-fluent, bool, default = false };
		control-end-card-phase : { action-fluent, bool, default = false };
		control-begin-combat : { action-fluent, bool, default = false };
		control-end-combat : { action-fluent, bool, default = false };
		control-set-night : { action-fluent, bool, default = false };
		control-clear-night : { action-fluent, bool, default = false };
		roll-card-die : { action-fluent, bool, default = false };
	};

	cpfs {
		in-hand'(?c, ?s) =
			if ( draw-card(?c, ?s) ) then KronDelta(true)
			else if ( play-card(?c, ?s) | play-mode-card(?c, ?s) | play-tactical-card-combat(?c, ?s) )
			then KronDelta(false)
			else KronDelta(in-hand(?c, ?s));

		in-deck'(?c) =
			if ( ( exists_{?s : side} [ draw-card(?c, ?s) ] ) ) then KronDelta(false)
			else KronDelta(in-deck(?c));

		played'(?c) =
			if ( ( exists_{?s : side} [ play-card(?c, ?s) | play-mode-card(?c, ?s) | play-tactical-card-combat(?c, ?s) ] ) )
			then KronDelta(true)
			else KronDelta(played(?c));

		discarded'(?c) =
			if ( ( exists_{?s : side} [ play-card(?c, ?s) | play-mode-card(?c, ?s) | play-tactical-card-combat(?c, ?s) ] ) ^ ~long-term(?c) )
			then KronDelta(true)
			else KronDelta(discarded(?c));

		card-played'(?s) =
			if ( begin-card-phase(?s) ) then KronDelta(false)
			else if ( ( exists_{?c : card} [ play-card(?c, ?s) ] ) ) then KronDelta(true)
			else KronDelta(card-played(?s));

		combat-card-played'(?s) =
			if ( begin-combat-card-phase ) then KronDelta(false)
			else if ( ( exists_{?c : card} [ play-tactical-card-combat(?c, ?s) ] ) ) then KronDelta(true)
			else KronDelta(combat-card-played(?s));

		card-mp-active'(?s) =
			if ( begin-card-phase(?s) ) then KronDelta(false)
			else if ( ( exists_{?c : card} [ play-card(?c, ?s) | play-mode-card(?c, ?s) ] ) ) then KronDelta(true)
			else KronDelta(card-mp-active(?s));

		// real-valued deterministic CPFs (plain expressions)
		side-inf-mp'(?s) =
			if ( begin-card-phase(?s) ) then 0.0
			else if ( ( exists_{?c : card} [ play-card(?c, ?s) | play-mode-card(?c, ?s) ] ) )
			then ( sum_{?c : card} [ if ( play-card(?c, ?s) | play-mode-card(?c, ?s) ) then inf-mp(?c) else 0.0 ] )
			else side-inf-mp(?s);

		side-cav-mp'(?s) =
			if ( begin-card-phase(?s) ) then 0.0
			else if ( ( exists_{?c : card} [ play-card(?c, ?s) | play-mode-card(?c, ?s) ] ) )
			then ( sum_{?c : card} [ if ( play-card(?c, ?s) | play-mode-card(?c, ?s) ) then cav-mp(?c) else 0.0 ] )
			else side-cav-mp(?s);

		score'(?s) =
			score(?s) + ( sum_{?c : card} [
				if ( play-card(?c, ?s) | play-mode-card(?c, ?s) | play-tactical-card-combat(?c, ?s) )
				then vp(?c) else 0.0
			] );

		phase-card-start' =
			if ( control-begin-card-start ) then KronDelta(true)
			else if ( ( exists_{?s : side} [ begin-card-phase(?s) ] ) ) then KronDelta(false)
			else KronDelta(phase-card-start);
		phase-card' =
			if ( ( exists_{?s : side} [ begin-card-phase(?s) ] ) ) then KronDelta(true)
			else if ( control-end-card-phase | control-begin-combat ) then KronDelta(false)
			else KronDelta(phase-card);
		phase-card-end' =
			if ( control-end-card-phase ) then KronDelta(true)
			else if ( control-begin-card-start | control-begin-combat ) then KronDelta(false)
			else KronDelta(phase-card-end);
		phase-combat' =
			if ( control-begin-combat ) then KronDelta(true)
			else if ( control-end-combat ) then KronDelta(false)
			else KronDelta(phase-combat);
		phase-combat-start' =
			if ( control-begin-combat ) then KronDelta(true)
			else if ( control-end-combat ) then KronDelta(false)
			else KronDelta(phase-combat-start);

		night' =
			if ( control-set-night ) then KronDelta(true)
			else if ( control-clear-night ) then KronDelta(false)
			else KronDelta(night);

		die-roll' =
			if ( roll-card-die )
			then Discrete(die-face, @d1 : 1/6, @d2 : 1/6, @d3 : 1/6,
			                        @d4 : 1/6, @d5 : 1/6, @d6 : 1/6)
			else KronDelta(die-roll);
	};

	state-action-constraints {
		// 24.31-24.33 begin-card-phase
		forall_{?s : side} [ begin-card-phase(?s) => phase-card-start ^ active(?s) ];

		// 24.3 draw-card
		forall_{?c : card, ?s : side} [
			draw-card(?c, ?s) => phase-card ^ in-deck(?c) ^ ~in-hand(?c, ?s) ^ ~played(?c)
		];

		// 24.33 play-card (normal card; not a mode card; night only reward cards)
		forall_{?c : card, ?s : side} [
			play-card(?c, ?s) =>
				phase-card ^ in-hand(?c, ?s) ^ ~played(?c) ^ ~card-type(?c, @mode) ^
				~discarded(?c) ^ ~card-played(?s) ^ ( ~night | reward-card(?c) )
		];

		// 24.34/24.31 play-mode-card
		forall_{?c : card, ?s : side} [
			play-mode-card(?c, ?s) =>
				phase-card ^ in-hand(?c, ?s) ^ card-type(?c, @mode) ^ ~played(?c) ^ ~night
		];

		// 24.36/24.8 play-tactical-card-combat
		forall_{?c : card, ?s : side} [
			play-tactical-card-combat(?c, ?s) =>
				phase-combat ^ in-hand(?c, ?s) ^ card-type(?c, @tactical) ^
				~played(?c) ^ ~combat-card-played(?s)
		];

		// 24.8 begin-combat-card-phase
		begin-combat-card-phase => phase-combat-start;

		control-begin-card-start => ~phase-card-start;
		control-end-card-phase => phase-card ^ ~phase-card-end;
		control-begin-combat => ~phase-combat;
		control-end-combat => phase-combat;
		control-set-night => ~night;
		control-clear-night => night;

		// 24.33/24.35: non-first-round active side must have played a card by card-phase end
		forall_{?s : side} [
			( phase-card-end ^ active(?s) ^ ~first-round(?s) ) => card-played(?s)
		];

		// invariants: played and in-hand are exclusive (the card is out of hand once played)
		forall_{?c : card, ?s : side} [ ~( played(?c) ^ in-hand(?c, ?s) ) ];
	};

	reward = ( if ( ( exists_{?c : card, ?s : side} [
		play-card(?c, ?s) | play-mode-card(?c, ?s) | play-tactical-card-combat(?c, ?s)
	] ) ) then 1 else 0 );
}

non-fluents cards-24-nf {
	domain = cards-24;
	objects {
		card : { c-mode, c-tac, c-game, c-reward };
		side : { red, blue };
	};
	non-fluents {
		card-type(c-mode, @mode);
		card-type(c-tac, @tactical);
		card-type(c-game, @game);
		card-type(c-reward, @tactical);
		inf-mp(c-mode) = 2.0;
		cav-mp(c-mode) = 4.0;
		vp(c-mode) = 0.0;
		inf-mp(c-tac) = 0.0;
		cav-mp(c-tac) = 0.0;
		vp(c-tac) = 2.0;
		inf-mp(c-game) = 0.0;
		cav-mp(c-game) = 0.0;
		vp(c-game) = 1.0;
		inf-mp(c-reward) = 0.0;
		cav-mp(c-reward) = 0.0;
		vp(c-reward) = 1.0;
		reward-card(c-reward);
		active(red);
		first-round(red);
		first-round(blue);
	};
}

instance cards-24-pilot {
	domain = cards-24;
	non-fluents = cards-24-nf;
	init-state {
		in-deck(c-mode) = true;
		in-deck(c-tac) = true;
		in-deck(c-game) = true;
		in-hand(c-reward, red) = true;
		in-hand(c-mode, red) = true;
		card-played(red) = false;
		card-played(blue) = false;
		combat-card-played(red) = false;
		combat-card-played(blue) = false;
		card-mp-active(red) = false;
		card-mp-active(blue) = false;
		side-inf-mp(red) = 0.0;
		side-cav-mp(red) = 0.0;
		score(red) = 0.0;
		score(blue) = 0.0;
		phase-card-start = true;
		phase-card = false;
		phase-card-end = false;
		phase-combat = false;
		phase-combat-start = false;
		night = false;
		die-roll = @d1;
	};
	max-nondef-actions = 1;
	horizon = 6;
	discount = 1.0;
}
