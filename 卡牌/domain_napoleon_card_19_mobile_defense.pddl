; ============================================================
; 《拿破仑的孤注一掷》卡牌 19「机动防御」—— PDDL 2.2
;
; 卡面（行军卡牌 4/6，-1 分数，牌堆 ②）：
;   在接下来的己方移动阶段开始时，所有包含至少一个骑兵单位的部队
;   可以自动从敌方控制区脱离接触。
;   从敌方控制区脱离接触的单位可以在该阶段继续自由移动。
;
; 规则接口：
;   7.0/9.0 移动与敌方控制区；10.21 战前撤退；24.4 卡牌移动力；
;   24.23 胜利点数（本卡 -1）。
;
; 建模约定：
;   - 打卡：-1 分、4/6，置 mobile-defense-turn。
;   - “包含至少一个骑兵单位的部队”：formation-has-cavalry 派生
;     （编制内存在骑兵单位）。
;   - 移动阶段开始时：mobile-defense-disengage 对该编制内所有
;     in-ezoc 单位清 in-ezoc、置 zoc-ignored；后者供 7.0 在该阶段
;     自由移动。
;   - 没有骑兵的编制（如纯步兵）前置失败，不能脱离。
; ============================================================
(define (domain napoleon-card-19-mobile-defense)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :existential-preconditions :derived-predicates
  )
  (:types
    side card card-type unit formation - object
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
    (phase-move-start ?s - side)
    ; ---- 编制与部队 ----
    (unit-side ?u - unit ?s - side)
    (formation-side ?f - formation ?s - side)
    (formation-of ?u - unit ?f - formation)
    (cavalry ?u - unit)
    (in-ezoc ?u - unit)
    ; ---- 本卡效果 ----
    (mobile-defense-turn ?s - side)
    (mobile-defense-done ?f - formation)
    (zoc-ignored ?u - unit)
    (formation-has-cavalry ?f - formation)
  )
  (:functions
    (inf-mp ?c - card)      ; 24.4：卡牌顶部步兵移动力 4
    (cav-mp ?c - card)      ; 24.4：卡牌顶部骑兵移动力 6
    (vp ?c - card)          ; 24.23：胜利点数 -1
    (deck-count ?c - card)  ; 牌堆中的数量 2
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (score ?s - side)
  )

  ; ----------------------------------------------------------
  ; 编制内至少有一个骑兵单位
  ; ----------------------------------------------------------
  (:derived (formation-has-cavalry ?f - formation)
    (exists (?c - unit)
      (and (formation-of ?c ?f) (cavalry ?c))))

  ; ----------------------------------------------------------
  ; 打出卡牌 19：-1 分，4/6，开“机动防御”
  ; ----------------------------------------------------------
  (:action play-march-card-19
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
      (mobile-defense-turn ?s)
    )
  )

  ; ----------------------------------------------------------
  ; 移动阶段开始时：含骑兵的编制自动脱离敌方控制区
  ; ----------------------------------------------------------
  (:action mobile-defense-disengage
    :parameters (?f - formation ?s - side)
    :precondition (and
      (phase-move-start ?s)
      (mobile-defense-turn ?s)
      (formation-side ?f ?s)
      (formation-has-cavalry ?f)
      (not (mobile-defense-done ?f))
    )
    :effect (and
      (forall (?u - unit)
        (when (and (formation-of ?u ?f) (in-ezoc ?u))
          (and (not (in-ezoc ?u))
               (zoc-ignored ?u))))
      (mobile-defense-done ?f)
    )
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. “包含至少一个骑兵单位”：formation-has-cavalry 派生检查编制内
;    存在 cavalry；纯步兵编制不满足。
; 2. “自动脱离接触”：对编制内所有 in-ezoc 单位清 in-ezoc 并置
;    zoc-ignored；7.0 在该移动阶段按 zoc-ignored 放行。
; 3. “继续自由移动”：zoc-ignored 供本阶段后续移动使用；阶段结束
;    由 7.0/2.1 的流程清除。
; 4. 4/6 与 -1 分：4/6 按卡面数据赋给该方移动力；-1 分由 vp 处理。
; ============================================================
