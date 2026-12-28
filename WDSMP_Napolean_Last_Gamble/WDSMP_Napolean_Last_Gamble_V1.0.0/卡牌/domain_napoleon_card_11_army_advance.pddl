; ============================================================
; 《拿破仑的孤注一掷》卡牌 11「全军前进」—— PDDL 2.2
;
; 卡面（行军卡牌 4/6，-1 分数，牌堆 ①）：
;   玩家可以自由指派任意 2 个有补给的堆叠或编制自动通过主动性
;   检定，使它们能在主动移动环节中移动。
;   这些单位和军官脱离指挥。
;
; 规则接口：
;   6.31/6.32 主动性检定；6.2 接受指挥；17.0 补给；24.4 卡牌移动力；
;   24.23 胜利点数（本卡 -1）；24.x 行军卡牌。
;
; 建模约定：
;   - 打卡：-1 分、4/6 移动力、置 army-advance 并把
;     army-advance-used 清零。
;   - “2 个有补给的堆叠/编制”：army-advance-formation 每次选一个
;     编制，前置 formation-in-supply（派生：编制内所有战斗单位都在
;     补给）与 army-advance-used < 2。
;   - “自动通过主动性检定”：给编制内战斗单位置 passed，6.32 的
;     may-move 直接放行。
;   - “这些单位和军官脱离指挥”：给编制内战斗单位置 out-of-command
;     并删 in-command；军官同理。
; ============================================================
(define (domain napoleon-card-11-army-advance)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :conditional-effects :derived-predicates
  )
  (:types
    side card card-type formation unit - object
  )
  (:constants
    march - card-type
  )
  (:predicates
    ; ---- 卡牌与回合 ----
    (in-hand ?c - card ?s - side)
    (card-type ?c - card ?t - card-type)
    (played ?c - card)
    (phase-command ?s - side)
    ; ---- 编制与补给 ----
    (formation-side ?f - formation ?s - side)
    (formation-of ?u - unit ?f - formation)
    (combat-unit ?u - unit)
    (officer ?o - unit)
    (in-supply ?u - unit ?s - side)
    (formation-in-supply ?f - formation ?s - side)
    ; ---- 指挥/检定 ----
    (in-command ?u - unit)
    (out-of-command ?u - unit)
    (passed ?u - unit)
    ; ---- 本卡状态 ----
    (army-advance ?s - side)
    (army-advanced ?f - formation)
  )
  (:functions
    (inf-mp ?c - card)      ; 24.4：卡牌顶部步兵移动力 4
    (cav-mp ?c - card)      ; 24.4：卡牌顶部骑兵移动力 6
    (vp ?c - card)          ; 24.23：胜利点数 -1
    (deck-count ?c - card)  ; 牌堆中的数量 1
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (score ?s - side)
    (army-advance-used ?s - side)  ; 已指派编制数，上限 2
  )

  ; ----------------------------------------------------------
  ; 编制补给：编制内所有战斗单位都在补给
  ; ----------------------------------------------------------
  (:derived (formation-in-supply ?f - formation ?s - side)
    (forall (?u - unit)
      (imply (and (formation-of ?u ?f) (combat-unit ?u))
             (in-supply ?u ?s))))

  ; ----------------------------------------------------------
  ; 打出卡牌 11：-1 分，开“全军前进”指派窗口
  ; ----------------------------------------------------------
  (:action play-march-card-11
    :parameters (?c - card ?s - side)
    :precondition (and
      (phase-command ?s)
      (in-hand ?c ?s)
      (card-type ?c march)
      (not (played ?c))
    )
    :effect (and
      (played ?c)
      (increase (score ?s) (vp ?c))
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (army-advance ?s)
      (assign (army-advance-used ?s) 0)
    )
  )

  ; ----------------------------------------------------------
  ; 指派一个编制：自动通过检定，但单位与军官脱离指挥
  ; ----------------------------------------------------------
  (:action army-advance-formation
    :parameters (?f - formation ?s - side)
    :precondition (and
      (army-advance ?s)
      (formation-side ?f ?s)
      (formation-in-supply ?f ?s)
      (not (army-advanced ?f))
      (< (army-advance-used ?s) 2)
    )
    :effect (and
      (army-advanced ?f)
      (increase (army-advance-used ?s) 1)
      ; 战斗单位：自动通过检定，并脱离指挥
      (forall (?u - unit)
        (when (and (formation-of ?u ?f) (combat-unit ?u))
          (and (passed ?u)
               (out-of-command ?u)
               (not (in-command ?u)))))
      ; 军官：脱离指挥
      (forall (?o - unit)
        (when (and (formation-of ?o ?f) (officer ?o))
          (and (out-of-command ?o)
               (not (in-command ?o)))))
    )
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. “有补给的堆叠/编制”：formation-in-supply 为派生，要求编制内
;    所有战斗单位在 17.0 补给；本域不重算补给线。
; 2. “自动通过主动性检定”：置 passed；6.32 的 may-move 派生
;    (or effectively-in-command passed) 放行，不需要掷骰。
; 3. “这些单位和军官脱离指挥”：置 out-of-command、删 in-command；
;    6.2 的指挥闭包不再把这些单位算作接受指挥。
; 4. “任意 2 个”：army-advance-used 累计，<2 才可再指派。
; 5. “堆叠或编制”：本域以 formation 承载目标；若要按 hex 堆叠，
;    可把参数换成 hex 并聚合该格所有单位。
; ============================================================
