; ============================================================
; 《拿破仑的孤注一掷》卡牌 07（红色 / 反法同盟）「布吕歇尔」
; —— PDDL 2.2
;
; 卡面（将领卡牌 4/6，-1 分数，牌堆 ①）：
;   布吕歇尔的指挥范围减少到 3 格。
;   - 他可以指挥其指挥范围内的任何普鲁士编制的最多 3 个单位。
;   - 布吕歇尔指挥范围内的任意一个普鲁士堆叠在近战结算时使敌方
;     领军单位的主动值减 1。
;   如果布吕歇尔在此卡牌打出的回合被俘，或者此卡牌与普鲁士的全体
;   撤退卡牌同时生效，则所有普鲁士的撤退必须朝列日和/或那慕尔方向
;   离开，而不朝着补给源（12.35）。
;
; 规则接口：
;   6.4 指挥范围；6.1 指挥值/接受指挥；10.x/11.x 近战与领军单位
;   主动值；12.35 撤退方向；24.4 卡牌移动力；24.23 胜利点数（本卡 -1）。
;
; 建模约定：
;   - 打卡：-1 分、4/6；把布吕歇尔的 command-range 赋为 3，置
;     blucher-active，command-count 清零。
;   - 指挥：blucher-command-unit 对 3 格内、同一方的普鲁士单位逐个
;     置 in-command；最多 3 个（command-count < 3）。
;   - 近战：blucher-melee-ready 派生——布吕歇尔 3 格内存在普鲁士
;     单位；10.x 对敌方领军单位 AV -1。
;   - 撤退方向：blucher-retreat-direction 派生——布吕歇尔被俘，或本卡
;     与普鲁士全体撤退卡同时生效；12.35 的撤退改为朝列日/那慕尔，
;     而不是补给源。
; ============================================================
(define (domain napoleon-card-07-blucher)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :disjunctive-preconditions :existential-preconditions
    :derived-predicates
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
    (phase-command ?s - side)
    ; ---- 将领、部队与地图 ----
    (unit-side ?u - unit ?s - side)
    (leader ?u - unit)
    (blucher ?u - unit)
    (prussian ?u - unit)
    (at ?u - unit ?h - hex)
    (in-range3 ?b - unit ?u - unit)
    (in-command ?u - unit)
    (captured ?u - unit)
    ; ---- 本卡效果 ----
    (blucher-active ?s - side)
    (general-retreat ?s - side)
    (blucher-melee-ready ?s - side)
    (blucher-retreat-direction ?s - side)
  )
  (:functions
    (inf-mp ?c - card)      ; 24.4：卡牌顶部步兵移动力 4
    (cav-mp ?c - card)      ; 24.4：卡牌顶部骑兵移动力 6
    (vp ?c - card)          ; 24.23：胜利点数 -1
    (deck-count ?c - card)  ; 牌堆中的数量 1
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (score ?s - side)
    (command-range ?b - unit)  ; 6.4：本卡赋 3
    (command-count ?s - side)  ; 本卡最多 3 个单位
  )

  ; ----------------------------------------------------------
  ; 近战修正：布吕歇尔 3 格内存在普鲁士单位
  ; ----------------------------------------------------------
  (:derived (blucher-melee-ready ?s - side)
    (and
      (blucher-active ?s)
      (exists (?b ?u - unit)
        (and (blucher ?b) (unit-side ?b ?s)
             (prussian ?u) (unit-side ?u ?s)
             (in-range3 ?b ?u)))))

  ; ----------------------------------------------------------
  ; 撤退方向：布吕歇尔被俘，或与普鲁士全体撤退卡同时生效
  ; ----------------------------------------------------------
  (:derived (blucher-retreat-direction ?s - side)
    (and
      (blucher-active ?s)
      (or
        (exists (?b - unit) (and (blucher ?b) (captured ?b)))
        (general-retreat ?s))))

  ; ----------------------------------------------------------
  ; 打出卡牌：-1 分，4/6；布吕歇尔指挥范围 3
  ; ----------------------------------------------------------
  (:action play-leader-card-07-red
    :parameters (?c - card ?s - side ?b - unit)
    :precondition (and
      (phase-command ?s)
      (in-hand ?c ?s)
      (card-type ?c leader-card)
      (not (played ?c))
      (blucher ?b)
      (leader ?b)
      (unit-side ?b ?s)
    )
    :effect (and
      (played ?c)
      (increase (score ?s) (vp ?c))
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (assign (command-range ?b) 3)
      (blucher-active ?s)
      (assign (command-count ?s) 0)
    )
  )

  ; ----------------------------------------------------------
  ; 指挥：3 格内最多 3 个普鲁士单位接受指挥
  ; ----------------------------------------------------------
  (:action blucher-command-unit
    :parameters (?b - unit ?u - unit ?s - side)
    :precondition (and
      (blucher-active ?s)
      (blucher ?b)
      (unit-side ?b ?s)
      (unit-side ?u ?s)
      (prussian ?u)
      (in-range3 ?b ?u)
      (< (command-count ?s) 3)
      (not (in-command ?u))
    )
    :effect (and
      (in-command ?u)
      (increase (command-count ?s) 1)
    )
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. “指挥范围减少到 3 格”：command-range 赋 3；6.4 的范围派生读取。
; 2. “任何普鲁士编制的最多 3 个单位”：prussian + in-range3 +
;    command-count < 3；接受指挥后计数。
; 3. “近战 AV -1”：blucher-melee-ready 供 10.x 读取。
; 4. “被俘/与全体撤退卡同时生效”：captured / general-retreat 由
;    21.x/12.x 写入；blucher-retreat-direction 供 12.35 读取。
; 5. 4/6 与 -1 分：4/6 按卡面数据赋给该方移动力；-1 分由 vp 处理。
; ============================================================
