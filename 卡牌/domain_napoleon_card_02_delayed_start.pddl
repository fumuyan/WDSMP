; ============================================================
; 《拿破仑的孤注一掷》卡牌 02「推迟开始 ★」—— PDDL 2.2
;
; 卡面（模式卡牌 2/3，+1 分数，牌堆 ①，★ 长期生效）：
;   你的统帅在被唤醒之前不能移动或传达命令。在己方指挥阶段为每名
;   统帅掷一颗骰子。处于以下情况的统帅将被唤醒：
;   1. 掷骰点数为 1；或
;   2. 如果有一名已唤醒的己方统帅移动进入或经过睡眠中的统帅所在格；或
;   3. 如果有任何敌方单位与该统帅 10 格范围内的己方单位接触。
;   在每个指挥阶段开始时掷骰。每过一回合，从掷骰点数中额外减 1。
;   在游戏过程中进场的统帅不需遵守推迟开始卡牌。
;
; 规则接口：
;   24.38 ★ 长期生效卡；24.31/24.52 第一回合模式卡按点数升序打出；
;   24.4 卡牌移动力；24.23 胜利点数；2.0 回合/指挥阶段；6.x 传达
;   命令；7.0 移动；9.0/10.0 接触。
;
; 建模约定：
;   - 掷骰用 :probabilistic：第 t 个指挥阶段的唤醒概率为 min(t,6)/6，
;     由 (wake-threshold ?s) 表示 t（初始 1，回合结束 +1，上限 6）。
;     第 6 回合起必醒，另设 wake-by-roll-auto，避免 0 概率分支。
;   - “进入/经过睡眠统帅格”：“进入”用同格检查，“经过”用 7.0 移动
;     置入的 (awake-general-visit ?g) 触发事实。
;   - “敌方单位与 10 格内己方单位接触”用 (contact ?e ?u) +
;     (within-10 ?g ?u) 表达；within-10 由地图预计算。
;   - 进场豁免：play 只给打出时已在地图上的统帅加 sleeping；之后进场
;     的统帅不会被打上标记。
; ============================================================
(define (domain napoleon-card-02-delayed-start)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :disjunctive-preconditions :existential-preconditions
    :universal-preconditions :conditional-effects :equality
    :probabilistic-effects
  )
  (:types
    side card card-type unit hex - object
  )
  (:constants
    mode - card-type
  )
  (:predicates
    ; ---- 卡牌与回合 ----
    (in-hand ?c - card ?s - side)
    (card-type ?c - card ?t - card-type)
    (played ?c - card)
    (mode-card-step)
    (long-term ?c - card)
    ; ---- 统帅与睡眠状态 ----
    (leader ?g - unit)
    (unit-side ?u - unit ?s - side)
    (enemy-of ?e - unit ?s - side)
    (sleeping ?g - unit)
    (delayed-start ?s - side)
    ; ---- 地图与接触 ----
    (at ?u - unit ?h - hex)
    (phase-command ?s - side)
    (turn-end ?s - side)
    (contact ?e - unit ?u - unit)
    (within-10 ?g - unit ?u - unit)
    (awake-general-visit ?g - unit)
    (rolled ?g - unit)
  )
  (:functions
    (inf-mp ?c - card)      ; 24.4：卡牌顶部步兵移动力 2
    (cav-mp ?c - card)      ; 24.4：卡牌顶部骑兵移动力 3
    (vp ?c - card)          ; 24.23：胜利点数 +1
    (deck-count ?c - card)  ; 牌堆中的数量 1
    (mode-rank ?c - card)   ; 24.52：模式卡点数 2
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (score ?s - side)
    (wake-threshold ?s - side)  ; 已过回合数 t，上限 6
  )

  ; ----------------------------------------------------------
  ; 打出卡牌 02：本回合在场的己方统帅进入睡眠
  ; ----------------------------------------------------------
  (:action play-mode-card-02
    :parameters (?c - card ?s - side)
    :precondition (and
      (mode-card-step)
      (in-hand ?c ?s)
      (card-type ?c mode)
      (not (played ?c))
      ; 24.52：按点数升序，不能跳过点数更小的未打出模式卡
      (not (exists (?c2 - card)
             (and (in-hand ?c2 ?s)
                  (card-type ?c2 mode)
                  (not (played ?c2))
                  (< (mode-rank ?c2) (mode-rank ?c)))))
    )
    :effect (and
      (played ?c)
      (increase (score ?s) (vp ?c))
      ; 24.4 / 24.53：本卡移动力生效；后打的模式卡覆盖
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (delayed-start ?s)
      (assign (wake-threshold ?s) 1)
      ; 只给打出时已在地图上的己方统帅加睡眠标记；之后进场的豁免
      (forall (?g - unit ?h - hex)
        (when (and (leader ?g) (unit-side ?g ?s) (at ?g ?h))
          (sleeping ?g)))
    )
  )

  ; ----------------------------------------------------------
  ; 唤醒 1：指挥阶段掷骰（t = 1..5，概率 t/6）
  ; ----------------------------------------------------------
  (:action wake-by-roll
    :parameters (?g - unit ?s - side)
    :precondition (and
      (phase-command ?s)
      (delayed-start ?s)
      (sleeping ?g)
      (leader ?g)
      (unit-side ?g ?s)
      (not (rolled ?g))
      (< (wake-threshold ?s) 6)
    )
    :effect (probabilistic
      (/ (wake-threshold ?s) 6)
      (and (not (sleeping ?g)) (rolled ?g))
      (- 1 (/ (wake-threshold ?s) 6))
      (and (rolled ?g)))
  )

  ; ----------------------------------------------------------
  ; 唤醒 1'：第 6 回合起必醒（掷骰 - (t-1) <= 1）
  ; ----------------------------------------------------------
  (:action wake-by-roll-auto
    :parameters (?g - unit ?s - side)
    :precondition (and
      (phase-command ?s)
      (delayed-start ?s)
      (sleeping ?g)
      (leader ?g)
      (unit-side ?g ?s)
      (not (rolled ?g))
      (>= (wake-threshold ?s) 6)
    )
    :effect (and (not (sleeping ?g)) (rolled ?g))
  )

  ; ----------------------------------------------------------
  ; 唤醒 2：已唤醒的己方统帅进入/经过睡眠统帅所在格
  ; ----------------------------------------------------------
  (:action wake-by-awake-general
    :parameters (?g - unit ?s - side)
    :precondition (and
      (delayed-start ?s)
      (sleeping ?g)
      (leader ?g)
      (unit-side ?g ?s)
      (or
        ; 当前同格（“进入”）
        (exists (?a - unit ?h - hex)
          (and (leader ?a) (unit-side ?a ?s)
               (not (sleeping ?a))
               (at ?a ?h) (at ?g ?h)))
        ; 7.0 移动置入的“经过”触发事实
        (awake-general-visit ?g)))
    :effect (not (sleeping ?g))
  )

  ; ----------------------------------------------------------
  ; 唤醒 3：敌方单位与 10 格内己方单位接触
  ; ----------------------------------------------------------
  (:action wake-by-enemy-contact
    :parameters (?g - unit ?s - side)
    :precondition (and
      (delayed-start ?s)
      (sleeping ?g)
      (leader ?g)
      (unit-side ?g ?s)
      (exists (?e ?u - unit)
        (and (enemy-of ?e ?s)
             (unit-side ?u ?s)
             (contact ?e ?u)
             (within-10 ?g ?u))))
    :effect (not (sleeping ?g))
  )

  ; ----------------------------------------------------------
  ; 回合结束：掷骰减值的额外 +1（上限 6），清本阶段掷骰标记
  ; ----------------------------------------------------------
  (:action advance-wake-threshold
    :parameters (?s - side)
    :precondition (and
      (delayed-start ?s)
      (turn-end ?s)
    )
    :effect (and
      (when (< (wake-threshold ?s) 6)
        (increase (wake-threshold ?s) 1))
      (forall (?g - unit)
        (when (and (leader ?g) (unit-side ?g ?s))
          (not (rolled ?g)))))
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. “每过一回合，从掷骰点数中额外减 1”：wake-threshold 表示已过
;    回合数 t，掷骰等价于“调整后点数 <= 1”，即原点数 <= t，概率
;    t/6；t 由 advance-wake-threshold 在回合结束递增，上限 6。
; 2. “经过睡眠统帅格”：awake-general-visit 由 7.0 移动动作在移动
;    路径经过该格时置入；本域只消费这个触发事实，不重复实现移动。
; 3. “接触”与“10 格内”：contact 由 9.0/10.0 的接触/战斗动作置入，
;    within-10 由地图几何预计算（与 in-range4 同一做法）。
; 4. “不能移动或传达命令”：6.x/7.0 的动作前置需加
;    (not (sleeping ?g))；本域只维护 sleeping 状态。
; 5. ★ 长期生效：卡牌不弃置，delayed-start 保持；每个统帅醒来后
;    只是不再受 sleeping 限制。
; ============================================================
