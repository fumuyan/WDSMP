; ============================================================
; 《拿破仑的孤注一掷》卡牌 23（红色 / 反法同盟）「威灵顿 ★」
; —— PDDL 2.2
;
; 卡面（将领卡牌 4/6，-1 分数，牌堆 ①）：
;   A. 在游戏的剩余时间，威灵顿与己方步兵堆叠时不会被俘（5.51）。
;      他所在格的英盟军单位在近战时主动值 +1。
;   B. 仅在此卡牌打出的回合和下一回合，威灵顿的指挥值加 2，提升到 [6]。
;
; 规则接口：
;   5.51 将领被俘；6.1 指挥值；10.x 近战与主动值；24.4 卡牌移动力；
;   24.23 胜利点数（本卡 -1）。
;
; 建模约定：
;   - 打卡：-1 分、4/6；置 wellington-active（A 的永久部分）；B 部分把
;     command-value 赋为 6、wellington-cp-bonus、bonus-turns = 2。
;   - A：capture-immune 派生——威灵顿与己方步兵同格时不会被俘；
;     melee-initiative-plus 派生——威灵顿所在格的英盟军单位近战主动
;     值 +1。
;   - B：wellington-cp-bonus 期间指挥值 6；advance-wellington-turn 在
;     第二回合结束清除加成并把 command-value 恢复为 4。
; ============================================================
(define (domain napoleon-card-23-wellington)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :existential-preconditions :conditional-effects
    :derived-predicates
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
    ; ---- 将领、部队与地图 ----
    (unit-side ?u - unit ?s - side)
    (leader ?u - unit)
    (wellington ?u - unit)
    (infantry ?u - unit)
    (english-allied ?u - unit)
    (at ?u - unit ?h - hex)
    ; ---- 本卡效果 ----
    (wellington-active ?s - side)
    (wellington-cp-bonus ?s - side)
    (capture-immune ?w - unit ?s - side)
    (melee-initiative-plus ?u - unit ?s - side)
  )
  (:functions
    (inf-mp ?c - card)      ; 24.4：卡牌顶部步兵移动力 4
    (cav-mp ?c - card)      ; 24.4：卡牌顶部骑兵移动力 6
    (vp ?c - card)          ; 24.23：胜利点数 -1
    (deck-count ?c - card)  ; 牌堆中的数量 1
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (score ?s - side)
    (command-value ?w - unit) ; 6.1：本卡 B 部分赋 6
    (bonus-turns ?s - side)
  )

  ; ----------------------------------------------------------
  ; A-1：威灵顿与己方步兵同格时不会被俘
  ; ----------------------------------------------------------
  (:derived (capture-immune ?w - unit ?s - side)
    (and
      (wellington-active ?s)
      (wellington ?w)
      (unit-side ?w ?s)
      (exists (?u - unit ?h - hex)
        (and (infantry ?u) (unit-side ?u ?s)
             (at ?u ?h) (at ?w ?h)))))

  ; ----------------------------------------------------------
  ; A-2：威灵顿所在格的英盟军单位近战主动值 +1
  ; ----------------------------------------------------------
  (:derived (melee-initiative-plus ?u - unit ?s - side)
    (and
      (wellington-active ?s)
      (english-allied ?u)
      (unit-side ?u ?s)
      (exists (?w - unit ?h - hex)
        (and (wellington ?w) (unit-side ?w ?s)
             (at ?u ?h) (at ?w ?h)))))

  ; ----------------------------------------------------------
  ; 打出卡牌 23：-1 分，4/6；A 永久，B 两回合
  ; ----------------------------------------------------------
  (:action play-leader-card-23-red
    :parameters (?c - card ?s - side ?w - unit)
    :precondition (and
      (phase-command ?s)
      (in-hand ?c ?s)
      (card-type ?c leader-card)
      (not (played ?c))
      (wellington ?w)
      (leader ?w)
      (unit-side ?w ?s)
    )
    :effect (and
      (played ?c)
      (increase (score ?s) (vp ?c))
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (wellington-active ?s)
      (assign (command-value ?w) 6)
      (wellington-cp-bonus ?s)
      (assign (bonus-turns ?s) 2)
    )
  )

  ; ----------------------------------------------------------
  ; 第二回合结束：清除 B，指挥值恢复 4
  ; ----------------------------------------------------------
  (:action advance-wellington-turn
    :parameters (?s - side ?w - unit)
    :precondition (and
      (turn-end ?s)
      (wellington-cp-bonus ?s)
    )
    :effect (and
      (decrease (bonus-turns ?s) 1)
      (when (= (bonus-turns ?s) 1)
        (and
          (not (wellington-cp-bonus ?s))
          (assign (command-value ?w) 4)))
    )
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. “与己方步兵堆叠时不会被俘”：capture-immune 供 5.51 的被俘判定
;    读取。
; 2. “所在格的英盟军单位近战主动值 +1”：melee-initiative-plus 供
;    10.x 的近战结算读取；只对 english-allied 单位。
; 3. “指挥值加 2，提升到 [6]”：command-value 赋 6；B 结束后恢复 4。
; 4. “此卡牌打出的回合和下一回合”：bonus-turns = 2，每回合结束减 1。
; 5. A 部分永久：wellington-active 不随回合清除。
; ============================================================
