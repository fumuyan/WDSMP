; ============================================================
; 《拿破仑的孤注一掷》卡牌 04「整补」—— PDDL 2.2
;
; 卡面（模式卡牌 4/6，-1 分数，牌堆 ②）：
;   你的军队获得整补。
;   由你选择有补给的任意减损单位，翻至其完整战斗力面。所有被翻面
;   的单位增加的战斗力总和不得超过 8。
;
; 规则接口：
;   24.31/24.52/24.53 第一回合模式卡按点数升序打出；24.4 卡牌移动力；
;   24.23 胜利点数（本卡 -1）；17.0 有补给；11.0/21.3 战斗力与减损面。
;
; 建模约定：
;   - (strength ?u) 是当前战斗力；(strength-gain ?u) 是翻回完整面时的
;     战斗力增量（完整 - 减损），由问题文件按算子印刷值给出。
;   - 预算 (replenish-used ?s) 初始 0，每翻一个单位增加其增量；
;     总量 <= 8 由 replenish-unit 的前置保证。
;   - 打出卡后开 (replenish-open ?s) 窗口；close-replenish 结束选择，
;     之后不能再翻。
;   - 只翻 (in-supply ?u ?s) 且 (reduced ?u) 的单位；翻面后删 reduced、
;     加 full-strength、strength 增加增量。
; ============================================================
(define (domain napoleon-card-04-replenishment)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :existential-preconditions
  )
  (:types
    side card card-type unit - object
  )
  (:constants
    mode - card-type
  )
  (:predicates
    ; ---- 卡牌与回合 ----
    (in-hand ?c - card ?s - side)
    (card-type ?c - card ?t - card-type)
    (played ?c - card)
    (mode-card-step)
    ; ---- 部队与补给 ----
    (unit-side ?u - unit ?s - side)
    (reduced ?u - unit)
    (full-strength ?u - unit)
    (in-supply ?u - unit ?s - side)
    ; ---- 整补窗口 ----
    (replenish-open ?s - side)
  )
  (:functions
    (inf-mp ?c - card)      ; 24.4：卡牌顶部步兵移动力 4
    (cav-mp ?c - card)      ; 24.4：卡牌顶部骑兵移动力 6
    (vp ?c - card)          ; 24.23：胜利点数 -1
    (deck-count ?c - card)  ; 牌堆中的数量 2
    (mode-rank ?c - card)   ; 24.52：模式卡点数 4
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (score ?s - side)
    (strength ?u - unit)        ; 当前战斗力
    (strength-gain ?u - unit)   ; 完整面 - 减损面
    (replenish-used ?s - side)  ; 已用整补点数，上限 8
  )

  ; ----------------------------------------------------------
  ; 打出卡牌 04：打开整补窗口，预算清零
  ; ----------------------------------------------------------
  (:action play-mode-card-04
    :parameters (?c - card ?s - side)
    :precondition (and
      (mode-card-step)
      (in-hand ?c ?s)
      (card-type ?c mode)
      (not (played ?c))
      (not (replenish-open ?s))
      ; 24.52：按点数升序，不能跳过点数更小的未打出模式卡
      (not (exists (?c2 - card)
             (and (in-hand ?c2 ?s)
                  (card-type ?c2 mode)
                  (not (played ?c2))
                  (< (mode-rank ?c2) (mode-rank ?c)))))
    )
    :effect (and
      (played ?c)
      (increase (score ?s) (vp ?c))
      ; 24.4 / 24.53：本卡移动力生效；后打的模式卡覆盖
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (replenish-open ?s)
      (assign (replenish-used ?s) 0)
    )
  )

  ; ----------------------------------------------------------
  ; 选一个减损单位翻面：有补给，且总增量不超过 8
  ; ----------------------------------------------------------
  (:action replenish-unit
    :parameters (?u - unit ?s - side)
    :precondition (and
      (mode-card-step)
      (replenish-open ?s)
      (unit-side ?u ?s)
      (reduced ?u)
      (in-supply ?u ?s)
      (<= (+ (replenish-used ?s) (strength-gain ?u)) 8)
    )
    :effect (and
      (not (reduced ?u))
      (full-strength ?u)
      (increase (strength ?u) (strength-gain ?u))
      (increase (replenish-used ?s) (strength-gain ?u))
    )
  )

  ; ----------------------------------------------------------
  ; 结束整补：关闭窗口
  ; ----------------------------------------------------------
  (:action close-replenish
    :parameters (?s - side)
    :precondition (and
      (mode-card-step)
      (replenish-open ?s)
    )
    :effect (not (replenish-open ?s))
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. “有补给的任意减损单位”：in-supply 由 17.0 的补给派生给出；本域
;    只把它作为前置，不重复计算补给线。
; 2. “翻至完整战斗力面”：删除 reduced、加 full-strength，并把当前
;    strength 增加 strength-gain；完整面的印刷值由问题文件给出。
; 3. “总和不得超过 8”：replenish-used 是累计预算，逐个单位检查
;    used + gain <= 8；超出时任一选择都会被前置挡住。
; 4. 模式卡升序：与卡 01/02 相同，用 mode-rank 比较未打出的模式卡。
; 5. 窗口关闭：close-replenish 是这张卡的一次性结算；关闭后同一方
;    不能再翻。若第二张副本被打出，会重新开窗并把预算清零（每张卡
;    各自 8 点）。
; ============================================================
