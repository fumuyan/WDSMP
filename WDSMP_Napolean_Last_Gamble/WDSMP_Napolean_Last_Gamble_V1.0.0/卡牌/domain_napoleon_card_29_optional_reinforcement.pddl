; ============================================================
; 《拿破仑的孤注一掷》卡牌 29「候补增援 ★」—— PDDL 2.2
;
; 卡面（到达卡牌 4/6，-3 分数，牌堆 ④，★）：
;   根据（剧本信息中的“候补增援”）所示顺序获得一组增援。
;   如果在全部增援都已进场之后打出此卡牌，则忽略此卡牌的胜利点数
;   损失。掷骰以判定增援到达的回合。
;   增援在本回合之后：1,2=1 回合；3,4=2 回合；5,6=3 回合。
;   到达（见 24.72）。
;
; 规则接口：
;   24.72 候补增援的到达；19.0 增援与到达时间表；2.0 回合记录表；
;   24.4 卡牌移动力；24.23 胜利点数（本卡 -3，全部增援已进场时忽略）。
;
; 建模约定：
;   - 打卡：置 optional-arrival-pending；若 all-reinforcements-entered
;     不成立则扣 -3 分，成立则不扣。
;   - 掷骰：1-2 → 1 回合；3-4 → 2 回合；5-6 → 3 回合（三支各 2/6）。
;   - 应用：把候补增援的 arrival-turn 赋为 current-turn + advance-turns，
;     置 arrived 并清 pending。
;   - “获得一组增援”：问题文件用 optional-reinforcement 表示该组；
;     本域不复制剧本的候补序列。
; ============================================================
(define (domain napoleon-card-29-optional-reinforcement)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :conditional-effects :probabilistic-effects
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
    ; ---- 候补增援与到达 ----
    (optional-reinforcement ?u - unit)
    (all-reinforcements-entered ?s - side)
    (optional-arrival-pending ?s - side)
    (arrived ?u - unit)
  )
  (:functions
    (inf-mp ?c - card)      ; 24.4：卡牌顶部步兵移动力 4
    (cav-mp ?c - card)      ; 24.4：卡牌顶部骑兵移动力 6
    (vp ?c - card)          ; 24.23：胜利点数 -3
    (deck-count ?c - card)  ; 牌堆中的数量 4
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (score ?s - side)
    (current-turn ?s - side)
    (advance-turns ?s - side)
    (arrival-turn ?u - unit)   ; 24.72：到达回合
  )

  ; ----------------------------------------------------------
  ; 打出卡牌 29：全部增援已进场则不扣分，否则扣 -3
  ; ----------------------------------------------------------
  (:action play-arrival-card-29
    :parameters (?c - card ?s - side)
    :precondition (and
      (phase-card ?s)
      (in-hand ?c ?s)
      (card-type ?c arrival)
      (not (played ?c))
    )
    :effect (and
      (played ?c)
      (when (not (all-reinforcements-entered ?s))
        (increase (score ?s) (vp ?c)))
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (optional-arrival-pending ?s)
    )
  )

  ; ----------------------------------------------------------
  ; 掷骰：1-2 → 1 回合；3-4 → 2 回合；5-6 → 3 回合
  ; ----------------------------------------------------------
  (:action optional-arrival-roll
    :parameters (?s - side)
    :precondition (optional-arrival-pending ?s)
    :effect (probabilistic
      (/ 2 6) (assign (advance-turns ?s) 1)
      (/ 2 6) (assign (advance-turns ?s) 2)
      (/ 2 6) (assign (advance-turns ?s) 3))
  )

  ; ----------------------------------------------------------
  ; 应用：候补增援在本回合之后的第 advance-turns 回合到达
  ; ----------------------------------------------------------
  (:action apply-optional-arrival
    :parameters (?u - unit ?s - side)
    :precondition (and
      (optional-arrival-pending ?s)
      (optional-reinforcement ?u)
      (>= (advance-turns ?s) 1)
    )
    :effect (and
      (assign (arrival-turn ?u)
              (+ (current-turn ?s) (advance-turns ?s)))
      (arrived ?u)
      (not (optional-arrival-pending ?s))
    )
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. “全部增援已进场”：all-reinforcements-entered 由剧本/增援时间表
;    的流程写入；本卡据此决定是否扣 -3 分。
; 2. “一组增援/候补顺序”：optional-reinforcement 由剧本信息选出；
;    本域不复制候补序列。
; 3. 掷骰：optional-arrival-roll 三支各 2/6；问题可预置结果。
; 4. 到达：arrival-turn = current-turn + advance-turns；24.72 的进场
;    动作读取该值。
; 5. 4/6 与 -3 分：4/6 按卡面数据赋给该方移动力；-3 分由 vp 处理。
; ============================================================
