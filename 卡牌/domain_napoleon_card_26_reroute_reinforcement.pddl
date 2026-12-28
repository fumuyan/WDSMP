; ============================================================
; 《拿破仑的孤注一掷》卡牌 26「增援改道 ★」—— PDDL 2.2
;
; 卡面（到达卡牌 4/6，-1 分数，牌堆 ②，★）：
;   所有增援（包括正常的和候补的）可以从原定进场格同一地图边缘的
;   任意道路和/或小径格进场，由拥有者自行选择。
;   可以选择任何非敌方增援进场格和/或敌方补给源格的道路和/或
;   小径格。
;   如果没有符合条件的格，则仍使用原定进场格。
;
; 规则接口：
;   19.0 增援进场；地图边缘、道路/小径与补给源；24.4 卡牌移动力；
;   24.23 胜利点数（本卡 -1）。
;
; 建模约定：
;   - 打卡：-1 分、4/6，置 reroute-active（对所有增援生效）。
;   - reroute-reinforcement：把某支增援的 entry-hex 改到与原进场格
;     同边缘的道路/小径格；排除敌方增援进场格与敌方补给源格。
;   - “没有符合条件的格”：动作前置不成立，entry-hex 保持原值
;     （原定进场格）。
; ============================================================
(define (domain napoleon-card-26-reroute-reinforcement)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :disjunctive-preconditions :equality
  )
  (:types
    side card card-type unit hex - object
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
    ; ---- 增援与进场 ----
    (reinforcement ?u - unit)
    (road-hex ?h - hex)
    (trail-hex ?h - hex)
    (same-edge ?h1 - hex ?h2 - hex)
    (enemy-rein-entry ?h - hex)
    (enemy-supply-hex ?h - hex)
    (reroute-active ?s - side)
    (rerouted ?u - unit ?h - hex)
  )
  (:functions
    (inf-mp ?c - card)      ; 24.4：卡牌顶部步兵移动力 4
    (cav-mp ?c - card)      ; 24.4：卡牌顶部骑兵移动力 6
    (vp ?c - card)          ; 24.23：胜利点数 -1
    (deck-count ?c - card)  ; 牌堆中的数量 2
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (score ?s - side)
    (entry-hex ?u - unit)   ; 19.0：原定进场格
  )

  ; ----------------------------------------------------------
  ; 打出卡牌 26：-1 分，4/6，开“增援改道”
  ; ----------------------------------------------------------
  (:action play-arrival-card-26
    :parameters (?c - card ?s - side)
    :precondition (and
      (phase-card ?s)
      (in-hand ?c ?s)
      (card-type ?c arrival)
      (not (played ?c))
    )
    :effect (and
      (played ?c)
      (increase (score ?s) (vp ?c))
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (reroute-active ?s)
    )
  )

  ; ----------------------------------------------------------
  ; 改道：同边缘的道路/小径格，排除敌方增援进场格与补给源格
  ; ----------------------------------------------------------
  (:action reroute-reinforcement
    :parameters (?u - unit ?h - hex ?s - side)
    :precondition (and
      (reroute-active ?s)
      (reinforcement ?u)
      (or (road-hex ?h) (trail-hex ?h))
      (same-edge (entry-hex ?u) ?h)
      (not (enemy-rein-entry ?h))
      (not (enemy-supply-hex ?h))
    )
    :effect (and
      (assign (entry-hex ?u) ?h)
      (rerouted ?u ?h)
    )
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. “所有增援（正常的和候补的）”：reroute-active 对该方所有
;    reinforcement 生效；本域不区分正常/候补。
; 2. “同一地图边缘”：same-edge 由地图数据预计算；本域只读取。
; 3. “非敌方增援进场格/敌方补给源格”：enemy-rein-entry 与
;    enemy-supply-hex 作为排除条件。
; 4. “没有符合条件的格”：动作前置失败，entry-hex 保持原值；
;    19.0 的进场动作仍用原定进场格。
; 5. 4/6 与 -1 分：4/6 按卡面数据赋给该方移动力；-1 分由 vp 处理。
; ============================================================
