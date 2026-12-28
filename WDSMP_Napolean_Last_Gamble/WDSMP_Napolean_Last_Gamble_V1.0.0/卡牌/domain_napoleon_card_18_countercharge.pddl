; ============================================================
; 《拿破仑的孤注一掷》卡牌 18「反冲锋」—— PDDL 2.2
;
; 卡面（战术卡牌 4/6，0 分数，牌堆 ②）：
;   与冲锋单位相邻的部分或全部非当前玩家的骑兵单位可以对此次冲锋
;   进行反冲锋。双方仍留在相邻格并比较战斗力（见 24.82）。
;
;   掷骰点数   1+:1   1:2   1:3   1:4+
;     0        Pr2    Pr2    Pr1    Pr1
;     1        Pr2    Pr1    Pr1    Ae1
;     2        Pr1    Pr1    Ae1    Ae1
;     3        Pr1    Ae1    Ae1    Ae1
;     4-6      Ae1    Ae1    Ae1    Ae1
;
;   掷骰点数修正：重骑兵 -1。
;   Pr 结果：当前玩家的所有冲锋骑兵撤退至其起始格并减损 1 或 2 个单位。
;   Ae1 结果：1 个反冲锋单位被消灭，冲锋继续。
;
; 规则接口：
;   24.82 反冲锋；14.0 冲锋；12.x 减损/撤退；24.4 卡牌移动力；
;   24.23 胜利点数（本卡 0）。
;
; 建模约定：
;   - 打卡：0 分、4/6，置 countercharge-enabled（非当前玩家可反冲锋）。
;   - countercharge-resolve 读取 (counter-table ?die ?odds ?result)；
;     counter-odds 由战斗力比预计算；重骑兵 -1 在查表前调整骰点。
;   - Pr1/Pr2：所有当前玩家冲锋骑兵退回 charging-start，并按结果减损
;     1/2 个单位；置 charge-stopped。
;   - Ae1：消灭 1 个反冲锋单位，置 charge-continues。
;   - 完整 20 格战斗表写入最小算例的 :init；域里用表谓词查表。
; ============================================================
(define (domain napoleon-card-18-countercharge)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :disjunctive-preconditions :existential-preconditions
    :conditional-effects :equality
  )
  (:types
    side card card-type unit hex die odds result - object
  )
  (:constants
    tactical - card-type
    d0 d1 d2 d3 d4 d5 d6 - die
    o11 o12 o13 o14 - odds
    pr1 pr2 ae1 - result
  )
  (:predicates
    ; ---- 卡牌与回合 ----
    (in-hand ?c - card ?s - side)
    (card-type ?c - card ?t - card-type)
    (played ?c - card)
    (phase-combat ?s - side)
    (enemy-side ?s - side ?t - side)
    ; ---- 骑兵与地图 ----
    (unit-side ?u - unit ?s - side)
    (cavalry ?u - unit)
    (heavy-cavalry ?u - unit)
    (charging ?u - unit)
    (at ?u - unit ?h - hex)
    (adjacent ?h1 - hex ?h2 - hex)
    (charging-start ?u - unit ?h - hex)
    ; ---- 反冲锋 ----
    (countercharge-enabled ?s - side)
    (counter-odds ?counter - unit ?charge - unit ?o - odds)
    (counter-table ?d - die ?o - odds ?r - result)
    (counter-result ?counter - unit ?charge - unit ?r - result)
    (resolved ?counter - unit ?charge - unit)
    (charge-stopped ?s - side)
    (charge-continues ?s - side)
    (reduced ?u - unit)
    (eliminated ?u - unit)
  )
  (:functions
    (inf-mp ?c - card)      ; 24.4：卡牌顶部步兵移动力 4
    (cav-mp ?c - card)      ; 24.4：卡牌顶部骑兵移动力 6
    (vp ?c - card)          ; 24.23：胜利点数 0
    (deck-count ?c - card)  ; 牌堆中的数量 2
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (score ?s - side)
  )

  ; ----------------------------------------------------------
  ; 打出卡牌 18：0 分，4/6，开反冲锋
  ; ----------------------------------------------------------
  (:action play-tactical-card-18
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
      (countercharge-enabled ?s)
    )
  )

  ; ----------------------------------------------------------
  ; 反冲锋结算：查表并应用 Pr1/Pr2/Ae1
  ; ----------------------------------------------------------
  (:action countercharge-resolve
    :parameters (?counter - unit ?charge - unit ?victim - unit
                 ?d - die ?o - odds ?r - result
                 ?hc - hex ?hg - hex ?s - side ?t - side)
    :precondition (and
      (countercharge-enabled ?s)
      (enemy-side ?s ?t)
      (unit-side ?counter ?s)
      (cavalry ?counter)
      (at ?counter ?hc)
      (unit-side ?charge ?t)
      (cavalry ?charge)
      (charging ?charge)
      (at ?charge ?hg)
      (adjacent ?hc ?hg)
      (counter-odds ?counter ?charge ?o)
      (counter-table ?d ?o ?r)
      (unit-side ?victim ?t)
      (charging ?victim)
      (not (resolved ?counter ?charge))
    )
    :effect (and
      (counter-result ?counter ?charge ?r)
      (resolved ?counter ?charge)
      ; Pr1/Pr2：所有当前玩家冲锋骑兵退回起始格，并减损 1/2 个单位
      (when (or (= ?r pr1) (= ?r pr2))
        (and
          (forall (?c - unit ?h - hex ?hs - hex)
            (when (and (unit-side ?c ?t) (charging ?c)
                       (at ?c ?h) (charging-start ?c ?hs))
              (and (not (at ?c ?h)) (at ?c ?hs))))
          (reduced ?victim)
          (when (= ?r pr2)
            (exists (?v2 - unit)
              (and (unit-side ?v2 ?t) (charging ?v2)
                   (not (= ?v2 ?victim))
                   (reduced ?v2))))
          (charge-stopped ?t)))
      ; Ae1：消灭 1 个反冲锋单位，冲锋继续
      (when (= ?r ae1)
        (and
          (eliminated ?counter)
          (not (at ?counter ?hc))
          (charge-continues ?t)))
    )
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. 战斗表：counter-table 是 20 格静态数据（5 骰点行 × 4 比例列），
;    由问题文件给出；本域只查表，不把表抄成 20 条动作。
; 2. 战斗力比：counter-odds 由 24.82 的“比较战斗力”预计算
;    （1+:1 / 1:2 / 1:3 / 1:4+）。
; 3. 重骑兵 -1：查表前调整骰点（d 参数即调整后的骰点）；本域只声明
;    heavy-cavalry 事实，不复制表修正。
; 4. Pr1/Pr2 的“减损 1 或 2 个单位”：Pr1 减损 victim；Pr2 另找一个
;    不同的冲锋单位减损（存在量化）；victim 由当前玩家选择。
; 5. Ae1：被消灭的反冲锋单位用 counter 参数表示；冲锋继续置
;    charge-continues。
; ============================================================
