; ============================================================
; 《拿破仑的孤注一掷》卡牌 15「炮声 ★」—— PDDL 2.2
;
; 卡面（行军卡牌 4/6，-1 分数，牌堆 ①）：
;   任一己方部队可以向同一张地图上的在前一回合中作为己方炮击目标
;   的任一格行军。
;   “向炮声行军”是一项临时行军命令，会持续到该部队与目标格相邻或
;   此行军命令因为其它原因被解除（20.23）。
;
; 规则接口：
;   20.1/20.22/20.23 行军命令；13.0/13.38 炮击与目标格；24.4 卡牌
;   移动力；24.23 胜利点数（本卡 -1）；24.38 ★ 长期生效。
;
; 建模约定：
;   - 打卡：-1 分、4/6，给目标部队下 march-order，并置
;     sound-of-guns + sound-card 关联卡/部队/目标。
;   - 目标格：bombardment-target ?h ?s 是“前一回合己方炮击目标”的
;     静态事实；由上一回合 13.0 的炮击结算写入。
;   - 结束条件：arrive-sound-of-guns 在部队与目标格相邻时清订单、
;     弃卡；cancel-sound-of-guns 按 20.23 清订单、弃卡并给 low-morale。
;   - “同一张地图”当前按单地图处理；多地图剧本需加 map 参数。
; ============================================================
(define (domain napoleon-card-15-sound-of-guns)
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
    (adjacent ?h1 - hex ?h2 - hex)
    ; ---- 炮击目标与行军命令 ----
    (bombardment-target ?h - hex ?s - side)
    (march-order ?u - unit ?h - hex)
    (sound-of-guns ?u - unit ?h - hex)
    (sound-card ?c - card ?u - unit ?h - hex)
    ; ---- 解除 ----
    (low-morale ?u - unit)
    (discarded ?c - card)
  )
  (:functions
    (inf-mp ?c - card)      ; 24.4：卡牌顶部步兵移动力 4
    (cav-mp ?c - card)      ; 24.4：卡牌顶部骑兵移动力 6
    (vp ?c - card)          ; 24.23：胜利点数 -1
    (deck-count ?c - card)  ; 牌堆中的数量 1
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (score ?s - side)
  )

  ; ----------------------------------------------------------
  ; 打出卡牌 15：向“炮声”（上一回合炮击目标格）行军
  ; ----------------------------------------------------------
  (:action play-march-card-15
    :parameters (?c - card ?s - side ?u - unit ?h - hex)
    :precondition (and
      (phase-command ?s)
      (in-hand ?c ?s)
      (card-type ?c march)
      (not (played ?c))
      (unit-side ?u ?s)
      (exists (?h0 - hex) (at ?u ?h0))
      (bombardment-target ?h ?s)
      ; 同一单位不再叠加另一条行军命令
      (not (exists (?h2 - hex) (march-order ?u ?h2)))
    )
    :effect (and
      (played ?c)
      (increase (score ?s) (vp ?c))
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (march-order ?u ?h)
      (sound-of-guns ?u ?h)
      (sound-card ?c ?u ?h)
    )
  )

  ; ----------------------------------------------------------
  ; 抵达：部队与目标格相邻，临时命令结束
  ; ----------------------------------------------------------
  (:action arrive-sound-of-guns
    :parameters (?c - card ?u - unit ?h - hex ?h0 - hex)
    :precondition (and
      (sound-of-guns ?u ?h)
      (sound-card ?c ?u ?h)
      (at ?u ?h0)
      (adjacent ?h0 ?h)
    )
    :effect (and
      (not (march-order ?u ?h))
      (not (sound-of-guns ?u ?h))
      (not (sound-card ?c ?u ?h))
      (discarded ?c)
    )
  )

  ; ----------------------------------------------------------
  ; 取消（20.23）：清订单、弃卡、单位低士气
  ; ----------------------------------------------------------
  (:action cancel-sound-of-guns
    :parameters (?c - card ?u - unit ?h - hex ?s - side)
    :precondition (and
      (phase-command ?s)
      (unit-side ?u ?s)
      (sound-of-guns ?u ?h)
      (sound-card ?c ?u ?h)
    )
    :effect (and
      (not (march-order ?u ?h))
      (not (sound-of-guns ?u ?h))
      (not (sound-card ?c ?u ?h))
      (discarded ?c)
      (low-morale ?u)
    )
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. “前一回合的炮击目标”：bombardment-target 由上一回合 13.0 的
;    炮击结算写入；本域只检查该静态事实。
; 2. “向炮声行军”：march-order 是目标，20.22/7.0 的移动沿用；
;    本域不重复逐格移动。
; 3. “与目标格相邻”：arrive-sound-of-guns 检查 at + adjacent；
;    满足即清订单并弃卡。
; 4. “其它原因解除”：cancel-sound-of-guns 按 20.23 处理，低士气
;    由 21.x 的士气流程恢复。
; 5. 5/7 与 -1 分：4/6 按卡面数据赋给该方移动力；-1 分由 vp 处理。
; ============================================================
