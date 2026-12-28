; ============================================================
; 《拿破仑的孤注一掷》卡牌 23「苏尔特元帅 ★」—— PDDL 2.2
;
; 卡面（将领卡牌 4/6，-2 分数，牌堆 ①，★）：
;   额外指挥：在当前回合和接下来的 2 个回合，拿破仑的指挥值加 1。
;   额外行军命令：立即对同一张地图上的任一部队生效。
;   或者：不使用以上效果，使用苏尔特算子代替（并移除）格鲁希或奈伊。
;
; 规则接口：
;   6.1 指挥值；20.0 行军命令；6.4 指挥范围；24.4 卡牌移动力；
;   24.23 胜利点数（本卡 -2）。
;
; 建模约定：
;   - 两种用法互斥：play-leader-card-23a（额外指挥 + 额外行军）与
;     play-leader-card-23b（苏尔特替换格鲁希/奈伊）；played 保证只能
;     选一个。
;   - 额外指挥：置 napoleon-cp-bonus + bonus-turns = 3；6.1 的指挥值
;     分配读取该标志；advance-soult-turn 在回合结束递减，归零清除。
;   - 额外行军：issue-soult-extra-march 立即给同一地图上任一部队置
;     extra-march-order；20.0 的 issue-march-order 读取该标志。
;   - 替换：与卡 20 相同——旧将领 off-map + removed，苏尔特从场外
;     放到旧将领所在格。
; ============================================================
(define (domain napoleon-card-23-soult)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :disjunctive-preconditions :existential-preconditions
    :equality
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
    ; ---- 将领与地图 ----
    (unit-side ?u - unit ?s - side)
    (leader ?u - unit)
    (napoleon ?u - unit)
    (grouchy ?u - unit)
    (ney ?u - unit)
    (soult ?u - unit)
    (at ?u - unit ?h - hex)
    (off-map ?u - unit)
    (removed ?u - unit)
    ; ---- 模式 A：额外指挥/额外行军 ----
    (napoleon-cp-bonus ?s - side)
    (soult-extra-march ?s - side)
    (extra-march-order ?u - unit)
    ; ---- 模式 B：替换 ----
    (replaced ?s - side)
  )
  (:functions
    (inf-mp ?c - card)      ; 24.4：卡牌顶部步兵移动力 4
    (cav-mp ?c - card)      ; 24.4：卡牌顶部骑兵移动力 6
    (vp ?c - card)          ; 24.23：胜利点数 -2
    (deck-count ?c - card)  ; 牌堆中的数量 1
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (score ?s - side)
    (bonus-turns ?s - side) ; 额外指挥剩余回合数
  )

  ; ----------------------------------------------------------
  ; 模式 A：额外指挥（3 回合）+ 额外行军命令
  ; ----------------------------------------------------------
  (:action play-leader-card-23a
    :parameters (?c - card ?s - side ?n - unit)
    :precondition (and
      (phase-command ?s)
      (in-hand ?c ?s)
      (card-type ?c leader-card)
      (not (played ?c))
      (napoleon ?n)
      (leader ?n)
      (unit-side ?n ?s)
    )
    :effect (and
      (played ?c)
      (increase (score ?s) (vp ?c))
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (napoleon-cp-bonus ?s)
      (assign (bonus-turns ?s) 3)
      (soult-extra-march ?s)
    )
  )

  ; ----------------------------------------------------------
  ; 模式 B：苏尔特替换格鲁希或奈伊
  ; ----------------------------------------------------------
  (:action play-leader-card-23b
    :parameters (?c - card ?s - side ?old - unit ?n - unit ?h - hex)
    :precondition (and
      (phase-command ?s)
      (in-hand ?c ?s)
      (card-type ?c leader-card)
      (not (played ?c))
      (unit-side ?old ?s)
      (leader ?old)
      (or (grouchy ?old) (ney ?old))
      (at ?old ?h)
      (soult ?n)
      (unit-side ?n ?s)
      (off-map ?n)
    )
    :effect (and
      (played ?c)
      (increase (score ?s) (vp ?c))
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (not (at ?old ?h))
      (off-map ?old)
      (removed ?old)
      (not (off-map ?n))
      (at ?n ?h)
      (replaced ?s)
    )
  )

  ; ----------------------------------------------------------
  ; 模式 A 的额外行军命令：立即对任一部队生效
  ; ----------------------------------------------------------
  (:action issue-soult-extra-march
    :parameters (?u - unit ?s - side)
    :precondition (and
      (soult-extra-march ?s)
      (unit-side ?u ?s)
      (exists (?h - hex) (at ?u ?h))
    )
    :effect (and
      (extra-march-order ?u)
      (not (soult-extra-march ?s))
    )
  )

  ; ----------------------------------------------------------
  ; 回合结束：额外指挥剩余的 3 回合递减
  ; ----------------------------------------------------------
  (:action advance-soult-turn
    :parameters (?s - side)
    :precondition (and
      (turn-end ?s)
      (napoleon-cp-bonus ?s)
    )
    :effect (and
      (decrease (bonus-turns ?s) 1)
      (when (= (bonus-turns ?s) 1)
        (not (napoleon-cp-bonus ?s)))
    )
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. “拿破仑的指挥值加 1”：napoleon-cp-bonus 由 6.1 的指挥值分配读取；
;    本域不复制 6.1 的分配动作。
; 2. “当前回合和接下来 2 个回合”：bonus-turns 初始 3，每回合结束减 1，
;    归零清除 napoleon-cp-bonus。
; 3. “额外行军命令”：extra-march-order 由 20.0 的 issue-march-order
;    读取；本域只置标志（立即生效、只对一支部队）。
; 4. 模式 B 的替换与卡 20 相同：旧将领 off-map + removed，苏尔特
;    放到旧将领所在格；替换永久保留。
; 5. 两模式互斥：两个 play 动作都要求 not played。
; ============================================================
