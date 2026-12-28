; ============================================================
; 《拿破仑的孤注一掷》卡牌 09「全体撤退 ★」—— PDDL 2.2
;
; 卡面（行军卡牌 5/7，+1 分数，牌堆 ①，★ 长期生效）：
;   你的部队必须返回你的补给源或离开地图（见 20.5、26.3）。
;   （仅）在此卡牌打出的回合，所有己方部队可以在接下来的己方移动
;   阶段开始时自动从敌方控制区自由地脱离接触。
;   所有单位的移动须更加接近（以格数计）任意己方补给源或增援到达格。
;   士气低落部队的重组掷骰点数加 1。
;
; 规则接口：
;   20.5/20.51/20.52 全体撤退与离图；26.3 撤退限制；24.38 ★ 长期；
;   24.4 卡牌移动力；24.23 胜利点数（本卡 +1）；9.0 敌方控制区；
;   21.x/22.0 士气低落与重组掷骰。
;
; 建模约定：
;   - 打卡即下全体撤退：置 general-retreat + used-general-retreat；
;     20.51“每局一次（卡牌除外）”，故不要求 used-general-retreat 为空，
;     而是直接置位。
;   - zoc-disengage-turn 只在本回合有效；zoc-disengage 在移动阶段开始
;     清 in-ezoc 并置 zoc-ignored；end-zoc-turn 在回合结束清该标志。
;   - retreat-closer 由 7.0/20.22 的移动前置消费；低士气重组 +1 由
;     22.0 的重组动作消费；两者随 ★ 卡持续。
; ============================================================
(define (domain napoleon-card-09-general-retreat)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :disjunctive-preconditions :existential-preconditions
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
    (phase-night-distribution ?s - side)
    (phase-move-start ?s - side)
    (turn-end ?s - side)
    ; ---- 部队与地图 ----
    (unit-side ?u - unit ?s - side)
    (at ?u - unit ?h - hex)
    (in-ezoc ?u - unit)
    ; ---- 全体撤退 ----
    (general-retreat ?s - side ?h - hex)
    (used-general-retreat ?s - side)
    ; ---- 本卡效果 ----
    (zoc-disengage-turn ?s - side)
    (zoc-ignored ?u - unit)
    (retreat-closer ?s - side)
    (low-morale-reorg-plus ?s - side)
  )
  (:functions
    (inf-mp ?c - card)      ; 24.4：卡牌顶部步兵移动力 5
    (cav-mp ?c - card)      ; 24.4：卡牌顶部骑兵移动力 7
    (vp ?c - card)          ; 24.23：胜利点数 +1
    (deck-count ?c - card)  ; 牌堆中的数量 1
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (score ?s - side)
  )

  ; ----------------------------------------------------------
  ; 打出卡牌 09：下全体撤退命令，+1 分，开本卡效果
  ; ----------------------------------------------------------
  (:action play-march-card-09
    :parameters (?c - card ?s - side ?h - hex)
    :precondition (and
      (or (phase-command ?s) (phase-night-distribution ?s))
      (in-hand ?c ?s)
      (card-type ?c march)
      (not (played ?c))
      (not (exists (?h2 - hex) (general-retreat ?s ?h2)))
    )
    :effect (and
      (played ?c)
      (increase (score ?s) (vp ?c))
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (general-retreat ?s ?h)
      (used-general-retreat ?s)
      (zoc-disengage-turn ?s)
      (retreat-closer ?s)
      (low-morale-reorg-plus ?s)
    )
  )

  ; ----------------------------------------------------------
  ; （仅）本回合：移动阶段开始时脱离敌方控制区
  ; ----------------------------------------------------------
  (:action zoc-disengage
    :parameters (?u - unit ?s - side)
    :precondition (and
      (phase-move-start ?s)
      (zoc-disengage-turn ?s)
      (unit-side ?u ?s)
      (in-ezoc ?u)
    )
    :effect (and
      (not (in-ezoc ?u))
      (zoc-ignored ?u)
    )
  )

  ; ----------------------------------------------------------
  ; 本回合结束：清“脱离接触”标志（其余 ★ 效果继续）
  ; ----------------------------------------------------------
  (:action end-zoc-turn
    :parameters (?s - side)
    :precondition (and
      (turn-end ?s)
      (zoc-disengage-turn ?s)
    )
    :effect (not (zoc-disengage-turn ?s))
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. “返回补给源或离开地图”：general-retreat 是目标；20.52 的离图动作
;    由 march_orders 域的 exit-map 负责，本域只下命令。
; 2. “移动须更加接近补给源/增援到达格”：retreat-closer 由 7.0/20.22
;    的移动前置检查（每步格数距离必须减少）；本域只置标志。
; 3. “士气低落部队重组掷骰 +1”：low-morale-reorg-plus 由 22.0 的
;    reorganize 概率/掷骰修正消费；本域只置标志。
; 4. “（仅）本回合脱离接触”：zoc-disengage-turn 只活到 turn-end；
;    zoc-ignored 供 7.0 在该移动阶段放行。
; 5. ★ 长期：卡不弃置；general-retreat/retreat-closer/
;    low-morale-reorg-plus 随订单持续，直到部队抵达或离图。
; ============================================================
