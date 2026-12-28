; ============================================================
; 《拿破仑的孤注一掷》卡牌 14「大炮群 ★」—— PDDL 2.2
;
; 卡面（战术卡牌 4/6，-1 分数，牌堆 ①）：
;   玩家在每局游戏中可以组建一次大炮群。
;   大炮群可以包含来自任何军的最多 5 个己方炮兵和/或骑炮兵单位。
;   大炮群在此卡牌打出的回合和之后的己方回合自动接受指挥。
;   大炮群中的所有单位：
;   - 必须位于大炮群的至少一个其他单位的 2 格范围之内（以获得奖励）。
;   - 根据炮击表结算时获得掷骰点数 +1 修正。
;   - 可以取消一张“骑兵追击”卡牌。
;   - 可以干扰射程内的任意敌方控制区格；己方撤退时忽略被干扰的控制区。
;
; 规则接口：
;   13.0/13.3x 炮击表；14.0 骑兵追击；24.36 战术卡；24.4 卡牌移动力；
;   24.23 胜利点数（本卡 -1）；6.2 接受指挥；9.0 敌方控制区；20.5 撤退。
;
; 建模约定：
;   - 打卡：-1 分、4/6，开 battery-active 并把 battery-count 清零；
;     battery-formed 保证每局一次。
;   - 组建：battery-add-unit 每次加入一个炮兵/骑炮兵，来自任何军、
;     最多 5 个；加入即 in-command（自动接受指挥）。
;   - 收拢：battery-close 关闭组建窗口；之后才能用奖励动作。
;   - 队形奖励：battery-bonus-ok 派生——该单位与另一个大炮群单位
;     相距 <=2 格。
;   - 炮击 +1：13.0 的炮击表读取 battery-bonus-ok；本域只提供派生。
;   - 取消追击：battery-cancel-pursuit 置 cancelled；14.0 检查。
;   - 干扰控制区：battery-disrupt-zoc 置 disrupted-zoc；9.0/20.5
;     的撤退忽略该格。
; ============================================================
(define (domain napoleon-card-14-grand-battery)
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
    (long-term ?c - card)
    (phase-combat ?s - side)
    ; ---- 部队与地图 ----
    (unit-side ?u - unit ?s - side)
    (artillery ?u - unit)
    (horse-artillery ?u - unit)
    (at ?u - unit ?h - hex)
    (in-command ?u - unit)
    (within-2 ?h1 - hex ?h2 - hex)
    ; ---- 大炮群 ----
    (battery-active ?s - side)
    (battery-formed ?s - side)
    (battery-closed ?s - side)
    (in-battery ?u - unit)
    (battery-bonus-ok ?u - unit)
    ; ---- 奖励 ----
    (in-artillery-range ?u - unit ?h - hex)
    (enemy-zoc-hex ?h - hex)
    (disrupted-zoc ?h - hex)
    (cavalry-pursuit ?p - card)
    (pursuit-this-phase ?p - card)
    (cancelled ?p - card)
  )
  (:functions
    (inf-mp ?c - card)      ; 24.4：卡牌顶部步兵移动力 4
    (cav-mp ?c - card)      ; 24.4：卡牌顶部骑兵移动力 6
    (vp ?c - card)          ; 24.23：胜利点数 -1
    (deck-count ?c - card)  ; 牌堆中的数量 1
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (score ?s - side)
    (battery-count ?s - side)  ; 已加入单位数，上限 5
  )

  ; ----------------------------------------------------------
  ; 队形奖励条件：与另一个大炮群单位相距 <=2 格
  ; ----------------------------------------------------------
  (:derived (battery-bonus-ok ?u - unit)
    (and
      (in-battery ?u)
      (exists (?v - unit ?h1 ?h2 - hex)
        (and (in-battery ?v) (not (= ?u ?v))
             (at ?u ?h1) (at ?v ?h2) (within-2 ?h1 ?h2)))))

  ; ----------------------------------------------------------
  ; 打出卡牌 14：-1 分，开大炮群组建窗口（每局一次）
  ; ----------------------------------------------------------
  (:action play-tactical-card-14
    :parameters (?c - card ?s - side)
    :precondition (and
      (phase-combat ?s)
      (in-hand ?c ?s)
      (card-type ?c tactical)
      (not (played ?c))
      (not (battery-formed ?s))
    )
    :effect (and
      (played ?c)
      (increase (score ?s) (vp ?c))
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (battery-active ?s)
      (battery-formed ?s)
      (assign (battery-count ?s) 0)
    )
  )

  ; ----------------------------------------------------------
  ; 加入一个炮兵/骑炮兵；最多 5 个，来自任何军
  ; ----------------------------------------------------------
  (:action battery-add-unit
    :parameters (?u - unit ?s - side)
    :precondition (and
      (battery-active ?s)
      (not (battery-closed ?s))
      (unit-side ?u ?s)
      (or (artillery ?u) (horse-artillery ?u))
      (not (in-battery ?u))
      (< (battery-count ?s) 5)
    )
    :effect (and
      (in-battery ?u)
      (in-command ?u)
      (increase (battery-count ?s) 1)
    )
  )

  ; ----------------------------------------------------------
  ; 收拢大炮群：关闭组建窗口
  ; ----------------------------------------------------------
  (:action battery-close
    :parameters (?s - side)
    :precondition (and
      (battery-active ?s)
      (not (battery-closed ?s))
    )
    :effect (and
      (battery-closed ?s)
      (not (battery-active ?s))
    )
  )

  ; ----------------------------------------------------------
  ; 干扰射程内的敌方控制区格
  ; ----------------------------------------------------------
  (:action battery-disrupt-zoc
    :parameters (?u - unit ?h - hex ?s - side)
    :precondition (and
      (battery-closed ?s)
      (battery-bonus-ok ?u)
      (unit-side ?u ?s)
      (in-artillery-range ?u ?h)
      (enemy-zoc-hex ?h)
      (not (disrupted-zoc ?h))
    )
    :effect (disrupted-zoc ?h)
  )

  ; ----------------------------------------------------------
  ; 取消一张骑兵追击卡
  ; ----------------------------------------------------------
  (:action battery-cancel-pursuit
    :parameters (?u - unit ?p - card ?s - side)
    :precondition (and
      (battery-closed ?s)
      (battery-bonus-ok ?u)
      (unit-side ?u ?s)
      (cavalry-pursuit ?p)
      (pursuit-this-phase ?p)
      (not (cancelled ?p))
    )
    :effect (cancelled ?p)
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. “来自任何军”：battery-add-unit 不加同编制限制，只要求该方、
;    炮兵/骑炮兵、上限 5。
; 2. “自动接受指挥”：加入即置 in-command；后续己方回合由 6.x 的
;    指挥环节维持（本域不重复指挥流程）。
; 3. “2 格内”：within-2 由地图几何预计算；battery-bonus-ok 要求
;    至少一个其他大炮群单位在 2 格内。
; 4. 炮击 +1：13.0 的炮击表读取 battery-bonus-ok；本域不复制炮击表。
; 5. 取消追击/干扰 ZOC：分别置 cancelled / disrupted-zoc；14.0 与
;    9.0/20.5 消费。
; 6. “在己方撤退过程中忽略被干扰的控制区”：撤退动作检查
;    disrupted-zoc，本域只置该事实。
; ============================================================
