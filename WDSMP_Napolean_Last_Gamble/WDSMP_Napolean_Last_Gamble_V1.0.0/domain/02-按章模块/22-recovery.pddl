; ============================================================
; 《拿破仑的孤注一掷》按章模块：recovery（从基准 domain.pddl 重新输出）
; ============================================================
(define (domain napoleon-recovery)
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
    (at ?u - unit ?h - hex)
    (can-reorganize ?l - leader ?u - combat-unit)
    (ezoc__recovery ?h - hex)
    (in-range4 ?l - leader ?x - object)
    (is-commander ?l - leader)
    (night)
    (ooc ?l - leader)
    (phase-recovery)
    (phase-reorg)
    (recovered ?u - unit)
    (reduced ?u - unit)
    (same-org ?u - combat-unit ?o - officer)
    (waiting ?u - unit)
  )
  (:functions
    (av ?u - unit)
  )
; ============================================================
; 《拿破仑的孤注一掷》22 回复与重组 —— PDDL 2.1 + PPDDL
;
; 22 有两条动作型规则：
;   r22.12 回复（a = <recover-unit>，回复环节，主动性检定）
;   r22.22 重组（a = <reorganize>，重组环节，将领把已回复单位带回地图）
; 22.13 夜晚自动回复是自动事件（不是可选动作）；
; 22.23/22.24/22.25 是重组的限制、军官标记与侦骑返回。
; ============================================================
  ; 规则 r22.1.2.1
  (:action recover-unit
    :parameters (?u - unit)
    :precondition (and
      (phase-recovery)
      (waiting ?u)
      (not (night))                     ; 夜晚用 22.13 的自动回复
    )
    :effect (probabilistic
      (/ (av ?u) 6)
      (and (not (waiting ?u)) (recovered ?u) (reduced ?u))
      (- 1 (/ (av ?u) 6))
      (waiting ?u)
    )
  )

  ; ---------- 22.23/22.24 的派生：谁能重组谁、谁不脱离指挥 ----------
  ; 22.23：军官仅能重组其编制的单位；统帅可以重组在其指挥范围内的军官
  ;   对应的己方编制的单位（术语表把统帅写成“任意单位”，与 22.23 不一致，
  ;   本域以正文 22.23 为准）。
  ; 22.24：统帅和统帅—军官在重组时不脱离指挥。
  (:derived (is-commander ?l - leader)
    (or (exists (?c - commander) (= ?c ?l))
        (exists (?co - commander-officer) (= ?co ?l))))

  (:derived (can-reorganize ?l - leader ?u - combat-unit)
    (or
      ; 军官：本编制单位
      (exists (?o - officer) (and (= ?o ?l) (same-org ?u ?o)))
      ; 统帅/统帅—军官：指挥范围内军官对应的己方编制单位
      (and (is-commander ?l)
           (exists (?o - officer) (and (in-range4 ?l ?o) (same-org ?u ?o))))))

  ; ---------- r22.22：重组 ----------
  ; 每个符合条件的将领可带回 2 个战斗单位（加最多 3 个侦骑）；
  ; 22.23：将领在敌方控制区不能重组；军官仅能重组本编制单位；
  ; 22.24：尝试重组的军官放脱离指挥标记，直到下一个己方指挥环节
  ;        （侦骑例外；统帅/统帅—军官不脱离指挥）。
  ; 规则 r22.2.2.1
  (:action reorganize
    :parameters (?l - leader ?h - hex ?u1 ?u2 - combat-unit)
    :precondition (and
      (phase-reorg)
      (at ?l ?h)
      (not (ezoc__recovery ?h))
      (recovered ?u1)
      (recovered ?u2)
      (not (= ?u1 ?u2))
      (can-reorganize ?l ?u1)
      (can-reorganize ?l ?u2)
    )
    :effect (and
      (not (recovered ?u1))
      (at ?u1 ?h)
      (not (recovered ?u2))
      (at ?u2 ?h)
      ; 22.24：统帅与统帅—军官不脱离指挥
      (when (not (is-commander ?l)) (ooc ?l))
    )
  )

; ============================================================
; 接口与边界：
;   22.13 夜晚自动回复：夜晚 AM 回合的己方回复环节开始时，把所有仍在等待
;     回复单位栏的战斗单位翻到减损面并移到已回复区——自动事件，不写成
;     可选动作；可用 PDDL+ 事件或链的阶段结算表达。
;   22.23 限制：将领在敌方控制区不能重组；军官仅能重组本编制；统帅可在
;     指挥范围内重组军官对应的单位（can-reorganize）；低士气编制的单位
;     重组时有被消灭风险（仍为接口）。
;     术语表 28 页把统帅写成“可以重组任意单位”，与正文 22.23 不一致；
;     本域以 22.23 为准。
;   22.24：军官重组不必接受指挥，但每次尝试后放脱离指挥标记直到下一个
;     己方指挥环节（侦骑例外）；统帅与统帅—军官重组时不脱离指挥
;     （is-commander）。
;   22.25：战斗中被消灭的侦骑放等待回复单位栏的未回复区；侦察中被消灭的
;     按侦察表放置。战斗力减损的轻骑兵单位没有侦骑值，减损后不能放侦骑。
;   22.22 的“每个将领 2 个战斗单位 + 最多 3 个侦骑”：本动作取 2 个战斗
;     单位；侦骑需另加参数或另写变体。
; ============================================================
)
