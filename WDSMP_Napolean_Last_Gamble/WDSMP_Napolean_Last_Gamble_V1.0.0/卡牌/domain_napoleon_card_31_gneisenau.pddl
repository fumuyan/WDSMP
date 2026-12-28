; ============================================================
; 《拿破仑的孤注一掷》卡牌 31（红色 / 反法同盟）「格奈泽瑙」
; —— PDDL 2.2
;
; 卡面（将领卡牌 4/6，-1 分数，牌堆 ①）：
;   在此卡牌打出的玩家回合，将布吕歇尔 3 格范围以内的任一己方单位
;   或堆叠的战斗掷骰取消并重掷。
;   位于等待回复单位栏的所有普鲁士单位自动回复。
;
; 规则接口：
;   10.x 战斗掷骰与重掷；11.x 主动性/回复；6.x 指挥范围（布吕歇尔 3
;   格）；24.4 卡牌移动力；24.23 胜利点数（本卡 -1）。
;
; 建模约定：
;   - 打卡：-1 分、4/6；置 gneisenau-active。
;   - 重掷：reroll-ok 派生——己方单位/堆叠在布吕歇尔 3 格内即可取消
;     并重掷战斗骰；10.x 的战斗结算读取。
;   - 自动回复：recover-prussian 派生——gneisenau-active 期间，等待回复
;     单位栏里的普鲁士单位自动回复；11.x 的回复流程读取。
; ============================================================
(define (domain napoleon-card-31-gneisenau)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :existential-preconditions :derived-predicates
  )
  (:types
    side card card-type unit hex - object
  )
  (:constants
    leader-card - card-type
  )
  (:predicates
    ; ---- 卡牌与回合 ----
    (in-hand ?c - card ?s - side)
    (card-type ?c - card ?t - card-type)
    (played ?c - card)
    (phase-combat ?s - side)
    ; ---- 将领、部队与地图 ----
    (unit-side ?u - unit ?s - side)
    (blucher ?u - unit)
    (prussian ?u - unit)
    (waiting-reply ?u - unit)
    (at ?u - unit ?h - hex)
    (within-3 ?h1 - hex ?h2 - hex)
    ; ---- 本卡效果 ----
    (gneisenau-active ?s - side)
    (reroll-ok ?u - unit ?s - side)
    (recover-prussian ?u - unit ?s - side)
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
  ; 布吕歇尔 3 格内的己方单位/堆叠可以取消并重掷战斗骰
  ; ----------------------------------------------------------
  (:derived (reroll-ok ?u - unit ?s - side)
    (and
      (gneisenau-active ?s)
      (unit-side ?u ?s)
      (exists (?b - unit ?h1 ?h2 - hex)
        (and (blucher ?b) (unit-side ?b ?s)
             (at ?u ?h1) (at ?b ?h2)
             (within-3 ?h1 ?h2)))))

  ; ----------------------------------------------------------
  ; 等待回复单位栏的普鲁士单位自动回复
  ; ----------------------------------------------------------
  (:derived (recover-prussian ?u - unit ?s - side)
    (and
      (gneisenau-active ?s)
      (prussian ?u)
      (unit-side ?u ?s)
      (waiting-reply ?u)))

  ; ----------------------------------------------------------
  ; 打出卡牌 31：-1 分，4/6；开格奈泽瑙
  ; ----------------------------------------------------------
  (:action play-leader-card-31-red
    :parameters (?c - card ?s - side)
    :precondition (and
      (phase-combat ?s)
      (in-hand ?c ?s)
      (card-type ?c leader-card)
      (not (played ?c))
    )
    :effect (and
      (played ?c)
      (increase (score ?s) (vp ?c))
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (gneisenau-active ?s)
    )
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. “布吕歇尔 3 格范围以内”：within-3 由地图预计算；只对己方单位。
; 2. “取消并重掷战斗骰”：reroll-ok 供 10.x 的战斗结算读取；本域不复制
;    掷骰流程。
; 3. “等待回复单位栏的普鲁士单位自动回复”：recover-prussian 供 11.x
;    的回复流程读取。
; 4. “在此卡牌打出的玩家回合”：gneisenau-active 由打卡置位；回合结束
;    的清理由 10.x/11.x 的回合流程负责。
; 5. 4/6 与 -1 分：4/6 按卡面数据赋给该方移动力；-1 分由 vp 处理。
; ============================================================
