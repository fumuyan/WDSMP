; ============================================================
; 《拿破仑的孤注一掷》卡牌 07「拿破仑皇帝」—— PDDL 2.2
;
; 卡面（将领卡牌 4/6，-1 分数，牌堆 ①）：
;   在打出这张卡牌的玩家回合：
;   拿破仑可以指挥其指挥范围内的任意（一个或多个）己方编制的最多
;   5 个单位。
;   拿破仑指挥范围内的任意两个己方堆叠在近战结算时使敌方领军单位
;   的主动值减 1。
;   拿破仑的战斗力比列移修正（见 11.4）不生效。
;
; 规则接口：
;   24.x 将领卡牌；6.4 指挥范围；6.1/6.2 指挥；10.x/11.x 近战与
;   战斗力比列移；11.4 拿破仑的列移修正。
;
; 建模约定：
;   - 打出卡：-1 分，置 napoleon-command-active / napoleon-melee-mod /
;     napoleon-shift-disabled，命令预算 napoleon-cp-used 清零。
;   - napoleon-command-unit：每次指挥一个范围内单位，预算 <=5；不要求
;     同编制（卡面“任意一个或多个己方编制”）。
;   - 近战修正：napoleon-melee-ready 派生检查“拿破仑 + 两个不同格的
;     己方单位都在其指挥范围内”；10.x 用该派生给敌方领军单位 AV -1。
;   - 11.4 的列移：napoleon-shift-disabled 为真时 11.x 忽略拿破仑修正。
;   - 效果只在本玩家回合：end-napoleon-turn 在 turn-end 清三个标志。
; ============================================================
(define (domain napoleon-card-07-emperor-napoleon)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :existential-preconditions :equality :derived-predicates
  )
  (:types
    side card card-type unit hex - object
  )
  (:constants
    leader-card - card-type
  )
  (:predicates
    ; ---- 卡牌与回合 ----
    (in-hand ?c - card ?s - side)
    (card-type ?c - card ?t - card-type)
    (played ?c - card)
    (phase-command ?s - side)
    (turn-end ?s - side)
    ; ---- 拿破仑与指挥 ----
    (unit-side ?u - unit ?s - side)
    (leader ?u - unit)
    (napoleon ?u - unit)
    (at ?u - unit ?h - hex)
    (in-command ?u - unit)
    (in-command-range ?n - unit ?u - unit)
    ; ---- 本卡生效标志 ----
    (napoleon-command-active ?s - side)
    (napoleon-melee-mod ?s - side)
    (napoleon-shift-disabled ?s - side)
    ; ---- 派生：近战修正条件 ----
    (napoleon-melee-ready ?s - side)
  )
  (:functions
    (inf-mp ?c - card)      ; 24.4：卡牌顶部步兵移动力 4
    (cav-mp ?c - card)      ; 24.4：卡牌顶部骑兵移动力 6
    (vp ?c - card)          ; 24.23：胜利点数 -1
    (deck-count ?c - card)  ; 牌堆中的数量 1
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (score ?s - side)
    (napoleon-cp-used ?s - side)  ; 本卡已指挥的单位数，上限 5
  )

  ; ----------------------------------------------------------
  ; 近战修正条件：拿破仑 + 两个不同格的己方单位都在其指挥范围内
  ; ----------------------------------------------------------
  (:derived (napoleon-melee-ready ?s - side)
    (and
      (napoleon-melee-mod ?s)
      (exists (?n ?u1 ?u2 - unit ?h1 ?h2 - hex)
        (and (napoleon ?n) (unit-side ?n ?s)
             (unit-side ?u1 ?s) (unit-side ?u2 ?s)
             (at ?u1 ?h1) (at ?u2 ?h2)
             (not (= ?h1 ?h2))
             (in-command-range ?n ?u1)
             (in-command-range ?n ?u2)))))

  ; ----------------------------------------------------------
  ; 打出卡牌 07：-1 分，开本回合三个修正
  ; ----------------------------------------------------------
  (:action play-leader-card-07
    :parameters (?c - card ?s - side ?n - unit)
    :precondition (and
      (phase-command ?s)
      (in-hand ?c ?s)
      (card-type ?c leader-card)
      (not (played ?c))
      (napoleon ?n)
      (leader ?n)
      (unit-side ?n ?s))
    :effect (and
      (played ?c)
      (increase (score ?s) (vp ?c))
      ; 24.4：卡牌顶部 4/6 移动力（与其他卡一致地赋给该方）
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (napoleon-command-active ?s)
      (napoleon-melee-mod ?s)
      (napoleon-shift-disabled ?s)
      (assign (napoleon-cp-used ?s) 0))
  )

  ; ----------------------------------------------------------
  ; 拿破仑直接指挥一个范围内单位：最多 5 个
  ; ----------------------------------------------------------
  (:action napoleon-command-unit
    :parameters (?n - unit ?u - unit ?s - side)
    :precondition (and
      (napoleon-command-active ?s)
      (napoleon ?n)
      (unit-side ?n ?s)
      (unit-side ?u ?s)
      (not (= ?u ?n))
      (in-command-range ?n ?u)
      (not (in-command ?u))
      (< (napoleon-cp-used ?s) 5))
    :effect (and
      (in-command ?u)
      (increase (napoleon-cp-used ?s) 1))
  )

  ; ----------------------------------------------------------
  ; 本玩家回合结束：清本卡三个标志
  ; ----------------------------------------------------------
  (:action end-napoleon-turn
    :parameters (?s - side)
    :precondition (and
      (turn-end ?s)
      (napoleon-command-active ?s))
    :effect (and
      (not (napoleon-command-active ?s))
      (not (napoleon-melee-mod ?s))
      (not (napoleon-shift-disabled ?s)))
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. 指挥范围：in-command-range 由 6.4 的地图几何预计算（统帅 4 格）；
;    本域只检查该静态事实。
; 2. “任意一个或多个己方编制”：napoleon-command-unit 不加同编制限制，
;    只要求 unit-side 与 in-command-range。
; 3. “任意两个己方堆叠”：napoleon-melee-ready 找两个不同格的在范围内
;    己方单位；10.x 的近战结算用该派生给敌方领军单位 AV -1。
; 4. “11.4 列移不生效”：napoleon-shift-disabled 为真时 11.x 跳过拿破仑
;    的列移修正；本域只置标志。
; 5. 本卡效果持续到本玩家回合结束：end-napoleon-turn 在 turn-end 清
;    三个标志；命令预算随之作废。
; ============================================================
