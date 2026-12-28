; ============================================================
; 《拿破仑的孤注一掷》按章模块：expulsion（从基准 domain.pddl 重新输出）
; ============================================================
(define (domain napoleon-expulsion)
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
    (adjacent ?h1 ?h2 - hex)
    (at ?u - unit ?h - hex)
    (expelled ?d - unit)
    (movement-ended ?u - unit)
    (must-attack ?u - unit ?d - unit)
    (phase-move)
    (retreat-pending ?d - unit)
    (road-march ?u - unit)
    (side-of ?u - unit ?s - side)
    (vedette ?u - unit)
  )
  (:functions
    (attack-strength ?u - unit)
    (defense-strength ?h - hex ?s - side)
    (expelled-count ?d - unit)
    (move-cost ?h - hex)
    (mp ?u - unit)
  )
; ============================================================
; 《拿破仑的孤注一掷》9 驱逐 —— PDDL 2.1（数值流 + 条件效果）
;
; 9 只有一条规则：驱逐尝试
; 9.2 是成功/失败的后果：
;   成功（9.21）：被驱逐方按 12.3 撤退 2 格，驱逐方进入空出的格，可继续移动，
;                同一单位一回合最多被驱逐 2 次；
;   失败（9.22）：双方移除道路行军标记，驱逐方移动终止，下一战斗阶段必须进攻
;                同一敌方单位，战斗力比左移两列。
;
; 战斗力比是确定性的（不是掷骰），所以用条件效果分成功/失败两支，不引入概率。
; 双方战斗力由 (attack-strength)/(defense-strength) 给出；后者是“产生控制区
; 至该格的所有单位战斗力之和”，PDDL 不能聚合，需由状态维护或外部计算。
; ============================================================
  ; 规则 r9.1.1.1
  (:action expel
    :parameters (?u - unit ?d - unit ?h ?he - hex ?s - side)
    :precondition (and
      (phase-move)
      (at ?u ?h)
      (at ?d ?he)
      (adjacent ?h ?he)
      (side-of ?u ?s)
      (not (side-of ?d ?s))              ; 敌方
      (not (vedette ?u))                 ; 9.14：侦骑不能尝试驱逐
      (>= (mp ?u) (move-cost ?he))       ; 9.11：先支付敌方格的消耗
      (< (expelled-count ?d) 2)          ; 9.21：同一单位最多被驱逐 2 次
    )
    :effect (and
      (decrease (mp ?u) (move-cost ?he))

      ; 成功：对侦骑总是成功；否则战斗力比 >= 5:1
      (when
        (or (vedette ?d)
            (>= (/ (attack-strength ?u) (defense-strength ?h ?s)) 5))
        (and
          (not (at ?u ?h))
          (at ?u ?he)                    ; 进入空出的格
          (retreat-pending ?d)           ; 12.3 的撤退 2 格
          (expelled ?d)
          (increase (expelled-count ?d) 1)))

      ; 失败：移除道路行军标记、移动终止、下一战斗阶段必须进攻
      (when
        (and (not (vedette ?d))
             (< (/ (attack-strength ?u) (defense-strength ?h ?s)) 5))
        (and
          (not (road-march ?u))
          (not (road-march ?d))
          (movement-ended ?u)
          (must-attack ?u ?d))))
  )

; ============================================================
; 接口：
;   9.12 的战斗力比 = attack-strength / defense-strength；defense-strength 是
;     “产生控制区至该格的所有单位战斗力之和”，PDDL 不能聚合，需由状态维护
;     或问题文件按局面计算；地形修正（11.1）已折进这两个函数。
;   9.21 的撤退交 12.3（retreat-pending）；撤退 2 格的选择按 12.3 的优先级，
;     不在 9 里展开。
;   9.22 的“战斗力比左移两列、其他列修正不适用”交 10.x：must-attack 被 10.x
;     消费时，把列修正固定为左移 2 列。
;   9.21 的“可继续移动、可再次驱逐”由不设 movement-ended 表达；
;     “同一单位一回合最多被驱逐 2 次”由 expelled-count 前置表达。
; ============================================================
)
