; ============================================================
; 《拿破仑的孤注一掷》卡牌 03「炮火掩护」—— PDDL 2.2
;
; 卡面（战术卡牌 4/6，0 分数，牌堆 ②）：
;   如果一个炮兵的射程和视线内包含正在进行撤退的己方单位，则该炮兵
;   可以在撤退过程中暂时干扰敌方控制区（被干扰的敌方控制区对撤退
;   没有影响，在撤退过程中忽略它），或取消一张在同一战斗阶段中打出
;   的骑兵追击卡牌。如果该炮兵是撤退堆叠中的一员，则会被消灭
;   （炮被丢弃了）。
;
; 规则接口：
;   24.36 战术卡：可在己方/敌方战斗阶段打出；在卡牌环节打出时用
;   4/6 移动力并忽略事件。24.4 卡牌移动力；24.23 胜利点数。
;   12.0 撤退；9.0 敌方控制区；13.0 炮兵射程/视线；14.0 骑兵追击。
;
; 建模约定：
;   - (in-range-los ?a ?u) 由地图/炮兵射程预计算（与 in-range4 同法）。
;   - 干扰 ZOC 用 (zoc-suppressed ?u)：12.0 的撤退动作对 u 忽略敌方
;     控制区；不删除敌 ZOC 本身。
;   - 取消追击用 (pursuit-played-this-phase ?p) +
;     (cancelled ?p)：14.0 的追击效果检查 (not (cancelled ?p))。
;   - 炮兵在撤退堆叠中时，条件效果置 (eliminated ?a) 并移出
;     (at ?a ?h)。
; ============================================================
(define (domain napoleon-card-03-artillery-cover)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :conditional-effects
  )
  (:types
    side card card-type unit hex - object
  )
  (:constants
    tactical - card-type
  )
  (:predicates
    ; ---- 卡牌与阶段 ----
    (in-hand ?c - card ?s - side)
    (card-type ?c - card ?t - card-type)
    (played ?c - card)
    (phase-card)
    (phase-combat)
    ; ---- 炮兵与撤退 ----
    (artillery ?a - unit)
    (unit-side ?u - unit ?s - side)
    (at ?u - unit ?h - hex)
    (retreating ?u - unit)
    (in-retreat-stack ?a - unit)
    (in-range-los ?a - unit ?u - unit)
    (zoc-suppressed ?u - unit)
    ; ---- 骑兵追击 ----
    (cavalry-pursuit ?p - card)
    (pursuit-played-this-phase ?p - card)
    (cancelled ?p - card)
    ; ---- 消灭 ----
    (eliminated ?a - unit)
  )
  (:functions
    (inf-mp ?c - card)      ; 24.4：卡牌顶部步兵移动力 4
    (cav-mp ?c - card)      ; 24.4：卡牌顶部骑兵移动力 6
    (vp ?c - card)          ; 24.23：胜利点数 0
    (deck-count ?c - card)  ; 牌堆中的数量 2
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (score ?s - side)
  )

  ; ----------------------------------------------------------
  ; 24.36：在卡牌环节打出，只用 4/6 移动力，忽略事件
  ; ----------------------------------------------------------
  (:action play-tactical-card-03-for-movement
    :parameters (?c - card ?s - side)
    :precondition (and
      (phase-card)
      (in-hand ?c ?s)
      (card-type ?c tactical)
      (not (played ?c))
    )
    :effect (and
      (played ?c)
      (increase (score ?s) (vp ?c))
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
    )
  )

  ; ----------------------------------------------------------
  ; 战斗阶段用法 A：干扰敌方控制区，掩护撤退
  ; ----------------------------------------------------------
  (:action play-tactical-card-03-suppress-zoc
    :parameters (?c - card ?s - side ?a ?u - unit ?h - hex)
    :precondition (and
      (phase-combat)
      (in-hand ?c ?s)
      (card-type ?c tactical)
      (not (played ?c))
      (artillery ?a)
      (unit-side ?a ?s)
      (at ?a ?h)
      (retreating ?u)
      (unit-side ?u ?s)
      (in-range-los ?a ?u)
      (not (zoc-suppressed ?u))
    )
    :effect (and
      (played ?c)
      (increase (score ?s) (vp ?c))
      (zoc-suppressed ?u)
      ; 炮兵自己在撤退堆叠中：被消灭（炮被丢弃了）
      (when (in-retreat-stack ?a)
        (and (eliminated ?a)
             (not (at ?a ?h))))
    )
  )

  ; ----------------------------------------------------------
  ; 战斗阶段用法 B：取消同一战斗阶段的骑兵追击卡
  ; ----------------------------------------------------------
  (:action play-tactical-card-03-cancel-pursuit
    :parameters (?c - card ?s - side ?a ?u - unit ?p - card ?h - hex)
    :precondition (and
      (phase-combat)
      (in-hand ?c ?s)
      (card-type ?c tactical)
      (not (played ?c))
      (artillery ?a)
      (unit-side ?a ?s)
      (at ?a ?h)
      (retreating ?u)
      (unit-side ?u ?s)
      (in-range-los ?a ?u)
      (cavalry-pursuit ?p)
      (pursuit-played-this-phase ?p)
      (not (cancelled ?p))
    )
    :effect (and
      (played ?c)
      (increase (score ?s) (vp ?c))
      (cancelled ?p)
      (when (in-retreat-stack ?a)
        (and (eliminated ?a)
             (not (at ?a ?h))))
    )
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. 炮兵射程/视线：in-range-los 由地图几何与 13.0 的射程表预计算；
;    本域只检查该静态事实。
; 2. 干扰 ZOC：“被干扰的敌方控制区对撤退没有影响”落成
;    (zoc-suppressed ?u)；12.0 的撤退动作对 u 跳过敌方控制区检查，
;    敌 ZOC 本身仍存在。
; 3. 取消追击：“同一战斗阶段中打出的骑兵追击卡”由 24.x/14.0 的
;    打出动作置 (pursuit-played-this-phase ?p)；本域置 (cancelled ?p)，
;    14.0 的追击效果检查 (not (cancelled ?p))。
; 4. 炮兵自毁：in-retreat-stack 由 12.0 的撤退堆叠记录；本域在效果里
;    同时置 eliminated 并把炮兵移出地图。
; 5. 24.36 的卡牌环节用法只给 4/6 移动力、不使用事件；本域用
;    play-tactical-card-03-for-movement 单列。
; ============================================================
