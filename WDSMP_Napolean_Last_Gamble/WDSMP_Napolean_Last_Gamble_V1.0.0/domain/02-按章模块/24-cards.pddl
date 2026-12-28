; ============================================================
; 《拿破仑的孤注一掷》按章模块：cards（从基准 domain.pddl 重新输出）
; ============================================================
(define (domain napoleon-cards)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :disjunctive-preconditions :existential-preconditions
    :universal-preconditions :conditional-effects :equality
    :derived-predicates :probabilistic-effects :constraints
  )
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
    (card-type ?c - card ?t - card-type)
    (discarded ?c - card)
    (in-hand ?c - card ?s - side)
    (long-term ?c - card)
    (phase-card)
    (phase-combat)
    (played ?c - card)
  )
  (:functions
    (cav-mp ?c - card)
    (inf-mp ?c - card)
    (score ?s - side)
    (side-cav-mp ?s - side)
    (side-inf-mp ?s - side)
    (vp ?c - card)
  )
; ============================================================
; 《拿破仑的孤注一掷》24 加入卡牌 —— PDDL 2.1
;
; 24 有一条动作型规则：
;   r24.35/24.36 打出卡牌（a = <play-card>）
; 24.31–24.33 的抓牌是自动的（从牌堆顶抓），不是玩家可选动作；
; 24.4 的卡牌移动力、24.5 的模式卡、24.6/24.7 的卡牌类型是动作的效果/数据。
;
; 卡牌本身是数据：类型、移动力（步/骑）、胜利点数、事件，用静态谓词/函数
; 表示；play-card 只做“打出 + 应用移动力 + 计分 + 标记”，事件效果按卡牌
; 类型另加条件效果（本域给出骨架）。
; ============================================================
  ; 规则 r24.3.5.1
  (:action play-card
    :parameters (?c - card ?s - side)
    :precondition (and
      (in-hand ?c ?s)
      (not (played ?c))
      (or
        (phase-card)
        (and (phase-combat) (card-type ?c tactical)))
    )
    :effect (and
      (played ?c)
      ; 24.37：效果持续到下一个己方卡牌环节（帧条件由链维护）
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (increase (score ?s) (vp ?c))
      ; 24.38：长期生效卡（★）放地图边缘，效果持续到结束
      (when (long-term ?c) (not (discarded ?c)))
    )
  )

  ; ---------- 24.52：打出模式卡（第一回合，按点数升序） ----------
  ; 规则 r24.5.2.1
  (:action play-mode-card
    :parameters (?c - card ?s - side)
    :precondition (and
      (phase-card)
      (in-hand ?c ?s)
      (card-type ?c mode)
      (not (played ?c))
    )
    :effect (and
      (played ?c)
      (increase (score ?s) (vp ?c))
    )
  )

; ============================================================
; 接口与边界：
;   24.3 抓牌：卡牌环节从主牌堆顶抓牌，自动，不是可选动作；24.33 每人每个
;     己方卡牌环节必须打出 1 张（例外 24.36）。
;   24.4 卡牌移动力：`inf-mp`/`cav-mp` 是卡牌顶部 4/6 的值，打出后适用于
;     己方所有单位直到下一次抓牌；轻骑兵额外 +1；24.41 将领与侦骑始终用
;     算子印刷移动力，不受卡牌限制——7 的接口。
;   24.31 第一回合模式卡：双方从模式牌堆抓指定数量，先手先打、后手后打，
;     未使用的放一边移出游戏；24.52 按点数升序打出；24.53 最后一张模式卡
;     决定该方第一回合移动力。
;   24.36 战术卡：可在己方/敌方战斗阶段打出；在卡牌环节打出时用 4/6 移动力
;     并忽略事件。
;   24.37 生效回合：效果在被打出的阶段生效，持续到下一个己方卡牌环节；
;     24.38 长期生效卡（★）持续到游戏结束/被敌方视线发现/掷骰决定。
;   24.39 侦骑与将领：除非明确提到，侦骑与将领忽略卡牌指示；将领忽略模式卡
;     （卡 2“推迟开始”除外）。
;   24.23 弃牌与胜利点：使用后正面朝上放弃牌堆；每天结束记录当日打出的
;     胜利点数；夜晚 AM 结算净胜利点后洗回主牌堆；候补增援进场卡永久移出。
; ============================================================
)
