; ============================================================
; 《拿破仑的孤注一掷》卡牌 13「渗透」—— PDDL 2.2
;
; 卡面（行军卡牌 5/7，-1 分数，牌堆 ②）：
;   （仅）骑兵与侦骑可以在本回合移动穿过敌方控制区。但它们不能
;   直接从一个敌方控制区移动至另一个敌方控制区。
;   回避：（仅）骑兵与侦骑可以在己方移动阶段开始时自动从敌方控制区
;   脱离接触。（从敌方控制区脱离接触通常仅限于战前撤退。）
;
; 规则接口：
;   9.0 敌方控制区；7.0 移动；10.21 战前撤退；24.4 卡牌移动力；
;   24.23 胜利点数（本卡 -1）。
;
; 建模约定：
;   - 打卡：-1 分、5/7，置 infiltration-turn + evasion-turn。
;   - can-pass-ezoc 派生：本回合 + 该方 + 骑兵/侦骑；7.0 的移动
;     前置消费。
;   - infiltration-move-ok 派生：起点与终点不能同时在敌方控制区。
;   - evade 在 phase-move-start 清 in-ezoc 并置 zoc-ignored；只对
;     骑兵/侦骑。
;   - end-infiltration-turn 在 turn-end 清两个本回合标志。
; ============================================================
(define (domain napoleon-card-13-infiltration)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :disjunctive-preconditions :existential-preconditions
    :derived-predicates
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
    (phase-move-start ?s - side)
    (turn-end ?s - side)
    ; ---- 骑兵/侦骑与地图 ----
    (unit-side ?u - unit ?s - side)
    (cavalry ?u - unit)
    (vedette ?u - unit)
    (at ?u - unit ?h - hex)
    (in-ezoc ?u - unit)
    (ezoc-hex ?h - hex ?s - side)
    (zoc-ignored ?u - unit)
    ; ---- 本卡效果 ----
    (infiltration-turn ?s - side)
    (evasion-turn ?s - side)
    (can-pass-ezoc ?u - unit ?s - side)
    (infiltration-move-ok ?u - unit ?from - hex ?to - hex ?s - side)
  )
  (:functions
    (inf-mp ?c - card)      ; 24.4：卡牌顶部步兵移动力 5
    (cav-mp ?c - card)      ; 24.4：卡牌顶部骑兵移动力 7
    (vp ?c - card)          ; 24.23：胜利点数 -1
    (deck-count ?c - card)  ; 牌堆中的数量 2
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (score ?s - side)
  )

  ; ----------------------------------------------------------
  ; 本回合骑兵/侦骑可穿过敌方控制区
  ; ----------------------------------------------------------
  (:derived (can-pass-ezoc ?u - unit ?s - side)
    (and
      (infiltration-turn ?s)
      (unit-side ?u ?s)
      (or (cavalry ?u) (vedette ?u))))

  ; ----------------------------------------------------------
  ; 不能直接从 ZOC 到 ZOC
  ; ----------------------------------------------------------
  (:derived (infiltration-move-ok ?u - unit ?from - hex ?to - hex ?s - side)
    (and
      (can-pass-ezoc ?u ?s)
      (not (and (ezoc-hex ?from ?s) (ezoc-hex ?to ?s)))))

  ; ----------------------------------------------------------
  ; 打出卡牌 13：-1 分，5/7，开“渗透/回避”本回合效果
  ; ----------------------------------------------------------
  (:action play-march-card-13
    :parameters (?c - card ?s - side)
    :precondition (and
      (phase-card ?s)
      (in-hand ?c ?s)
      (card-type ?c march)
      (not (played ?c))
    )
    :effect (and
      (played ?c)
      (increase (score ?s) (vp ?c))
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (infiltration-turn ?s)
      (evasion-turn ?s)
    )
  )

  ; ----------------------------------------------------------
  ; 回避：移动阶段开始时，骑兵/侦骑自动脱离敌方控制区
  ; ----------------------------------------------------------
  (:action evade
    :parameters (?u - unit ?s - side)
    :precondition (and
      (phase-move-start ?s)
      (evasion-turn ?s)
      (unit-side ?u ?s)
      (or (cavalry ?u) (vedette ?u))
      (in-ezoc ?u)
    )
    :effect (and
      (not (in-ezoc ?u))
      (zoc-ignored ?u)
    )
  )

  ; ----------------------------------------------------------
  ; 本回合结束：清渗透/回避标志
  ; ----------------------------------------------------------
  (:action end-infiltration-turn
    :parameters (?s - side)
    :precondition (and
      (turn-end ?s)
      (infiltration-turn ?s)
    )
    :effect (and
      (not (infiltration-turn ?s))
      (not (evasion-turn ?s))
    )
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. “穿过敌方控制区”：can-pass-ezoc 供 7.0 的 move 前置使用；本域
;    不重复移动动作，也不修改 9.0 的 ZOC 定义。
; 2. “不能 ZOC→ZOC”：infiltration-move-ok 要求 from/to 不同时在
;    敌方控制区；7.0 的 move 以该派生作为前置。
; 3. “回避”：evade 只对骑兵/侦骑，清 in-ezoc 并置 zoc-ignored；
;    7.0 在该移动阶段放行脱离。
; 4. 效果只在本回合：end-infiltration-turn 在 turn-end 清
;    infiltration-turn/evasion-turn。
; 5. 5/7 与 -1 分：5/7 按卡面数据赋给该方移动力；-1 分由 vp 处理。
; ============================================================
