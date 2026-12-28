; ============================================================
; 《拿破仑的孤注一掷》卡牌 24（红色 / 反法同盟）「脱离接触」
; —— PDDL 2.2
;
; 卡面（战术卡牌 4/6，-2 分数，牌堆 ①）：
;   普鲁士部队可以逃走并摆脱接触。
;   战前撤退（10.2）的规则适用于所有与骑兵或侦骑堆叠的普鲁士步兵和
;   炮兵单位。
;
; 规则接口：
;   10.2 战前撤退；9.0 敌方控制区；14.0 骑兵/侦骑；24.4 卡牌移动力；
;   24.23 胜利点数（本卡 -2）。
;
; 建模约定：
;   - 打卡：-2 分、4/6；置 break-contact。
;   - pre-battle-retreat-ok 派生：break-contact 期间，普鲁士步兵/炮兵
;     单位只要与己方骑兵或侦骑同格，就能使用 10.2 的战前撤退。
;   - 实际撤退仍由 10.2 的动作执行；本域只提供资格派生。
; ============================================================
(define (domain napoleon-card-24-break-contact)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :disjunctive-preconditions :existential-preconditions
    :derived-predicates
  )
  (:types
    side card card-type unit hex - object
  )
  (:constants
    tactical - card-type
  )
  (:predicates
    ; ---- 卡牌与回合 ----
    (in-hand ?c - card ?s - side)
    (card-type ?c - card ?t - card-type)
    (played ?c - card)
    (phase-combat ?s - side)
    ; ---- 普鲁士部队 ----
    (unit-side ?u - unit ?s - side)
    (prussian ?u - unit)
    (infantry ?u - unit)
    (artillery ?u - unit)
    (cavalry ?u - unit)
    (vedette ?u - unit)
    (at ?u - unit ?h - hex)
    ; ---- 本卡效果 ----
    (break-contact ?s - side)
    (pre-battle-retreat-ok ?u - unit ?s - side)
  )
  (:functions
    (inf-mp ?c - card)      ; 24.4：卡牌顶部步兵移动力 4
    (cav-mp ?c - card)      ; 24.4：卡牌顶部骑兵移动力 6
    (vp ?c - card)          ; 24.23：胜利点数 -2
    (deck-count ?c - card)  ; 牌堆中的数量 1
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (score ?s - side)
  )

  ; ----------------------------------------------------------
  ; 与骑兵/侦骑同格的普鲁士步兵/炮兵可以用 10.2 战前撤退
  ; ----------------------------------------------------------
  (:derived (pre-battle-retreat-ok ?u - unit ?s - side)
    (and
      (break-contact ?s)
      (prussian ?u)
      (unit-side ?u ?s)
      (or (infantry ?u) (artillery ?u))
      (exists (?v - unit ?h - hex)
        (and (or (cavalry ?v) (vedette ?v))
             (unit-side ?v ?s)
             (at ?u ?h) (at ?v ?h)))))

  ; ----------------------------------------------------------
  ; 打出卡牌 24：-2 分，4/6；开脱离接触
  ; ----------------------------------------------------------
  (:action play-tactical-card-24-red
    :parameters (?c - card ?s - side)
    :precondition (and
      (phase-combat ?s)
      (in-hand ?c ?s)
      (card-type ?c tactical)
      (not (played ?c))
    )
    :effect (and
      (played ?c)
      (increase (score ?s) (vp ?c))
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (break-contact ?s)
    )
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. “普鲁士部队”：prussian 由编制数据给出；本卡只对普鲁士生效。
; 2. “与骑兵或侦骑堆叠”：用同格检查；骑兵/侦骑任一即可。
; 3. “战前撤退（10.2）”：pre-battle-retreat-ok 供 10.2 的撤退动作
;    读取；本域不复制撤退流程。
; 4. 4/6 与 -2 分：4/6 按卡面数据赋给该方移动力；-2 分由 vp 处理。
; ============================================================
