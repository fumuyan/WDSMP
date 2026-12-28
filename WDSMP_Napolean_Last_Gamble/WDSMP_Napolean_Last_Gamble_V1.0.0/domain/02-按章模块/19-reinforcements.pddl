; ============================================================
; 《拿破仑的孤注一掷》按章模块：reinforcements（从基准 domain.pddl 重新输出）
; ============================================================
(define (domain napoleon-reinforcements)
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
    (entry-hex ?u - unit ?h - hex)
    (hidden ?u - unit)
    (in-supply__reinforcements ?u - unit)
    (off-map ?u - unit)
    (phase-command-move)
    (reinforcement ?u - unit)
  )
  (:functions
    (arrival-turn ?u - unit)
    (entry-surcharge ?h - hex)
    (hex-cost ?h - hex)
    (mp ?u - unit)
    (turn)
  )
; ============================================================
; 《拿破仑的孤注一掷》19 增援 —— PDDL 2.1（数值流）
;
; 19 只有一条动作型规则：
;   r19.1 增援进场（a = <enter-reinforcement>，己方指挥移动环节）
; 19.21 的堆叠进场代价、19.22 的道路行军进场代价、19.23 的过剩堆叠等待
; 都是进场动作的代价/前置；19.1 的隐藏、接受指挥、有补给、轻骑兵拆分侦骑
; 是进场后的状态与 8/16 的接口。
;
; 进场格、进场回合由剧本给定；进场代价用 hex-cost 与 entry-surcharge：
; 同一回合同一格每多进一个单位/堆叠，surcharge +1（19.22；19.21 的“支付
; 先前堆叠的消耗”是同一思想的堆叠版，此处从简为 +1 递进）。
; ============================================================
  ; 规则 r19.1.1
  (:action enter-reinforcement
    :parameters (?u - unit ?h - hex)
    :precondition (and
      (phase-command-move)
      (reinforcement ?u)
      (off-map ?u)
      (= (turn) (arrival-turn ?u))          ; 按剧本回合进场
      (entry-hex ?u ?h)                     ; 按剧本进场格
      (>= (mp ?u) (+ (hex-cost ?h) (entry-surcharge ?h)))
    )
    :effect (and
      (not (off-map ?u))
      (at ?u ?h)
      (decrease (mp ?u) (+ (hex-cost ?h) (entry-surcharge ?h)))
      (increase (entry-surcharge ?h) 1)     ; 同回合后续单位/堆叠多花 1
      (accepted ?u)                         ; 19.1：进场回合接受指挥
      (in-supply__reinforcements ?u)                        ; 19.1：保持有补给到下次检定
      (hidden ?u)                           ; 19.1：进场时隐藏
    )
  )

; ============================================================
; 接口与边界：
;   19.1：增援在指挥移动环节进场，可在进场回合自由移动、接触敌方；可置于
;     “行军命令”下（20.3）；进场回合接受指挥、有补给，直到下次补给检定；
;     轻骑兵可作为战斗单位进场，也可拆分为侦骑进场（16.11 的变体）。
;   19.21 堆叠进场：同回合到达同格的多个战斗单位在满足堆叠限制时作为堆叠
;     进场；超出限制时，每个后续堆叠支付自身进入格的消耗，以及此前每个
;     堆叠的消耗。本域的 entry-surcharge 是 +1 递进（19.22 的模型）；
;     19.21 的“支付先前堆叠的消耗”需把 entry-surcharge 改为“累加先前
;     堆叠的 hex-cost 之和”，属问题文件的数值。
;   19.22 道路行军进场：每个单位占一个空格；第一个付第一格道路消耗；同回合
;     同格后续每个单位/堆叠比前一个多花 1；将领跟随本编制第一个堆叠进场，
;     辎重车在该编制最后到达单位之后进场——本域只写 +1 递进，将领/辎重车
;     的进场顺序属剧本/链的接口。
;   19.23 过剩堆叠：移动点数不足的堆叠在地图外等待后续回合；进场时仍接受
;     指挥。precondition 的 mp >= cost 已表达“不足则不能进场”。
; ============================================================
)
