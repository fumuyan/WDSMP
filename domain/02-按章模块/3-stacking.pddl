; ============================================================
; 《拿破仑的孤注一掷》按章模块：stacking（从基准 domain.pddl 重新输出）
; ============================================================
(define (domain napoleon-stacking)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :disjunctive-preconditions :existential-preconditions
    :universal-preconditions :conditional-effects :equality
    :derived-predicates :probabilistic-effects :constraints
  )
  (:types
    object
    side hex edge formation source path card card-type result column roll
    die-face weather-kind effect-kind division round rule force
    unit - object
    command-target - unit
    blocker - command-target
    zoc-unit - blocker
    combat-unit - zoc-unit
    infantry cavalry artillery - combat-unit
    leader - unit
    officer - leader
    commander - leader
    commander-officer - officer
    vedette - zoc-unit
    vehicle - command-target
    pontoon train - vehicle
    stack - command-target
  )
  (:predicates
    (has-officer ?h - hex)
    (in ?u - unit ?h - hex)
    (phase-end)
    (pontoon ?u - unit)
    (road-march ?u - unit)
    (same-division-hex ?h - hex)
    (same-division-unit ?u1 ?u2 - combat-unit)
    (stack-legal ?h - hex)
    (train ?u - unit)
  )
  (:functions
    (infantry-count ?h - hex)
    (stack-count ?h - hex)
    (vedette-count ?h - hex)
  )
; ============================================================
; 《拿破仑的孤注一掷》3 堆叠 —— PDDL 3（约束）+ PDDL 2.2（派生）
;
; 3 没有原子动作：3.1 是移动的代价与检查时点，3.21–3.24 是堆叠上限，
; 3.3 是移动/移开的限制。它们全部是 Φ（合法状态的不变式）与 Ω（代价与
; 上限公理），所以本域没有 :action；用 :constraints 表达“阶段结束时必须
; 成立”，用 :derived 表达“同师整堆”与“堆叠合法”。
;
; 3.1 的代价、3.3 的道路行军/浮桥限制是对 7 移动与 18 移开动作的
; 接口，写在文件末尾的注释里，不在本域新增动作。
; ============================================================
  (:derived (same-division-hex ?h - hex)
    (forall (?u1 ?u2 - combat-unit)
      (or (not (and (in ?u1 ?h) (in ?u2 ?h)))
          (same-division-unit ?u1 ?u2))))

  ; 3.21 / 3.22 / 3.23 / 3.24 的合取
  (:derived (stack-legal ?h - hex)
    (and
      ; 总数：基本 2；同师无将 3；有军官 5
      (or (<= (stack-count ?h) 2)
          (and (same-division-hex ?h) (<= (stack-count ?h) 3))
          (and (has-officer ?h) (<= (stack-count ?h) 5)))
      ; 步兵：有军官时最多 2，整堆同师则 3
      (or (not (has-officer ?h))
          (and (same-division-hex ?h) (<= (infantry-count ?h) 3))
          (and (not (same-division-hex ?h)) (<= (infantry-count ?h) 2)))
      ; 3.24：额外侦骑最多 3
      (<= (vedette-count ?h) 3)))

  ; 3.1：仅在一个阶段结束时检查堆叠上限
  (:constraints
    (and
      (always
        (imply (phase-end)
               (forall (?h - hex) (stack-legal ?h))))))

; ============================================================
; 以下不是 3 的动作，而是 3 对别章动作的接口（写进 7 / 18）：
;
; 3.1 代价：
;   移动到有己方战斗单位的格：地形消耗 + 1 MP；
;   经过（不停留）：不额外花费。
;   在 7 里用两个动作变体实现：
;     move-into-empty   : 正常地形消耗
;     move-into-stack   : 地形消耗 + 1
;   并维护 (stack-count ?to) 的增减。
;
; 3.3 道路行军：
;   move-into-stack 的前置加 (not (road-march ?u))；
;   move-through 的前置加：
;     (not (exists (?v - unit)
;            (and (in ?v ?to) (road-march ?v))))
;   道路行军单位穿过非道路行军单位：默认允许，不加前置。
;
; 3.3 浮桥与辎重车：
;   不能与任何单位同格；被移开时消灭（18.16）。
;   可在 18 的移开动作里写：
;     (when (or (pontoon ?u) (train ?u)) (not (in ?u ?h)))
;   并在状态里标记该单位被消灭。
;
; 3.23 将领离开导致超堆叠：
;   由 (always (imply (phase-end) (stack-legal ?h))) 迫使超出的单位在
;   阶段结束前离开；离格本身按 12.3（撤退）或 12.36（移开），不属 3。
; ============================================================
)
