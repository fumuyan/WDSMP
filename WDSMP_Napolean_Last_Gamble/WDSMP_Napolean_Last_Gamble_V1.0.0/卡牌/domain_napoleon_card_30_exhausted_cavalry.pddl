; ============================================================
; 《拿破仑的孤注一掷》卡牌 30「疲劳的骑兵 ★」—— PDDL 2.2
;
; 卡面（战术卡牌 4/6，-1 分数，牌堆 ①，★）：
;   防御方可以在敌方战斗步骤打出此卡牌，选择一个受到敌方骑兵进攻的
;   包含步兵和/或骑兵的防御格。参战的骑兵单位在战斗后必须通过单独
;   的主动性检定。检定失败的骑兵不能战后推进；在接下来的 2 个回合
;   中，这些检定失败的骑兵必须向其补给源移动。它们在这 2 个回合中
;   脱离指挥（放置脱离指挥标记），并且不能进入敌方控制区或进攻。
;
; 规则接口：
;   10.31 战后推进；11.x 主动性检定；17.0 补给源；6.x 脱离指挥；
;   9.0 敌方控制区；24.4 卡牌移动力；24.23 胜利点数（本卡 -1）。
;
; 建模约定：
;   - 打卡：-1 分、4/6；前置为敌方战斗步骤、受敌方骑兵进攻且含己方
;     单位的防御格；置 fatigue-pending。
;   - 主动性检定：fatigue-check 读取 initiative-result；失败置
;     fatigued + out-of-command + no-post-advance，fatigue-turns = 2。
;   - 疲劳移动：fatigued-move 只允许向补给源方向走一格，且不能进入
;     敌方控制区。
;   - 回合结束：end-fatigue-turn 递减 2 回合，归零清除疲劳/脱离指挥/
;     不能推进标记。
; ============================================================
(define (domain napoleon-card-30-exhausted-cavalry)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :existential-preconditions :conditional-effects
  )
  (:types
    side card card-type unit hex - object
  )
  (:constants
    tactical - card-type
    fail pass - object
  )
  (:predicates
    ; ---- 卡牌与回合 ----
    (in-hand ?c - card ?s - side)
    (card-type ?c - card ?t - card-type)
    (played ?c - card)
    (phase-combat ?s - side)
    (enemy-side ?s - side ?t - side)
    (turn-end ?s - side)
    ; ---- 部队与地图 ----
    (unit-side ?u - unit ?s - side)
    (cavalry ?u - unit)
    (at ?u - unit ?h - hex)
    (adjacent ?h1 - hex ?h2 - hex)
    (in-ezoc ?h - hex)
    ; ---- 防御格与检定 ----
    (defended-hex ?h - hex)
    (attacked-by-cavalry ?h - hex)
    (initiative-result ?u - unit ?r - object)
    (fatigue-pending ?h - hex)
    ; ---- 疲劳效果 ----
    (fatigued ?u - unit)
    (out-of-command ?u - unit)
    (no-post-advance ?u - unit)
    (toward-supply ?h1 - hex ?h2 - hex)
  )
  (:functions
    (inf-mp ?c - card)      ; 24.4：卡牌顶部步兵移动力 4
    (cav-mp ?c - card)      ; 24.4：卡牌顶部骑兵移动力 6
    (vp ?c - card)          ; 24.23：胜利点数 -1
    (deck-count ?c - card)  ; 牌堆中的数量 1
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (score ?s - side)
    (fatigue-turns ?u - unit) ; 疲劳剩余回合数
  )

  ; ----------------------------------------------------------
  ; 打出卡牌 30：-1 分，4/6，选择一个受骑兵进攻的防御格
  ; ----------------------------------------------------------
  (:action play-tactical-card-30
    :parameters (?c - card ?s - side ?h - hex ?t - side)
    :precondition (and
      (phase-combat ?t)
      (enemy-side ?s ?t)
      (in-hand ?c ?s)
      (card-type ?c tactical)
      (not (played ?c))
      (defended-hex ?h)
      (attacked-by-cavalry ?h)
      (exists (?u - unit)
        (and (unit-side ?u ?s) (at ?u ?h)))
    )
    :effect (and
      (played ?c)
      (increase (score ?s) (vp ?c))
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (fatigue-pending ?h)
    )
  )

  ; ----------------------------------------------------------
  ; 主动性检定失败：疲劳 2 回合、脱离指挥、不能战后推进
  ; ----------------------------------------------------------
  (:action fatigue-check-fail
    :parameters (?u - unit ?h - hex ?s - side)
    :precondition (and
      (fatigue-pending ?h)
      (unit-side ?u ?s)
      (cavalry ?u)
      (at ?u ?h)
      (initiative-result ?u fail)
    )
    :effect (and
      (fatigued ?u)
      (out-of-command ?u)
      (no-post-advance ?u)
      (assign (fatigue-turns ?u) 2)
      (not (fatigue-pending ?h))
    )
  )

  ; ----------------------------------------------------------
  ; 主动性检定通过：不进入疲劳状态
  ; ----------------------------------------------------------
  (:action fatigue-check-pass
    :parameters (?u - unit ?h - hex ?s - side)
    :precondition (and
      (fatigue-pending ?h)
      (unit-side ?u ?s)
      (cavalry ?u)
      (at ?u ?h)
      (initiative-result ?u pass)
    )
    :effect (not (fatigue-pending ?h))
  )

  ; ----------------------------------------------------------
  ; 疲劳骑兵向补给源移动一格；不能进入敌方控制区
  ; ----------------------------------------------------------
  (:action fatigued-move
    :parameters (?u - unit ?from - hex ?to - hex ?s - side)
    :precondition (and
      (fatigued ?u)
      (unit-side ?u ?s)
      (at ?u ?from)
      (adjacent ?from ?to)
      (toward-supply ?from ?to)
      (not (in-ezoc ?to))
    )
    :effect (and
      (not (at ?u ?from))
      (at ?u ?to)
    )
  )

  ; ----------------------------------------------------------
  ; 回合结束：疲劳剩余回合递减
  ; ----------------------------------------------------------
  (:action end-fatigue-turn
    :parameters (?u - unit ?s - side)
    :precondition (and
      (turn-end ?s)
      (fatigued ?u)
      (>= (fatigue-turns ?u) 1)
    )
    :effect (and
      (decrease (fatigue-turns ?u) 1)
      (when (= (fatigue-turns ?u) 1)
        (and (not (fatigued ?u))
             (not (out-of-command ?u))
             (not (no-post-advance ?u))))
    )
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. “主动性检定”：initiative-result 由 11.x 的检定表写入；本域只读。
; 2. “不能战后推进”：no-post-advance 供 10.31 的战后推进检查。
; 3. “脱离指挥”：out-of-command 供 6.x 的指挥检查。
; 4. “不能进入敌方控制区或进攻”：fatigued-move 禁止进入 ZOC；本域
;    不写疲劳骑兵的进攻动作，因此不能进攻。
; 5. “向其补给源移动”：toward-supply 由地图/补给源预计算。
; 6. “接下来的 2 个回合”：fatigue-turns 初值 2，每回合结束减 1。
; ============================================================
