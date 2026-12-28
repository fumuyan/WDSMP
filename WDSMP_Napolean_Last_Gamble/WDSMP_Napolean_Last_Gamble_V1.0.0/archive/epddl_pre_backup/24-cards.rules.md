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
  )

;; 【规则】24-cards 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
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
(:action begin-combat-card-phase
    :parameters ()
    :precondition (phase-combat-start)
    :effect (forall (?s - side) (not (combat-card-played ?s)))
  )

;; 【规则】24-cards constraints — 24.33/24.35：非第一回合，每个己方卡牌环节必须打出一张牌； / phase-card-end 由控制层在该玩家准备结束卡牌环节时置真。
;; 【方言】[约束] PDDL3
;; 【代码】
(:constraints
    (and
      (always
        (imply (phase-card-end)
          (forall (?s - side)
            (imply (and (active ?s) (not (first-round ?s)))
                   (card-played ?s)))))))
