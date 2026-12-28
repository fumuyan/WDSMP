; ============================================================
; 《拿破仑的孤注一掷》卡牌 20「絮歇元帅」—— PDDL 2.2
;
; 卡面（将领卡牌 4/6，-2 分数，牌堆 ①）：
;   使用絮歇算子代替（并移除）格鲁希或奈伊。
;   （仅）在此卡牌打出的回合：
;   絮歇指挥范围内的任意两个己方堆叠在近战结算时使敌方领军单位的
;   主动值减 1。
;
; 规则接口：
;   6.4 指挥范围；10.x/11.x 近战结算与领军单位主动值；24.4 卡牌
;   移动力；24.23 胜利点数（本卡 -2）。
;
; 建模约定：
;   - 打卡：-2 分、4/6；用 ?old（格鲁希或奈伊）与 ?n（絮歇）参数
;     完成替换：旧将领 off-map + removed，絮歇从 off-map 放到旧将领
;     所在格。
;   - 回合效果：suchet-melee-ready 派生——絮歇 + 两个不同格的己方单位
;     都在其指挥范围内；10.x 的近战结算读取并对敌方领军单位 AV -1。
;   - end-suchet-turn 在 turn-end 清本回合标志；替换本身是永久的。
; ============================================================
(define (domain napoleon-card-20-suchet)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :disjunctive-preconditions :existential-preconditions
    :equality :derived-predicates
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
    (grouchy ?u - unit)
    (ney ?u - unit)
    (suchet ?u - unit)
    (at ?u - unit ?h - hex)
    (off-map ?u - unit)
    (removed ?u - unit)
    (in-command-range ?n - unit ?u - unit)
    ; ---- 本卡效果 ----
    (suchet-turn ?s - side)
    (suchet-melee-ready ?s - side)
  )
  (:functions
    (inf-mp ?c - card)      ; 24.4：卡牌顶部步兵移动力 4
    (cav-mp ?c - card)      ; 24.4：卡牌顶部骑兵移动力 6
    (vp ?c - card)          ; 24.23：胜利点数 -2
    (deck-count ?c - card)  ; 牌堆中的数量 1
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (score ?s - side)
  )

  ; ----------------------------------------------------------
  ; 近战修正条件：絮歇 + 两个不同格的己方单位都在其指挥范围内
  ; ----------------------------------------------------------
  (:derived (suchet-melee-ready ?s - side)
    (and
      (suchet-turn ?s)
      (exists (?n ?u1 ?u2 - unit ?h1 ?h2 - hex)
        (and (suchet ?n) (unit-side ?n ?s)
             (unit-side ?u1 ?s) (unit-side ?u2 ?s)
             (at ?u1 ?h1) (at ?u2 ?h2)
             (not (= ?h1 ?h2))
             (in-command-range ?n ?u1)
             (in-command-range ?n ?u2)))))

  ; ----------------------------------------------------------
  ; 打出卡牌 20：-2 分，4/6；絮歇替换格鲁希或奈伊
  ; ----------------------------------------------------------
  (:action play-leader-card-20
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
      (suchet ?n)
      (unit-side ?n ?s)
      (off-map ?n)
    )
    :effect (and
      (played ?c)
      (increase (score ?s) (vp ?c))
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      ; 移除旧将领，絮歇放到旧将领所在格
      (not (at ?old ?h))
      (off-map ?old)
      (removed ?old)
      (not (off-map ?n))
      (at ?n ?h)
      (suchet-turn ?s)
    )
  )

  ; ----------------------------------------------------------
  ; 本回合结束：清本卡标志（替换永久保留）
  ; ----------------------------------------------------------
  (:action end-suchet-turn
    :parameters (?s - side)
    :precondition (and
      (turn-end ?s)
      (suchet-turn ?s)
    )
    :effect (not (suchet-turn ?s))
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. “代替（并移除）”：本域用 off-map + removed 表示旧将领离场；
;    絮歇放到旧将领所在格。旧将领算子不再可用。
; 2. “近战结算时使敌方领军单位主动值减 1”：suchet-melee-ready 派生
;    检查絮歇 + 两个不同格的在范围内己方单位；10.x 读取并应用。
; 3. 替换是永久的；suchet-turn 只存活到 turn-end。
; 4. 4/6 与 -2 分：4/6 按卡面数据赋给该方移动力；-2 分由 vp 处理。
; ============================================================
