; ============================================================
; 《拿破仑的孤注一掷》卡牌 08「接敌行军 ★」—— PDDL 2.2
;
; 卡面（行军卡牌 5/7，0 分数，牌堆 ②，★ 长期生效）：
;   额外行军命令：在此命令下的一支部队可以在每个己方移动阶段中
;   移动。此额外行军命令需遵守行军命令规则（见 20.0）。
;   持续效果：将此卡牌放到地图上，直到该部队抵达目的地或此行军
;   命令被取消。
;
; 规则接口：
;   20.0 行军命令（20.1 资格、20.22 移动、20.23 取消）；24.38 ★
;   长期生效；24.4 卡牌移动力；24.23 胜利点数（本卡 0）。
;
; 建模约定：
;   - 打卡 = 下额外行军命令：置 march-order + extra-march-order，
;     并把卡放到地图上（card-on-map + card-order 关联卡/单位/目标）。
;   - “可以在每个己方移动阶段中移动”沿用 20.22/7.0：march-order 是
;     目标，单位每回合向目标移动；本域不重复移动动作。
;   - 抵达目的地：arrive-extra-march 清订单、把卡移出地图并置 discarded。
;   - 取消：cancel-extra-march 按 20.23 清订单、弃卡，并给 low-morale。
; ============================================================
(define (domain napoleon-card-08-approach-march)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :existential-preconditions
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
    (long-term ?c - card)
    (phase-command ?s - side)
    ; ---- 部队与地图 ----
    (unit-side ?u - unit ?s - side)
    (at ?u - unit ?h - hex)
    ; ---- 行军命令 ----
    (march-order ?u - unit ?h - hex)
    (extra-march-order ?u - unit ?h - hex)
    ; ---- 卡牌长期状态 ----
    (card-on-map ?c - card)
    (card-order ?c - card ?u - unit ?h - hex)
    (discarded ?c - card)
    (low-morale ?u - unit)
  )
  (:functions
    (inf-mp ?c - card)      ; 24.4：卡牌顶部步兵移动力 5
    (cav-mp ?c - card)      ; 24.4：卡牌顶部骑兵移动力 7
    (vp ?c - card)          ; 24.23：胜利点数 0
    (deck-count ?c - card)  ; 牌堆中的数量 2
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (score ?s - side)
  )

  ; ----------------------------------------------------------
  ; 打出卡牌 08：下额外行军命令，把卡放到地图上
  ; ----------------------------------------------------------
  (:action play-march-card-08
    :parameters (?c - card ?s - side ?u - unit ?h - hex)
    :precondition (and
      (phase-command ?s)
      (in-hand ?c ?s)
      (card-type ?c march)
      (not (played ?c))
      (unit-side ?u ?s)
      (exists (?h0 - hex) (at ?u ?h0))
      ; 同一单位不再叠加另一条行军命令
      (not (exists (?h2 - hex) (march-order ?u ?h2)))
    )
    :effect (and
      (played ?c)
      (increase (score ?s) (vp ?c))
      ; 24.4：卡牌顶部 5/7 移动力（与其他卡一致地赋给该方）
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (march-order ?u ?h)
      (extra-march-order ?u ?h)
      (card-on-map ?c)
      (card-order ?c ?u ?h)
    )
  )

  ; ----------------------------------------------------------
  ; 抵达目的地：订单结束，卡离开地图
  ; ----------------------------------------------------------
  (:action arrive-extra-march
    :parameters (?c - card ?u - unit ?h - hex)
    :precondition (and
      (card-on-map ?c)
      (card-order ?c ?u ?h)
      (extra-march-order ?u ?h)
      (at ?u ?h)
    )
    :effect (and
      (not (march-order ?u ?h))
      (not (extra-march-order ?u ?h))
      (not (card-order ?c ?u ?h))
      (not (card-on-map ?c))
      (discarded ?c)
    )
  )

  ; ----------------------------------------------------------
  ; 取消行军命令（20.23）：订单结束，卡离开地图，单位低士气
  ; ----------------------------------------------------------
  (:action cancel-extra-march
    :parameters (?c - card ?u - unit ?h - hex ?s - side)
    :precondition (and
      (phase-command ?s)
      (unit-side ?u ?s)
      (card-on-map ?c)
      (card-order ?c ?u ?h)
      (extra-march-order ?u ?h)
    )
    :effect (and
      (not (march-order ?u ?h))
      (not (extra-march-order ?u ?h))
      (not (card-order ?c ?u ?h))
      (not (card-on-map ?c))
      (discarded ?c)
      (low-morale ?u)
    )
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. “每个己方移动阶段中移动”：沿用 20.22 的行军命令移动（最慢单位
;    速度、向目标最短路径）；本域只维护订单状态，不重复 7.0 的逐格
;    移动动作。
; 2. “抵达目的地”：at ?u ?h 为真时 arrive-extra-march 清订单并弃卡；
;    卡离开地图（card-on-map 删除）。
; 3. “行军命令被取消”：按 20.23 的取消，低士气至玩家回合结束；
;    本域置 low-morale 并由 21.x 的士气流程恢复。
; 4. 单位代表“一支部队”：本域用 unit 参数表示受领额外命令的部队；
;    若要以编制/堆叠为单位，可加 formation/stack 参数并把
;    march-order 改成面向编制。
; 5. 5/7 与 0 分：5/7 按卡面数据赋给该方移动力；0 分不减分。
; ============================================================
