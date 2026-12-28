; ============================================================
; 《拿破仑的孤注一掷》卡牌 12「试探」—— PDDL 2.2
;
; 卡面（行军卡牌 4/6，0 分数，牌堆 ③）：
;   当骑兵或侦骑进入敌方控制区时，立即展示一个相邻的敌方单位堆叠。
;   只要还与骑兵或侦骑相邻，这些敌方单位就保持正面朝上。
;   如果侦骑试探的是一个包含轻骑兵的格，该侦骑可能被消灭（见 8.3）。
;
; 规则接口：
;   9.0 敌方控制区；7.0 移动进入控制区；8.3 侦骑试探轻骑兵格的风险；
;   24.4 卡牌移动力；24.23 胜利点数（本卡 0）。
;
; 建模约定：
;   - 打卡：0 分、4/6 移动力、置 probe-active（“试探”能力生效）。
;   - 骑兵/侦骑在敌方控制区且与敌方堆叠相邻时，probe-reveal 置
;     revealed；同一堆叠只展示一次（not revealed）。
;   - “只要相邻就保持正面朝上”：face-up 为派生——revealed 且仍有
;     骑兵/侦骑与其相邻；离开相邻后不再 face-up。
;   - 侦骑试探含轻骑兵的格：置 vedette-probe-risk，由 8.3 的判定决定
;     是否 eliminated；本域只标记风险，不代 8.3 掷骰。
; ============================================================
(define (domain napoleon-card-12-probe)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :disjunctive-preconditions :existential-preconditions
    :conditional-effects :derived-predicates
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
    (probe-active ?s - side)
    ; ---- 骑兵/侦骑与地图 ----
    (unit-side ?u - unit ?s - side)
    (cavalry ?u - unit)
    (vedette ?u - unit)
    (at ?u - unit ?h - hex)
    (in-ezoc ?u - unit)
    (adjacent ?h1 - hex ?h2 - hex)
    ; ---- 敌方堆叠与展示 ----
    (enemy-stack ?h - hex ?s - side)
    (revealed ?h - hex)
    (face-up ?h - hex)
    ; ---- 8.3 风险 ----
    (light-cavalry-hex ?h - hex)
    (vedette-probe-risk ?u - unit)
    (eliminated ?u - unit)
  )
  (:functions
    (inf-mp ?c - card)      ; 24.4：卡牌顶部步兵移动力 4
    (cav-mp ?c - card)      ; 24.4：卡牌顶部骑兵移动力 6
    (vp ?c - card)          ; 24.23：胜利点数 0
    (deck-count ?c - card)  ; 牌堆中的数量 3
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (score ?s - side)
  )

  ; ----------------------------------------------------------
  ; 只要与骑兵/侦骑相邻，已展示的敌方堆叠保持正面朝上
  ; ----------------------------------------------------------
  (:derived (face-up ?h - hex)
    (and
      (revealed ?h)
      (exists (?u - unit ?h2 - hex)
        (and (or (cavalry ?u) (vedette ?u))
             (at ?u ?h2)
             (adjacent ?h2 ?h)))))

  ; ----------------------------------------------------------
  ; 打出卡牌 12：0 分，4/6，开“试探”能力
  ; ----------------------------------------------------------
  (:action play-march-card-12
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
      (probe-active ?s)
    )
  )

  ; ----------------------------------------------------------
  ; 骑兵/侦骑在敌方控制区，展示一个相邻的敌方堆叠
  ; ----------------------------------------------------------
  (:action probe-reveal
    :parameters (?u - unit ?h0 - hex ?h - hex ?s - side ?t - side)
    :precondition (and
      (probe-active ?s)
      (unit-side ?u ?s)
      (or (cavalry ?u) (vedette ?u))
      (at ?u ?h0)
      (in-ezoc ?u)
      (adjacent ?h0 ?h)
      (enemy-stack ?h ?t)
      (not (revealed ?h))
    )
    :effect (and
      (revealed ?h)
      ; 侦骑试探含轻骑兵的格：8.3 的风险标记
      (when (and (vedette ?u) (light-cavalry-hex ?h))
        (vedette-probe-risk ?u))
    )
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. “进入敌方控制区”：in-ezoc 表示该单位所在格处于敌方控制区；
;    本域在“已进入”状态下展示，不重复 7.0 的移动判定。
; 2. “只要相邻就保持正面朝上”：face-up 派生每次按当前 at/adjacent
;    重算；骑兵/侦骑离开相邻后自动不再 face-up。
; 3. “包含轻骑兵的格”：light-cavalry-hex 由问题文件按堆叠内容给出。
; 4. 8.3 的“可能被消灭”：本域只置 vedette-probe-risk；具体掷骰/
;    判定由 8.3 流程消费并决定 eliminated。
; 5. 堆叠隐藏：revealed 是“已展示”标记；未 revealed 的敌堆仍按
;    隐藏信息处理（PDDL 不建模知识本身）。
; ============================================================
