; ============================================================
; 《拿破仑的孤注一掷》卡牌 24「达武元帅 ★」—— PDDL 2.2
;
; 卡面（将领卡牌 5/7，-2 分数，牌堆 ①，★）：
;   使用达武算子代替（并移除）格鲁希或奈伊。在此卡牌打出的回合：
;   - 达武以及他所在堆叠中的任意单位可以在战后推进中额外推进一格。
;     推进的第二格可以是推进第一格之后相邻的任意空格。达武所在的
;     堆叠不能从一个敌方控制区进入另一个敌方控制区。
;   - 在下次补给检定时，达武指挥链中（不在敌方控制区内）的所有己方
;     单位有补给。
;   修正：判定达武是否被俘的掷骰点数加 1。
;
; 规则接口：
;   10.31 战后推进；17.0 补给与补给检定；9.0 敌方控制区；24.4 卡牌
;   移动力；24.23 胜利点数（本卡 -2）。
;
; 建模约定：
;   - 打卡：-2 分、5/7；用 ?old（格鲁希/奈伊）与 ?n（达武）参数完成
;     替换：旧将领 off-map + removed，达武放到旧将领所在格；置
;     davout-turn、davout-supply、davout-capture-plus。
;   - 额外推进：davout-extra-advance 对 in-davout-stack 的单位再走一格；
;     第二格必须与第一格相邻且空；禁止 ZOC→ZOC。
;   - 补给：davout-supply 供 17.0 的补给检定；达武指挥链中不在敌方
;     控制区的单位有补给。
;   - 被俘 +1：davout-capture-plus 由 21.x/23.x 的被俘判定消费。
; ============================================================
(define (domain napoleon-card-24-davout)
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
    ; ---- 将领与地图 ----
    (unit-side ?u - unit ?s - side)
    (leader ?u - unit)
    (grouchy ?u - unit)
    (ney ?u - unit)
    (davout ?u - unit)
    (at ?u - unit ?h - hex)
    (adjacent ?h1 - hex ?h2 - hex)
    (ezoc-hex ?h - hex)
    (off-map ?u - unit)
    (removed ?u - unit)
    (in-davout-stack ?u - unit)
    ; ---- 本卡效果 ----
    (davout-turn ?s - side)
    (davout-supply ?s - side)
    (davout-capture-plus ?s - side)
    (extra-advance-used ?u - unit)
  )
  (:functions
    (inf-mp ?c - card)      ; 24.4：卡牌顶部步兵移动力 5
    (cav-mp ?c - card)      ; 24.4：卡牌顶部骑兵移动力 7
    (vp ?c - card)          ; 24.23：胜利点数 -2
    (deck-count ?c - card)  ; 牌堆中的数量 1
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (score ?s - side)
  )

  ; ----------------------------------------------------------
  ; 打出卡牌 24：-2 分，5/7；达武替换格鲁希或奈伊
  ; ----------------------------------------------------------
  (:action play-leader-card-24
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
      (davout ?n)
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
      (davout-turn ?s)
      (davout-supply ?s)
      (davout-capture-plus ?s)
    )
  )

  ; ----------------------------------------------------------
  ; 战后推进额外一格：第二格与第一格相邻且空；禁止 ZOC→ZOC
  ; ----------------------------------------------------------
  (:action davout-extra-advance
    :parameters (?u - unit ?from - hex ?to - hex ?s - side)
    :precondition (and
      (davout-turn ?s)
      (unit-side ?u ?s)
      (in-davout-stack ?u)
      (at ?u ?from)
      (adjacent ?from ?to)
      (not (exists (?v - unit) (at ?v ?to)))
      (not (and (ezoc-hex ?from) (ezoc-hex ?to)))
      (not (extra-advance-used ?u))
    )
    :effect (and
      (not (at ?u ?from))
      (at ?u ?to)
      (extra-advance-used ?u)
    )
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. “达武以及他所在堆叠中的任意单位”：in-davout-stack 是问题数据；
;    额外推进只对这些单位开。
; 2. “战后推进额外一格”：davout-extra-advance 的第二格必须与第一格
;    相邻且空；禁止 ZOC→ZOC。
; 3. “下次补给检定”：davout-supply 由 17.0 的补给检定读取；达武
;    指挥链中不在敌方控制区的单位有补给。
; 4. “被俘 +1”：davout-capture-plus 由 21.x/23.x 的被俘判定消费。
; 5. 替换与卡 20/23 相同：旧将领 off-map + removed，达武放到旧将领
;    所在格；替换永久保留。
; ============================================================
