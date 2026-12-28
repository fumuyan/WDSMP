; ============================================================
; 《拿破仑的孤注一掷》卡牌 10「间谍带回敌营的消息」—— PDDL 2.2
;
; 卡面（游戏卡牌 4/6，0 分数，牌堆 ①）：
;   敌方玩家将所有手牌面朝下放置。
;   你可以选择查看其中两张卡牌或任意三个敌方堆叠。
;
; 规则接口：
;   24.x 游戏卡牌；24.4 卡牌移动力；24.23 胜利点数（本卡 0）；
;   隐藏信息（面朝下的敌方手牌/堆叠）。
;
; 建模约定：
;   - “查看两张卡牌 / 三个堆叠”是二选一：两个 play 动作共享
;     (not (played ?c))，先打出的那个置 played，另一个不能再选。
;   - 敌方手牌面朝下：play 时对 (in-hand ?c2 ?t) 全量置 face-down。
;   - 查看上限：卡牌模式 spy-cards-used < 2，堆叠模式
;     spy-stacks-used < 3。
;   - revealed-to / inspected 是“已知信息”的代理事实（PDDL 不建模
;     知识本身）；真正信息由对局中面朝下的牌/堆叠给出。
; ============================================================
(define (domain napoleon-card-10-spy-message)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :disjunctive-preconditions :existential-preconditions
    :conditional-effects
  )
  (:types
    side card card-type hex - object
  )
  (:constants
    game - card-type
  )
  (:predicates
    ; ---- 卡牌与回合 ----
    (in-hand ?c - card ?s - side)
    (card-type ?c - card ?t - card-type)
    (played ?c - card)
    (phase-card ?s - side)
    ; ---- 敌我 ----
    (enemy-side ?s - side ?t - side)
    ; ---- 隐藏信息 ----
    (face-down ?c - card)
    (spy-cards ?s - side)
    (spy-stacks ?s - side)
    (revealed-to ?c - card ?s - side)
    (enemy-stack ?h - hex ?s - side)
    (inspected ?h - hex ?s - side)
  )
  (:functions
    (inf-mp ?c - card)      ; 24.4：卡牌顶部步兵移动力 4
    (cav-mp ?c - card)      ; 24.4：卡牌顶部骑兵移动力 6
    (vp ?c - card)          ; 24.23：胜利点数 0
    (deck-count ?c - card)  ; 牌堆中的数量 1
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (score ?s - side)
    (spy-cards-used ?s - side)   ; 已查看手牌数，上限 2
    (spy-stacks-used ?s - side)  ; 已查看堆叠数，上限 3
  )

  ; ----------------------------------------------------------
  ; 打出卡牌 10（卡牌模式）：敌方手牌面朝下，准备查看 2 张
  ; ----------------------------------------------------------
  (:action play-game-card-10-cards
    :parameters (?c - card ?s - side ?t - side)
    :precondition (and
      (phase-card ?s)
      (in-hand ?c ?s)
      (card-type ?c game)
      (not (played ?c))
      (enemy-side ?s ?t)
    )
    :effect (and
      (played ?c)
      (increase (score ?s) (vp ?c))
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (forall (?c2 - card)
        (when (and (in-hand ?c2 ?t) (enemy-side ?s ?t))
          (face-down ?c2)))
      (spy-cards ?s)
      (assign (spy-cards-used ?s) 0)
    )
  )

  ; ----------------------------------------------------------
  ; 打出卡牌 10（堆叠模式）：敌方手牌面朝下，准备查看 3 个堆叠
  ; ----------------------------------------------------------
  (:action play-game-card-10-stacks
    :parameters (?c - card ?s - side ?t - side)
    :precondition (and
      (phase-card ?s)
      (in-hand ?c ?s)
      (card-type ?c game)
      (not (played ?c))
      (enemy-side ?s ?t)
    )
    :effect (and
      (played ?c)
      (increase (score ?s) (vp ?c))
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (forall (?c2 - card)
        (when (in-hand ?c2 ?t)
          (face-down ?c2)))
      (spy-stacks ?s)
      (assign (spy-stacks-used ?s) 0)
    )
  )

  ; ----------------------------------------------------------
  ; 查看一张敌方手牌：上限 2
  ; ----------------------------------------------------------
  (:action inspect-enemy-card
    :parameters (?c2 - card ?s - side ?t - side)
    :precondition (and
      (spy-cards ?s)
      (enemy-side ?s ?t)
      (in-hand ?c2 ?t)
      (face-down ?c2)
      (< (spy-cards-used ?s) 2)
      (not (revealed-to ?c2 ?s))
    )
    :effect (and
      (revealed-to ?c2 ?s)
      (increase (spy-cards-used ?s) 1)
    )
  )

  ; ----------------------------------------------------------
  ; 查看一个敌方堆叠：上限 3
  ; ----------------------------------------------------------
  (:action inspect-enemy-stack
    :parameters (?h - hex ?s - side ?t - side)
    :precondition (and
      (spy-stacks ?s)
      (enemy-side ?s ?t)
      (enemy-stack ?h ?t)
      (< (spy-stacks-used ?s) 3)
      (not (inspected ?h ?s))
    )
    :effect (and
      (inspected ?h ?s)
      (increase (spy-stacks-used ?s) 1)
    )
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. “查看”是信息，不是棋盘状态变化；revealed-to/inspected 是本域
;    给规划层用的“已知”代理事实，真正的面朝下牌/堆叠由对局道具给出。
; 2. “敌方手牌面朝下”：face-down 由 play 全量设置；若某张牌已面朝下，
;    重复置位无副作用。
; 3. 二选一：卡牌模式的 play 与堆叠模式的 play 都要求 (not (played ?c))，
;    先打出的那个把 played 置位。
; 4. 上限：查看手牌 <=2、查看堆叠 <=3；超出后相应 inspect 动作前置失败。
; 5. 4/6 与 0 分：4/6 按卡面数据赋给该方移动力；0 分不减分。
; ============================================================
