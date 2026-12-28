; ============================================================
; 《拿破仑的孤注一掷》卡牌 16「奈伊元帅」—— PDDL 2.2
;
; 卡面（将领卡牌 3/4，-1 分数，牌堆 ①）：
;   在此卡牌打出的回合：
;   - 奈伊的指挥范围减少到 2 格。
;   - 与奈伊堆叠或相邻的己方单位在进攻时获得掷骰点数 +1 或 -1
;     修正（由法军玩家选择）。
;   - 执行炮击时无修正。
;   - 判定奈伊是否被俘的掷骰点数加 1。
;
; 规则接口：
;   6.4 指挥范围；10.x/11.x 进攻掷骰修正；13.0 炮击表；21.x/23.x
;   将领被俘判定；24.4 卡牌移动力；24.23 胜利点数（本卡 -1）。
;
; 建模约定：
;   - 打卡：-1 分、3/4，置 ney-turn、ney-capture-plus，并把
;     (command-range ?n) 赋为 2。
;   - 进攻修正：ney-attack-bonus 派生——与奈伊同格或相邻的己方单位；
;     具体 +1/-1 由 ney-mod-plus / ney-mod-minus 二选一写入
;     (ney-attack-mod ?s)。
;   - 炮击无修正：ney-attack-bonus 只供 10.x 进攻结算；13.0 的炮击表
;     不读取。
;   - 被俘 +1：置 ney-capture-plus，由 21.x/23.x 的被俘判定消费。
;   - 回合结束：end-ney-turn 清三个标志并把 command-range 恢复为 4。
; ============================================================
(define (domain napoleon-card-16-ney)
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
    (ney ?u - unit)
    (at ?u - unit ?h - hex)
    (adjacent ?h1 - hex ?h2 - hex)
    ; ---- 本卡效果 ----
    (ney-turn ?s - side)
    (ney-mod-chosen ?s - side)
    (ney-attack-bonus ?u - unit ?s - side)
    (ney-capture-plus ?s - side)
  )
  (:functions
    (inf-mp ?c - card)      ; 24.4：卡牌顶部步兵移动力 3
    (cav-mp ?c - card)      ; 24.4：卡牌顶部骑兵移动力 4
    (vp ?c - card)          ; 24.23：胜利点数 -1
    (deck-count ?c - card)  ; 牌堆中的数量 1
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (score ?s - side)
    (command-range ?n - unit)  ; 6.4：本卡暂时赋 2
    (ney-attack-mod ?s - side) ; 法军选择的 +1/-1
  )

  ; ----------------------------------------------------------
  ; 与奈伊同格或相邻的己方单位（进攻修正的适用对象）
  ; ----------------------------------------------------------
  (:derived (ney-attack-bonus ?u - unit ?s - side)
    (and
      (ney-turn ?s)
      (unit-side ?u ?s)
      (exists (?n - unit ?h1 ?h2 - hex)
        (and (ney ?n) (unit-side ?n ?s)
             (at ?u ?h1) (at ?n ?h2)
             (or (= ?h1 ?h2)
                 (adjacent ?h1 ?h2)
                 (adjacent ?h2 ?h1))))))

  ; ----------------------------------------------------------
  ; 打出卡牌 16：-1 分，3/4，本回合三个修正
  ; ----------------------------------------------------------
  (:action play-leader-card-16
    :parameters (?c - card ?s - side ?n - unit)
    :precondition (and
      (phase-command ?s)
      (in-hand ?c ?s)
      (card-type ?c leader-card)
      (not (played ?c))
      (ney ?n)
      (leader ?n)
      (unit-side ?n ?s)
    )
    :effect (and
      (played ?c)
      (increase (score ?s) (vp ?c))
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      ; 6.4：奈伊指挥范围降到 2
      (assign (command-range ?n) 2)
      (ney-turn ?s)
      (ney-capture-plus ?s)
    )
  )

  ; ----------------------------------------------------------
  ; 法军选择进攻修正 +1
  ; ----------------------------------------------------------
  (:action ney-mod-plus
    :parameters (?s - side)
    :precondition (and (ney-turn ?s) (not (ney-mod-chosen ?s)))
    :effect (and (assign (ney-attack-mod ?s) 1) (ney-mod-chosen ?s))
  )

  ; ----------------------------------------------------------
  ; 法军选择进攻修正 -1
  ; ----------------------------------------------------------
  (:action ney-mod-minus
    :parameters (?s - side)
    :precondition (and (ney-turn ?s) (not (ney-mod-chosen ?s)))
    :effect (and (assign (ney-attack-mod ?s) -1) (ney-mod-chosen ?s))
  )

  ; ----------------------------------------------------------
  ; 本回合结束：清标志并把指挥范围恢复为 4
  ; ----------------------------------------------------------
  (:action end-ney-turn
    :parameters (?s - side ?n - unit)
    :precondition (and
      (turn-end ?s)
      (ney-turn ?s)
      (ney ?n)
    )
    :effect (and
      (not (ney-turn ?s))
      (not (ney-mod-chosen ?s))
      (not (ney-capture-plus ?s))
      (assign (ney-attack-mod ?s) 0)
      (assign (command-range ?n) 4)
    )
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. “指挥范围减少到 2 格”：本卡把 command-range 赋 2；6.x 的指挥
;    范围派生读取该函数；end-ney-turn 恢复 4。
; 2. “与奈伊堆叠或相邻的己方单位”：ney-attack-bonus 派生检查同格
;    或 adjacent。
; 3. “进攻 +1/-1”：ney-attack-mod 由法军选择，10.x 的进攻结算读取
;    ney-attack-bonus + ney-attack-mod。
; 4. “炮击无修正”：13.0 的炮击表不读取 ney-attack-*；本域不另写
;    炮击禁用，因两者入口不同。
; 5. “被俘掷骰 +1”：ney-capture-plus 由 21.x/23.x 的被俘判定消费；
;    本域只置标志。
; ============================================================
