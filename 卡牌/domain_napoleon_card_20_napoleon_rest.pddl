; ============================================================
; 《拿破仑的孤注一掷》卡牌 20（红色 / 反法同盟）「拿破仑休息 ★」
; —— PDDL 2.2
;
; 卡面（游戏卡牌 4/6，-2 分数，牌堆 ①）：
;   皇帝身体不适，必须休息一段时间。当前回合他的指挥值减少 2。此
;   减少与其持续效果造成的指挥值变动叠加。
;   - 此效果持续时间通过掷骰决定：
;     1,2 +1 回合；3,4 +2 回合；5,6 +3 回合。
;   - 在这些回合内，拿破仑的战斗比列移修正不生效（见 11.4）。
;
; 规则接口：
;   6.1 指挥值；11.4 拿破仑的战斗比列移修正；24.x 游戏卡牌；
;   24.4 卡牌移动力；24.23 胜利点数（本卡 -2）。
;
; 建模约定：
;   - 打卡：-2 分、4/6；反法同盟 ?s 对法军 ?t 的拿破仑 ?n 置
;     napoleon-rest、napoleon-cp-modifier = -2、
;     napoleon-combat-mod-off。
;   - 持续时间：rest-roll 三支各 2/6，把 rest-turns 写成 1/2/3；
;     当前回合的 -2 与持续效果的指挥值变动叠加。
;   - 战斗比列移修正：napoleon-combat-mod-off 供 11.4 检查；期间该
;     修正不生效。
;   - 计时：advance-napoleon-rest-turn 每回合结束减 1，归零清除三个
;     标志并把 napoleon-cp-modifier 归 0。
; ============================================================
(define (domain napoleon-card-20-napoleon-rest)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :probabilistic-effects :conditional-effects
  )
  (:types
    side card card-type unit - object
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
    ; ---- 阵营与拿破仑 ----
    (unit-side ?u - unit ?s - side)
    (enemy-side ?s - side ?t - side)
    (napoleon ?u - unit)
    ; ---- 本卡效果 ----
    (napoleon-rest ?s - side)
    (napoleon-combat-mod-off ?t - side)
  )
  (:functions
    (inf-mp ?c - card)      ; 24.4：卡牌顶部步兵移动力 4
    (cav-mp ?c - card)      ; 24.4：卡牌顶部骑兵移动力 6
    (vp ?c - card)          ; 24.23：胜利点数 -2
    (deck-count ?c - card)  ; 牌堆中的数量 1
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (score ?s - side)
    (napoleon-cp-modifier ?t - side) ; 6.1：本卡 -2
    (rest-turns ?s - side)           ; 持续时间
  )

  ; ----------------------------------------------------------
  ; 打出卡牌 20：-2 分，4/6；拿破仑指挥值 -2、战斗修正停用
  ; ----------------------------------------------------------
  (:action play-game-card-20-red
    :parameters (?c - card ?s - side ?t - side ?n - unit)
    :precondition (and
      (phase-card ?s)
      (in-hand ?c ?s)
      (card-type ?c game)
      (not (played ?c))
      (enemy-side ?s ?t)
      (napoleon ?n)
      (unit-side ?n ?t)
    )
    :effect (and
      (played ?c)
      (increase (score ?s) (vp ?c))
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (napoleon-rest ?s)
      (assign (napoleon-cp-modifier ?t) -2)
      (napoleon-combat-mod-off ?t)
    )
  )

  ; ----------------------------------------------------------
  ; 掷骰决定持续时间：1-2 → 1 回合；3-4 → 2 回合；5-6 → 3 回合
  ; ----------------------------------------------------------
  (:action rest-roll
    :parameters (?s - side)
    :precondition (napoleon-rest ?s)
    :effect (probabilistic
      (/ 2 6) (assign (rest-turns ?s) 1)
      (/ 2 6) (assign (rest-turns ?s) 2)
      (/ 2 6) (assign (rest-turns ?s) 3))
  )

  ; ----------------------------------------------------------
  ; 回合结束：休息剩余回合递减，归零清除效果
  ; ----------------------------------------------------------
  (:action advance-napoleon-rest-turn
    :parameters (?s - side ?t - side)
    :precondition (and
      (turn-end ?s)
      (napoleon-rest ?s)
      (>= (rest-turns ?s) 1)
    )
    :effect (and
      (decrease (rest-turns ?s) 1)
      (when (= (rest-turns ?s) 1)
        (and
          (not (napoleon-rest ?s))
          (assign (napoleon-cp-modifier ?t) 0)
          (not (napoleon-combat-mod-off ?t))))
    )
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. “当前回合他的指挥值减少 2”：napoleon-cp-modifier = -2 由 6.1 的
;    指挥值分配读取；与其它持续效果叠加。
; 2. “持续时间通过掷骰决定”：rest-roll 三支各 2/6；问题可预置结果。
; 3. “拿破仑的战斗比列移修正不生效”：napoleon-combat-mod-off 供
;    11.4 检查。
; 4. “在这些回合内”：rest-turns 每回合结束减 1，归零清除。
; 5. 4/6 与 -2 分：4/6 按卡面数据赋给该方移动力；-2 分由 vp 处理。
; ============================================================
