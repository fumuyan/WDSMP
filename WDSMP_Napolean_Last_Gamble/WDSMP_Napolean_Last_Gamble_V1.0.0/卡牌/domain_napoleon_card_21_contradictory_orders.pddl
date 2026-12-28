; ============================================================
; 《拿破仑的孤注一掷》卡牌 21（红色 / 反法同盟）「矛盾的命令 ★」
; —— PDDL 2.2
;
; 卡面（行军卡牌 5/7，-2 分数，牌堆 ①）：
;   延迟任一当前处于行军命令下的法军部队。这一延迟代表徒劳无功的
;   折返行军。若干回合之后该部队将回到其初始位置。
;   在当前回合以及接下来的 2、3 或 4 回合，除非该部队 5 格范围以内
;   的己方单位与敌方单位接触，否则该部队不能移动。
;   掷一颗六面骰：1,2=2 回合；3,4=3 回合；5,6=4 回合。
;
; 规则接口：
;   20.0 行军命令；7.0 移动；9.0/10.0 接触；24.4 卡牌移动力；
;   24.23 胜利点数（本卡 -2）。
;
; 建模约定：
;   - 打卡：-2 分、5/7；反法同盟 ?s 选择一个当前有行军命令的法军 ?t
;     部队 ?u；置 delayed + delay-pending。
;   - 持续时间：delay-roll 三支各 2/6，把 delay-turns 写成 2/3/4。
;   - 不能移动：delayed-move-ok 派生——该部队 5 格内有己方单位与敌方
;     单位接触；否则 7.0 的移动前置失败。
;   - 返回：advance-delay 在回合结束递减；归零时把部队放回
;     initial-pos 并清 delayed。
; ============================================================
(define (domain napoleon-card-21-contradictory-orders)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :existential-preconditions :probabilistic-effects
    :conditional-effects :derived-predicates
  )
  (:types
    side card card-type unit hex - object
  )
  (:constants
    march - card-type
  )
  (:predicates
    ; ---- 卡牌与回合 ----
    (in-hand ?c - card ?s - side)
    (card-type ?c - card ?t - card-type)
    (played ?c - card)
    (phase-card ?s - side)
    (turn-end ?s - side)
    ; ---- 部队与地图 ----
    (unit-side ?u - unit ?s - side)
    (enemy-side ?s - side ?t - side)
    (at ?u - unit ?h - hex)
    (adjacent ?h1 - hex ?h2 - hex)
    (within-5 ?h1 - hex ?h2 - hex)
    (contact ?e - unit ?f - unit)
    (march-order ?u - unit ?h - hex)
    ; ---- 本卡效果 ----
    (initial-pos ?u - unit ?h - hex)
    (delayed ?u - unit)
    (delay-pending ?u - unit)
    (delayed-move-ok ?u - unit ?s - side)
  )
  (:functions
    (inf-mp ?c - card)      ; 24.4：卡牌顶部步兵移动力 5
    (cav-mp ?c - card)      ; 24.4：卡牌顶部骑兵移动力 7
    (vp ?c - card)          ; 24.23：胜利点数 -2
    (deck-count ?c - card)  ; 牌堆中的数量 1
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (score ?s - side)
    (delay-turns ?s - side) ; 延迟剩余回合数
  )

  ; ----------------------------------------------------------
  ; 不能移动，除非 5 格内有己方单位与敌方单位接触
  ; ----------------------------------------------------------
  (:derived (delayed-move-ok ?u - unit ?s - side)
    (and
      (delayed ?u)
      (exists (?e ?f - unit ?h1 ?h2 - hex)
        (and (enemy-side ?e ?s) (unit-side ?f ?s)
             (at ?u ?h1) (at ?f ?h2)
             (within-5 ?h1 ?h2)
             (contact ?e ?f)))))

  ; ----------------------------------------------------------
  ; 打出卡牌 21：-2 分，5/7；延迟一个有行军命令的法军部队
  ; ----------------------------------------------------------
  (:action play-march-card-21-red
    :parameters (?c - card ?s - side ?t - side ?u - unit ?h - hex)
    :precondition (and
      (phase-card ?s)
      (in-hand ?c ?s)
      (card-type ?c march)
      (not (played ?c))
      (enemy-side ?s ?t)
      (unit-side ?u ?t)
      (march-order ?u ?h)
    )
    :effect (and
      (played ?c)
      (increase (score ?s) (vp ?c))
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (delayed ?u)
      (delay-pending ?u)
    )
  )

  ; ----------------------------------------------------------
  ; 掷骰：1-2 → 2 回合；3-4 → 3 回合；5-6 → 4 回合
  ; ----------------------------------------------------------
  (:action delay-roll
    :parameters (?u - unit ?s - side)
    :precondition (delay-pending ?u)
    :effect (probabilistic
      (/ 2 6) (and (not (delay-pending ?u)) (assign (delay-turns ?s) 2))
      (/ 2 6) (and (not (delay-pending ?u)) (assign (delay-turns ?s) 3))
      (/ 2 6) (and (not (delay-pending ?u)) (assign (delay-turns ?s) 4)))
  )

  ; ----------------------------------------------------------
  ; 回合结束：延迟剩余回合递减；归零时部队回到初始位置
  ; ----------------------------------------------------------
  (:action advance-delay
    :parameters (?u - unit ?s - side ?h0 - hex)
    :precondition (and
      (turn-end ?s)
      (delayed ?u)
      (initial-pos ?u ?h0)
      (>= (delay-turns ?s) 1)
    )
    :effect (and
      (decrease (delay-turns ?s) 1)
      (when (= (delay-turns ?s) 1)
        (and
          (not (delayed ?u))
          (at ?u ?h0)))
    )
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. “当前处于行军命令下”：march-order ?u ?h 由 20.0 的行军命令写入。
; 2. “折返行军/回到初始位置”：initial-pos 预计算；advance-delay 归零
;    时把部队放回。
; 3. “不能移动”：delayed-move-ok 供 7.0 的移动前置读取；没有接触时
;    移动被禁止。
; 4. “5 格内接触”：within-5 与 contact 由地图/接触数据预计算。
; 5. 5/7 与 -2 分：5/7 按卡面数据赋给该方移动力；-2 分由 vp 处理。
; ============================================================
