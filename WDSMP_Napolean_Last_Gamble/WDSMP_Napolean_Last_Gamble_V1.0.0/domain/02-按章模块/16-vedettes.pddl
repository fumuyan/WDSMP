; ============================================================
; 《拿破仑的孤注一掷》按章模块：vedettes（从基准 domain.pddl 重新输出）
; ============================================================
(define (domain napoleon-vedettes)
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
    (accepted ?u - unit)
    (at ?u - unit ?h - hex)
    (ezoc__vedettes ?h - hex)
    (full-strength ?u - unit)
    (in-pool ?u - unit)
    (light-cavalry ?u - unit)
    (parent ?v - unit ?c - unit)
    (phase-move)
    (phase-reorg)
    (reduced ?u - unit)
    (vedette ?u - unit)
  )
  (:functions
    (mp ?u - unit)
  )
; ============================================================
; 《拿破仑的孤注一掷》16 侦骑 —— PDDL 2.1
;
; 16 有两条动作型规则：
;   r16.11 建立侦骑（a = <create-vedettes>，重组环节）
;   r16.12 再集结（a = <reassemble>，移动环节，整堆 +1 MP）
; 16.13 从混合类型单位创建/恢复侦骑是这两条的变体；
; 16.14 军属侦骑是可选约束；
; 16.2 的移动/堆叠/驱逐/战斗/控制区/战前撤退都是特性与接口，不另立动作。
;
; 侦骑在 PDDL 里是固定对象池：in-pool 表示未上场，at 表示已放置；
; 守卫单位在池中，创建时把其所属侦骑从池中放到地图，再集结时相反。
; ============================================================
  ; 规则 r16.1.1.1
  (:action create-vedettes
    :parameters (?c - unit ?h - hex)
    :precondition (and
      (phase-reorg)
      (light-cavalry ?c)
      (full-strength ?c)
      (at ?c ?h)
    )
    :effect (and
      ; 轻骑兵单位移出地图，放入完整战斗力放置栏
      (not (at ?c ?h))
      (in-pool ?c)
      ; 其所属侦骑从池中放到原位置（数量 = 侦骑值）
      (forall (?v - unit)
        (when (and (vedette ?v) (parent ?v ?c) (in-pool ?v))
          (at ?v ?h)))
    )
  )

  ; ---------- r16.12：再集结（移动环节） ----------
  ; 规则 r16.1.2.1
  (:action reassemble
    :parameters (?c - unit ?h - hex)
    :precondition (and
      (phase-move)
      (in-pool ?c)
      (>= (mp ?c) 1)                       ; 整堆 +1 MP
      (not (ezoc__vedettes ?h))                      ; 不能在敌方控制区中
      (exists (?v - unit)
        (and (vedette ?v) (parent ?v ?c) (at ?v ?h)))
    )
    :effect (and
      (not (in-pool ?c))
      (at ?c ?h)
      (decrease (mp ?c) 1)
      ; 侦骑移出地图、回到池中
      (forall (?v - unit)
        (when (and (vedette ?v) (parent ?v ?c) (at ?v ?h))
          (and (not (at ?v ?h)) (in-pool ?v))))
      ; 任一侦骑接受指挥，则再集结后的轻骑兵接受指挥
      (when (exists (?v - unit)
              (and (vedette ?v) (parent ?v ?c) (accepted ?v)))
            (accepted ?c))
    )
  )

; ============================================================
; 接口与边界：
;   16.13 混合类型单位：完整战斗力且有侦骑值的战斗单位，可翻到减损面并放置
;     相应数量侦骑（create-vedettes 的变体，前置加 (reduced ?c) 与翻转效果）；
;     移动阶段中与相应数量侦骑堆叠且不在 EZOC 时可翻回完整面并移除侦骑
;     （reassemble 的变体）。
;   16.14 军属侦骑：parent 关系限定在同一编制内，可选。
;   16.21 移动：侦骑按骑兵移动，须接受指挥或经主动性检定；道路上始终按道路
;     消耗，忽略道路行军限制，被道路行军单位忽略——7 的接口。
;   16.22 堆叠：同格最多 3 个侦骑（16.12 再集结时暂时超堆叠）。
;   16.23 驱逐：侦骑不能尝试驱逐；对侦骑的驱逐总是成功——9 的接口。
;   16.24 战斗：侦骑非战斗单位，不能进攻/防御，不计兵种协同，但与己方战斗
;     单位堆叠时承受该堆叠的战斗结果；被消灭的侦骑可经重组（22.25）返回。
;   16.25 控制区与撤退：侦骑有控制区但不阻挡敌方撤退；单位可退入敌方侦骑
;     控制区，必要时移开己方侦骑（12.31/12.32 的接口）。
;   16.26 战前撤退：与敌方接触且未与己方战斗单位堆叠的侦骑，须在骑兵撤退
;     步骤退 1–2 格，无法撤退则消灭（12.34）；侦骑不能阻止敌方战前撤退。
; ============================================================
)
