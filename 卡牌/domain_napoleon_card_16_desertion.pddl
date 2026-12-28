; ============================================================
; 《拿破仑的孤注一掷》卡牌 16（红色 / 反法同盟）「临阵脱逃 ★」
; —— PDDL 2.2
;
; 卡面（游戏卡牌 4/6，-1 分数，牌堆 ①）：
;   在当前和接下来的 3 个回合，一个法军师的主动值在所有场合均减少。
;   任一军官（由反法同盟玩家选择）及其编制内某个师的所有单位的主动值
;   均减少 1。
;
; 规则接口：
;   6.31/6.32 主动性检定/主动值；6.x 军官与编制；24.x 游戏卡牌；
;   24.4 卡牌移动力；24.23 胜利点数（本卡 -1）。
;
; 建模约定：
;   - 打卡：-1 分、4/6；反法同盟玩家 ?s 选择一个法军 ?t 的军官 ?o 与
;     其编制内某师 ?d；置 chosen-officer、chosen-division、
;     penalty-active、penalty-turns = 4。
;   - 主动值 -1：initiative-penalty 派生——penalty-active 期间，所选
;     军官与该师所有单位都获得惩罚；6.31/6.32 的检定读取。
;   - 计时：advance-desertion-turn 每回合结束减 1，归零清除
;     penalty-active（派生随之失效）。
; ============================================================
(define (domain napoleon-card-16-desertion)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :disjunctive-preconditions :existential-preconditions
    :conditional-effects :derived-predicates
  )
  (:types
    side card card-type unit division - object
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
    (turn-end ?s - side)
    ; ---- 阵营、军官与师 ----
    (unit-side ?u - unit ?s - side)
    (enemy-side ?s - side ?t - side)
    (officer ?u - unit)
    (division ?d - division)
    (division-of ?u - unit ?d - division)
    (officer-division ?o - unit ?d - division)
    ; ---- 本卡效果 ----
    (chosen-officer ?o - unit)
    (chosen-division ?d - division)
    (penalty-active ?s - side)
    (initiative-penalty ?u - unit ?s - side)
  )
  (:functions
    (inf-mp ?c - card)      ; 24.4：卡牌顶部步兵移动力 4
    (cav-mp ?c - card)      ; 24.4：卡牌顶部骑兵移动力 6
    (vp ?c - card)          ; 24.23：胜利点数 -1
    (deck-count ?c - card)  ; 牌堆中的数量 1
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (score ?s - side)
    (penalty-turns ?s - side) ; 本卡剩余回合数
  )

  ; ----------------------------------------------------------
  ; 主动值 -1：所选军官 + 所选师的所有单位
  ; ----------------------------------------------------------
  (:derived (initiative-penalty ?u - unit ?s - side)
    (and
      (penalty-active ?s)
      (or
        (chosen-officer ?u)
        (exists (?d - division)
          (and (chosen-division ?d) (division-of ?u ?d))))))

  ; ----------------------------------------------------------
  ; 打出卡牌 16：-1 分，4/6；选择一个法军军官与一个师
  ; ----------------------------------------------------------
  (:action play-game-card-16-red
    :parameters (?c - card ?s - side ?t - side ?o - unit ?d - division)
    :precondition (and
      (phase-card ?s)
      (in-hand ?c ?s)
      (card-type ?c game)
      (not (played ?c))
      (enemy-side ?s ?t)
      (officer ?o)
      (unit-side ?o ?t)
      (division ?d)
      (officer-division ?o ?d)
    )
    :effect (and
      (played ?c)
      (increase (score ?s) (vp ?c))
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (chosen-officer ?o)
      (chosen-division ?d)
      (penalty-active ?s)
      (assign (penalty-turns ?s) 4)
    )
  )

  ; ----------------------------------------------------------
  ; 回合结束：惩罚剩余回合递减
  ; ----------------------------------------------------------
  (:action advance-desertion-turn
    :parameters (?s - side)
    :precondition (and
      (turn-end ?s)
      (penalty-active ?s)
    )
    :effect (and
      (decrease (penalty-turns ?s) 1)
      (when (= (penalty-turns ?s) 1)
        (not (penalty-active ?s)))
    )
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. “一个法军师的所有单位”：division-of 由编制数据预计算；所选师
;    ?d 的所有单位获得 initiative-penalty。
; 2. “任一军官”：officer + officer-division 由问题数据给出；所选
;    军官本身也获得 initiative-penalty。
; 3. “在所有场合均减少”：6.31/6.32 的主动性检定读取派生，不区分场合。
; 4. “当前和接下来 3 个回合”：penalty-turns 初始 4，每回合结束减 1，
;    归零清除 penalty-active。
; 5. 4/6 与 -1 分：4/6 按卡面数据赋给该方移动力；-1 分由 vp 处理。
; ============================================================
