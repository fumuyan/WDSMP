; ============================================================
; 《拿破仑的孤注一掷》卡牌 17「骑兵追击」—— PDDL 2.2
;
; 卡面（战术卡牌 4/6，0 分数，牌堆 ②）：
;   战后推进的骑兵可以跟随在撤退的单位后面，并使用冲锋规则和冲锋
;   战斗表再次进攻（作为规则 10.31 的一个例外）。
;   重骑兵获得 -1 掷骰点数修正。只有参与了之前战斗的骑兵才能追击
;   并再次进攻。
;   如果结果为突破（OR），则由当前玩家选择任一防御单位减损战斗力
;   （若已是减损面则被消灭），整个堆叠按照规则 12.36 移开。任何其它
;   结果均视为 Ar。
;   如果追击导致目标格空出，则进行追击的骑兵可以推进到该格，但不能
;   第三次进攻。
;
; 规则接口：
;   10.31 战后推进；14.0 冲锋规则/冲锋战斗表；12.36 退却/移开；
;   11.x 减损与战斗力；24.4 卡牌移动力；24.23 胜利点数（本卡 0）。
;
; 建模约定：
;   - 打卡：0 分、4/6，置 pursuit-turn（本回合允许追击）。
;   - 追击攻击：pursuit-attack 要求骑兵、参与过之前战斗、
;     attacks = 1（第二击），并置 pursued + 把 attacks 加到 2；
;     冲锋战斗表结果由 14.0 写成 charge-result ?cav ?def ?r。
;   - 突破（OR）：pursuit-breakthrough 选一名防御单位——未减损则
;     减损、已减损则消灭；堆叠按 12.36 移开；若目标格因此空出，开
;     pursuit-advance-available。
;   - 其它结果（Ar）：pursuit-ar。
;   - 推进：pursuit-advance 在目标格空出时把骑兵推进去，并置
;     no-third-attack。
;   - 重骑兵 -1：heavy-cavalry 由 14.0 的冲锋表读取；本域只声明。
; ============================================================
(define (domain napoleon-card-17-cavalry-pursuit)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :disjunctive-preconditions :existential-preconditions
    :conditional-effects :equality
  )
  (:types
    side card card-type unit hex result - object
  )
  (:constants
    tactical - card-type
    or-result ar-result - result
  )
  (:predicates
    ; ---- 卡牌与回合 ----
    (in-hand ?c - card ?s - side)
    (card-type ?c - card ?t - card-type)
    (played ?c - card)
    (phase-combat ?s - side)
    ; ---- 骑兵 ----
    (unit-side ?u - unit ?s - side)
    (cavalry ?u - unit)
    (heavy-cavalry ?u - unit)
    (participated ?u - unit)      ; 参与了之前战斗
    (at ?u - unit ?h - hex)
    (adjacent ?h1 - hex ?h2 - hex)
    ; ---- 追击结果 ----
    (pursuit-turn ?s - side)
    (pursued ?cav - unit ?def - unit)
    (charge-result ?cav - unit ?def - unit ?r - result)  ; 14.0 写入
    (reduced ?u - unit)
    (eliminated ?u - unit)
    (pursuit-advance-available ?cav - unit ?h - hex)
    (no-third-attack ?cav - unit)
    (pursuit-done ?cav - unit)
  )
  (:functions
    (inf-mp ?c - card)      ; 24.4：卡牌顶部步兵移动力 4
    (cav-mp ?c - card)      ; 24.4：卡牌顶部骑兵移动力 6
    (vp ?c - card)          ; 24.23：胜利点数 0
    (deck-count ?c - card)  ; 牌堆中的数量 2
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (score ?s - side)
    (attacks ?cav - unit)   ; 本战斗中的攻击次数（追击前为 1）
  )

  ; ----------------------------------------------------------
  ; 打出卡牌 17：0 分，4/6，本回合允许追击
  ; ----------------------------------------------------------
  (:action play-tactical-card-17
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
      (pursuit-turn ?s)
    )
  )

  ; ----------------------------------------------------------
  ; 追击攻击：参与过之前战斗的骑兵，第二击
  ; ----------------------------------------------------------
  (:action pursuit-attack
    :parameters (?cav - unit ?def - unit ?from - hex ?to - hex ?s - side)
    :precondition (and
      (pursuit-turn ?s)
      (unit-side ?cav ?s)
      (cavalry ?cav)
      (participated ?cav)
      (= (attacks ?cav) 1)
      (at ?cav ?from)
      (at ?def ?to)
      (adjacent ?from ?to)
      (not (pursued ?cav ?def))
    )
    :effect (and
      (pursued ?cav ?def)
      (increase (attacks ?cav) 1)
    )
  )

  ; ----------------------------------------------------------
  ; 突破（OR）：选一名防御单位减损/消灭，堆叠按 12.36 移开
  ; ----------------------------------------------------------
  (:action pursuit-breakthrough
    :parameters (?cav - unit ?def - unit ?victim - unit ?h2 - hex ?h3 - hex ?s - side)
    :precondition (and
      (pursuit-turn ?s)
      (pursued ?cav ?def)
      (charge-result ?cav ?def or-result)
      (at ?victim ?h2)
    )
    :effect (and
      ; 已减损则消灭；未减损则翻到减损面
      (when (reduced ?victim)
        (and (eliminated ?victim)
             (not (at ?victim ?h2))))
      (when (not (reduced ?victim))
        (and (reduced ?victim)
             (not (at ?victim ?h2))
             (at ?victim ?h3)))
      ; 目标格是否因此空出（以效果前状态判断：该格只剩 ?victim）
      (when (forall (?u - unit)
              (imply (at ?u ?h2) (= ?u ?victim)))
        (pursuit-advance-available ?cav ?h2))
    )
  )

  ; ----------------------------------------------------------
  ; 其它结果（Ar）
  ; ----------------------------------------------------------
  (:action pursuit-ar
    :parameters (?cav - unit ?def - unit ?s - side)
    :precondition (and
      (pursuit-turn ?s)
      (pursued ?cav ?def)
      (charge-result ?cav ?def ar-result)
    )
    :effect (pursuit-done ?cav)
  )

  ; ----------------------------------------------------------
  ; 目标格空出：追击骑兵推进到该格，不能第三次进攻
  ; ----------------------------------------------------------
  (:action pursuit-advance
    :parameters (?cav - unit ?from - hex ?to - hex ?s - side)
    :precondition (and
      (pursuit-turn ?s)
      (pursuit-advance-available ?cav ?to)
      (at ?cav ?from)
      (not (exists (?u - unit) (at ?u ?to)))
    )
    :effect (and
      (not (at ?cav ?from))
      (at ?cav ?to)
      (no-third-attack ?cav)
    )
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. 冲锋战斗表：charge-result 由 14.0 的冲锋结算写入；本域只消费
;    or-result / ar-result 两分支。
; 2. 重骑兵 -1：heavy-cavalry 由 14.0 的冲锋表读取；本域只声明事实，
;    不复制表修正。
; 3. “只有参与过之前战斗的骑兵”：participated 由 10.x 的战斗结算写入。
; 4. “不能第三次进攻”：attacks 计数在追击攻击前置要求 =1，追击后
;    增到 2；no-third-attack 作为显式标记供后续动作检查。
; 5. “整个堆叠按 12.36 移开”：本域以单防御单位 ?victim 表示堆叠；
;    多单位堆叠需扩成 stack 并整体移动。
; ============================================================
