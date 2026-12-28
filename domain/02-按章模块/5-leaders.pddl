; ============================================================
; 《拿破仑的孤注一掷》按章模块：leaders（从基准 domain.pddl 重新输出）
; ============================================================
(define (domain napoleon-leaders)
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
  )
  (:functions
  )
; ============================================================
; 《拿破仑的孤注一掷》5 将领 —— PDDL+（事件/过程）
;
; 5 没有新的原子动作：
;   5.1 用途、5.2 种类是数据与定义（指挥值、主动值、移动力、指挥范围）；
;   5.3 是对 7.x 移动的限制（将领进入敌方控制区）；
;   5.41/5.42 是对 12.4 推进、12.3 撤退的修改；
;   5.52 是定时归队（两回合后，主动值 -1），属 PDDL+ 事件。
;
; 所以本域 E=T=∅，只有数据、5.52 的事件，以及 5.51 的触发点；
; ============================================================
)
