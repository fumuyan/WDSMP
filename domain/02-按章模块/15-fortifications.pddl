; ============================================================
; 《拿破仑的孤注一掷》按章模块：fortifications（从基准 domain.pddl 重新输出）
; ============================================================
(define (domain napoleon-fortifications)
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
    (artillery ?u - unit)
    (at ?u - unit ?h - hex)
    (castle ?h - hex)
    (castle-active ?h - hex)
    (cavalry ?u - unit)
    (fortification ?h - hex)
    (infantry ?u - unit)
    (moved ?u - unit)
    (phase-move)
    (vehicle ?u - unit)
  )
  (:functions
    (infantry-count ?h - hex)
  )
; ============================================================
; 《拿破仑的孤注一掷》15 筑垒 —— PDDL 2.1
;
; 15 只有一条动作型规则：
;   r15.32 构筑工事化阵地（a = <build-fortification>）
; 其余是约束与修正：
;   15.11 控制区不延伸进筑垒格；相邻单位必须进攻筑垒中的敌方单位；
;   15.12 筑垒中的单位不强制进攻；若进攻，则其相邻敌方单位都必须被进攻；
;   15.13 可推进/撤退进筑垒；
;   15.14 不能对筑垒骑兵冲锋；15.15 进攻筑垒无兵种协同增益；
;   15.21 城堡内炮兵/骑兵/车辆或 >2 步兵时，城堡对战斗无影响；
;   15.22 城堡防御：Dr/Dr2/Dr3/Dr4 按“近战”处理（例外：全士气低落、
;        或撤退结果来自近战表）；
;   15.23 炮兵不能炮击城堡格，但可常规进攻；
;   15.31 完成工事化阵地中的防御步兵战斗力加倍；城镇中构筑则两者都生效。
;
; 这些修正落在 4.x（控制区）、11.x（兵种协同/地形）、12.x（结果）、
; 13.x（炮击）、14.x（冲锋）的前置或效果里，本域只写构筑动作与城堡生效的派生。
; ============================================================
  (:derived (castle-active ?h - hex)
    (and
      (castle ?h)
      (<= (infantry-count ?h) 2)
      (not (exists (?u - unit)
             (and (at ?u ?h)
                  (or (artillery ?u) (cavalry ?u) (vehicle ?u)))))))

  ; ---------- r15.32：构筑工事化阵地 ----------
  ; 构筑格中至少有 2 个在本移动阶段未移动的步兵；城镇中只需 2 点兵力的步兵。
  ; 规则 r15.3.2.1
  (:action build-fortification
    :parameters (?h - hex ?i1 ?i2 - unit)
    :precondition (and
      (phase-move)
      (at ?i1 ?h)
      (at ?i2 ?h)
      (infantry ?i1)
      (infantry ?i2)
      (not (= ?i1 ?i2))
      (not (moved ?i1))
      (not (moved ?i2))
      (not (fortification ?h))
    )
    :effect (and (fortification ?h))
  )

; ============================================================
; 接口：
;   15.11 控制区不延伸进筑垒格：4.1 的 zoc 派生加 (not (or (castle ?h)
;     (fortification ?h)))；相邻单位进入敌方战斗单位相邻格必须停止。
;   15.12 筑垒中的单位不强制进攻；若进攻，其相邻敌方单位都必须被进攻——
;     10.31 的强制进攻判定的例外。
;   15.13 可推进/撤退进筑垒：12.4/12.3 的效果允许进入 (castle ?h) 或
;     (fortification ?h)。
;   15.14 不能对筑垒骑兵冲锋：14.2 的 charge 前置加
;     (not (or (castle ?h1) (fortification ?h1)))。
;   15.15 进攻筑垒无兵种协同：11.2 的 combined-arms 在目标为筑垒时不适用。
;   15.21 城堡失效：castle-active 为假时，4.2、11.1F、11.2、13.33、14.22
;     的城堡效果都不生效；城镇地形仍生效。
;   15.22 城堡防御：castle-active 且非全士气低落时，Dr/Dr2/Dr3/Dr4 改为 Sk
;     （12.1 的结果执行）；若撤退结果来自近战表，则不改。
;   15.23 炮兵不能炮击城堡格：13 的 bombard 前置加 (not (castle ?ht))。
;   15.31 工事化阵地防御：其中的步兵 strength 加倍；城镇中构筑则城镇与工事
;     的效果都生效（strength 的赋值）。
; ============================================================
)
