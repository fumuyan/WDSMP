; ============================================================
; 《拿破仑的孤注一掷》卡牌 25「增援提前到达 ★」—— PDDL 2.2
;
; 卡面（到达卡牌 4/6，-3 分数，牌堆 ②，★）：
;   增援时间表上的下一支增援部队会提前到达。
;   掷一颗六面骰：1-2=1 回合；3-4=2 回合；5-6=3 回合。
;   将该部队放在回合记录表上自当前回合之后 1/2/3 回合的位置。
;   如果某编制到达的时间横跨数个回合，则该编制的各部分都会提前
;   同样的回合数到达。
;   * 战役游戏查看回合记录表上随后几天抵达的部队。
;
; 规则接口：
;   19.0 增援与到达时间表；2.0 回合记录表；24.4 卡牌移动力；
;   24.23 胜利点数（本卡 -3）。
;
; 建模约定：
;   - 打卡：-3 分、4/6，置 early-arrival-pending。
;   - 掷骰：arrival-roll 三支各 2/6，把 advance-turns 写成 1/2/3。
;   - 应用：apply-early-arrival 把下一支增援的 arrival-turn 减去
;     advance-turns，置 early-arrived 并清 pending。
;   - 编制横跨多回合：本域按单位逐个提前；同一编制各部分的提前量
;     相同（问题数据里用同一个 advance-turns）。
; ============================================================
(define (domain napoleon-card-25-early-reinforcement)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :probabilistic-effects
  )
  (:types
    side card card-type unit - object
  )
  (:constants
    arrival - card-type
  )
  (:predicates
    ; ---- 卡牌与回合 ----
    (in-hand ?c - card ?s - side)
    (card-type ?c - card ?t - card-type)
    (played ?c - card)
    (phase-card ?s - side)
    ; ---- 增援与到达 ----
    (reinforcement ?u - unit)
    (early-arrival-pending ?s - side)
    (early-arrived ?u - unit)
  )
  (:functions
    (inf-mp ?c - card)      ; 24.4：卡牌顶部步兵移动力 4
    (cav-mp ?c - card)      ; 24.4：卡牌顶部骑兵移动力 6
    (vp ?c - card)          ; 24.23：胜利点数 -3
    (deck-count ?c - card)  ; 牌堆中的数量 2
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (score ?s - side)
    (arrival-turn ?u - unit)   ; 19.0：到达回合
    (advance-turns ?s - side)  ; 本卡掷出的提前回合数 1/2/3
  )

  ; ----------------------------------------------------------
  ; 打出卡牌 25：-3 分，4/6，开“提前到达”
  ; ----------------------------------------------------------
  (:action play-arrival-card-25
    :parameters (?c - card ?s - side)
    :precondition (and
      (phase-card ?s)
      (in-hand ?c ?s)
      (card-type ?c arrival)
      (not (played ?c))
    )
    :effect (and
      (played ?c)
      (increase (score ?s) (vp ?c))
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (early-arrival-pending ?s)
    )
  )

  ; ----------------------------------------------------------
  ; 掷骰：1-2 → 1 回合；3-4 → 2 回合；5-6 → 3 回合
  ; ----------------------------------------------------------
  (:action arrival-roll
    :parameters (?s - side)
    :precondition (early-arrival-pending ?s)
    :effect (probabilistic
      (/ 2 6) (assign (advance-turns ?s) 1)
      (/ 2 6) (assign (advance-turns ?s) 2)
      (/ 2 6) (assign (advance-turns ?s) 3))
  )

  ; ----------------------------------------------------------
  ; 应用：下一支增援提前 advance-turns 回合
  ; ----------------------------------------------------------
  (:action apply-early-arrival
    :parameters (?u - unit ?s - side)
    :precondition (and
      (early-arrival-pending ?s)
      (reinforcement ?u)
      (>= (advance-turns ?s) 1)
    )
    :effect (and
      (decrease (arrival-turn ?u) (advance-turns ?s))
      (early-arrived ?u)
      (not (early-arrival-pending ?s))
    )
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. “下一支增援”：问题文件用 reinforcement + arrival-turn 选出下一支；
;    本域不实现增援时间表的排序。
; 2. “横跨数个回合的编制”：同一编制的各部分用同一个 advance-turns
;    逐个提前；若要以编制为整体移动，可加 formation 参数。
; 3. “战役游戏/随后几天”：本域只按回合数提前；战役日历的映射交给
;    问题生成器。
; 4. 4/6 与 -3 分：4/6 按卡面数据赋给该方移动力；-3 分由 vp 处理。
; ============================================================
