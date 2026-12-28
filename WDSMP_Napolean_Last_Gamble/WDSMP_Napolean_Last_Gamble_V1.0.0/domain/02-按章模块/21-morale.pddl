; ============================================================
; 《拿破仑的孤注一掷》按章模块：morale（从基准 domain.pddl 重新输出）
; ============================================================
(define (domain napoleon-morale)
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
    (canceled-order ?u - unit)
    (formation-of ?u - unit ?f - formation)
    (low-morale-formation ?f - formation)
    (low-morale-unit ?u - unit)
    (out-of-supply ?u - unit)
  )
  (:functions
    (casualty-marker ?f - formation)
    (morale-level ?f - formation)
  )
; ============================================================
; 《拿破仑的孤注一掷》21 士气低落 —— PDDL 2.2（派生谓词）
;
; 21 没有原子动作：
;   21 是士气低落状态的定义（三个触发），
;   21.1 是伤亡程度标记与士气低落等级，
;   21.2 是影响（主动值 -1、不能推进/冲锋、炮击 1R 可退、重组掷骰），
;   21.3 是从士气低落中重整（重组降低标记、低于等级即恢复）。
; 所以 E=T=∅；代码是 low-morale / low-morale-unit 的派生。
;
; 关键：low-morale 由“伤亡标记 >= 士气低落等级”派生，重组（22.2）降低
; 标记后自动恢复；脱离补给与解除行军命令是单位级触发，用 low-morale-unit
; 的析取项表达。
; ============================================================
  (:derived (low-morale-formation ?f - formation)
    (>= (casualty-marker ?f) (morale-level ?f)))

  ; 21 的三个触发：编制低士气、断补（17.2）、解除行军命令（20.23）
  (:derived (low-morale-unit ?u - unit)
    (or
      (exists (?f - formation)
        (and (formation-of ?u ?f) (low-morale-formation ?f)))
      (out-of-supply ?u)
      (canceled-order ?u)))

; ============================================================
; 21.2 的影响（接口，不写成动作）：
;   主动值：低士气的军官/战斗单位 AV -1（例外：回复 22.12）——6.3/12.2 的
;     AV 取值时判断 low-morale-unit。
;   移动：不影响移动；将领与战斗单位可用道路行军、可接受行军命令。
;   战斗：不能战后推进；骑兵不能冲锋；城堡中的低士气单位不获得 15.22 的
;     增益；低士气单位被消灭时移除其低士气标记——12.4/14.2/15.22 的接口。
;   炮击：承受 1R 结果（13.38）时可撤退 1 格——13.38 的接口。
;   重组：重组时当前玩家必须为低士气编制的每个战斗单位掷骰（22.23-3），
;     5 或 6 则该单位永久消灭；若该编制本回合接受了全体撤退，+1 骰点；
;   21.1 说明：出现在战斗中的单位少于 3 个的编制，只会因缺补给而低士气。
;   21.3：被消灭单位重组时，伤亡标记减少其完整（非减损）战斗力格数；
;     再次被消灭则增加同样格数；低于等级即恢复并移除标记；作为伤亡标记
;     的单位在该编制其余单位全部回复后才能重组。
; ============================================================
)
