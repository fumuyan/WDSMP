; ============================================================
; 《拿破仑的孤注一掷》卡牌 28「强行军」—— PDDL 2.2
;
; 卡面（战术卡牌 4/6，-1 分数，牌堆 ③）：
;   当打出此卡牌时，一个有补给的己方单位或堆叠可以在敌方战斗阶段
;   的任意时刻尝试移动（只能主动移动）。
;   该部队不能离开或进入敌方控制区；也不能进行驱逐尝试。一旦某个
;   敌方单位已经开始进攻，就必须等它进攻完成之后才能打出此卡牌。
;   在打出此卡牌之后，就由打出此卡牌的玩家执行行动，直到其单位或
;   堆叠移动结束，再回到当前玩家继续行动。
;
; 规则接口：
;   7.0 移动（主动移动）；8.x 驱逐尝试；9.0 敌方控制区；17.0 补给；
;   24.4 卡牌移动力；24.23 胜利点数（本卡 -1）。
;
; 建模约定：
;   - 打卡：-1 分、4/6；前置：敌方战斗阶段、有补给、不在敌方控制区、
;     没有敌方进攻正在进行。
;   - forced-march：目标单位获得一次主动移动资格。
;   - forced-march-move：走一格；起点与终点都不能在敌方控制区（不能
;     离开或进入）；只做主动移动，不做驱逐尝试。
;   - 移动结束即 forced-march-done，控制权回到当前玩家（由 8.0 的
;     行动顺序处理）。
; ============================================================
(define (domain napoleon-card-28-forced-march)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :existential-preconditions
  )
  (:types
    side card card-type unit hex - object
  )
  (:constants
    tactical - card-type
  )
  (:predicates
    ; ---- 卡牌与回合 ----
    (in-hand ?c - card ?s - side)
    (card-type ?c - card ?t - card-type)
    (played ?c - card)
    (phase-combat ?s - side)
    (enemy-side ?s - side ?t - side)
    (attack-in-progress ?s - side)
    ; ---- 部队与地图 ----
    (unit-side ?u - unit ?s - side)
    (at ?u - unit ?h - hex)
    (in-supply ?u - unit ?s - side)
    (in-ezoc ?h - hex)
    (adjacent ?h1 - hex ?h2 - hex)
    ; ---- 本卡效果 ----
    (forced-march ?u - unit)
    (forced-march-done ?u - unit)
  )
  (:functions
    (inf-mp ?c - card)      ; 24.4：卡牌顶部步兵移动力 4
    (cav-mp ?c - card)      ; 24.4：卡牌顶部骑兵移动力 6
    (vp ?c - card)          ; 24.23：胜利点数 -1
    (deck-count ?c - card)  ; 牌堆中的数量 3
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (score ?s - side)
  )

  ; ----------------------------------------------------------
  ; 打出卡牌 28：-1 分，4/6；给一个有补给的己方单位主动移动资格
  ; ----------------------------------------------------------
  (:action play-tactical-card-28
    :parameters (?c - card ?s - side ?u - unit ?t - side)
    :precondition (and
      (phase-combat ?t)
      (enemy-side ?s ?t)
      (in-hand ?c ?s)
      (card-type ?c tactical)
      (not (played ?c))
      (unit-side ?u ?s)
      (in-supply ?u ?s)
      (not (attack-in-progress ?t))
      ; 不能离开敌方控制区：当前不在敌方控制区
      (not (exists (?h - hex)
             (and (at ?u ?h) (in-ezoc ?h))))
    )
    :effect (and
      (played ?c)
      (increase (score ?s) (vp ?c))
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (forced-march ?u)
    )
  )

  ; ----------------------------------------------------------
  ; 强行军移动一格：起点/终点都不能在敌方控制区
  ; ----------------------------------------------------------
  (:action forced-march-move
    :parameters (?u - unit ?from - hex ?to - hex ?s - side)
    :precondition (and
      (forced-march ?u)
      (unit-side ?u ?s)
      (at ?u ?from)
      (adjacent ?from ?to)
      (not (in-ezoc ?from))
      (not (in-ezoc ?to))
    )
    :effect (and
      (not (at ?u ?from))
      (at ?u ?to)
      (not (forced-march ?u))
      (forced-march-done ?u)
    )
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. “只能主动移动”：forced-march-move 是主动移动的一格；本域不写
;    驱逐尝试动作，因此不能进行驱逐。
; 2. “不能离开或进入敌方控制区”：打卡要求不在 ZOC；移动要求起点与
;    终点都不在 ZOC。
; 3. “敌方进攻完成之后”：attack-in-progress 由 11.x 的进攻流程写入；
;    本域要求它不成立。
; 4. “打出后由该玩家执行，直到移动结束”：forced-march-done 标记移动
;    结束；控制权回到当前玩家由 8.0 的行动顺序处理。
; 5. 4/6 与 -1 分：4/6 按卡面数据赋给该方移动力；-1 分由 vp 处理。
; ============================================================
