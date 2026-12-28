; ============================================================
; 《拿破仑的孤注一掷》卡牌 21「迂回运动」—— PDDL 2.2
;
; 卡面（行军卡牌 5/7，0 分数，牌堆 ①）：
;   位于一个己方统帅双倍指挥范围（8 格）内的任一有补给的编制、
;   堆叠（要求此堆叠中的所有单位属于同一个师）或单位可以接受指挥。
;   仍需计入该统帅的指挥值。
;
; 规则接口：
;   6.1/6.2/6.4 指挥点、接受指挥、指挥范围；3.22/3.23 同师堆叠；
;   17.0 补给；24.4 卡牌移动力；24.23 胜利点数（本卡 0）。
;
; 建模约定：
;   - 打卡：0 分、5/7，置 flank-command-turn。
;   - flank-command-unit：统帅 ?l 花 1 点 cp，使 8 格内（in-range8）
;     有补给（in-supply）、且所在格为同师堆叠（same-division-hex）的
;     单位接受指挥。
;   - “编制、堆叠或单位”：本域以单位参数承载；单格同师条件覆盖单个
;     单位与同师堆叠；编制级指派需另加 formation 参数。
;   - “仍需计入指挥值”：decrease cp。
; ============================================================
(define (domain napoleon-card-21-flanking)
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
    (phase-command ?s - side)
    ; ---- 部队与地图 ----
    (unit-side ?u - unit ?s - side)
    (leader ?u - unit)
    (at ?u - unit ?h - hex)
    (in-supply ?u - unit ?s - side)
    (in-range8 ?l - unit ?u - unit)
    (same-division-hex ?h - hex)
    (in-command ?u - unit)
    (flank-command-turn ?s - side)
  )
  (:functions
    (inf-mp ?c - card)      ; 24.4：卡牌顶部步兵移动力 5
    (cav-mp ?c - card)      ; 24.4：卡牌顶部骑兵移动力 7
    (vp ?c - card)          ; 24.23：胜利点数 0
    (deck-count ?c - card)  ; 牌堆中的数量 1
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (score ?s - side)
    (cp ?l - unit)          ; 6.1：指挥值
  )

  ; ----------------------------------------------------------
  ; 打出卡牌 21：0 分，5/7，开“迂回运动”
  ; ----------------------------------------------------------
  (:action play-march-card-21
    :parameters (?c - card ?s - side)
    :precondition (and
      (phase-command ?s)
      (in-hand ?c ?s)
      (card-type ?c march)
      (not (played ?c))
    )
    :effect (and
      (played ?c)
      (increase (score ?s) (vp ?c))
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (flank-command-turn ?s)
    )
  )

  ; ----------------------------------------------------------
  ; 8 格内、有补给、同师堆叠的单位接受指挥，花费 1 点指挥值
  ; ----------------------------------------------------------
  (:action flank-command-unit
    :parameters (?l - unit ?u - unit ?h - hex ?s - side)
    :precondition (and
      (phase-command ?s)
      (flank-command-turn ?s)
      (leader ?l)
      (unit-side ?l ?s)
      (unit-side ?u ?s)
      (at ?u ?h)
      (same-division-hex ?h)
      (in-supply ?u ?s)
      (in-range8 ?l ?u)
      (>= (cp ?l) 1)
      (not (in-command ?u))
    )
    :effect (and
      (in-command ?u)
      (decrease (cp ?l) 1)
    )
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. “双倍指挥范围（8 格）”：in-range8 由 6.4 的范围与地图几何
;    预计算（含 6.4 的路径限制）；本域只读取。
; 2. “同师堆叠”：same-division-hex 由 3.22/3.23 的堆叠规则预计算；
;    单格只有一个单位时自然满足。
; 3. “有补给”：in-supply 由 17.0 的派生给出。
; 4. “仍需计入指挥值”：接受指挥时 decrease cp 1；cp 不足则前置失败。
; 5. “编制/堆叠/单位”：本域以单位参数承载；堆叠用同格单位逐个接受，
;    编制级指派可另加 formation 参数。
; ============================================================
