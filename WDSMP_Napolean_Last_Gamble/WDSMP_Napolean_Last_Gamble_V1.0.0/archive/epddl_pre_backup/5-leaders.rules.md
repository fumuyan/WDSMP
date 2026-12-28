<!--
每段规则：
  【规则】<规则原文 / 章节号>
  【方言】<所用方言>
  【代码】<PDDL 代码>
方言标签：
  [经典] PDDL1.2/ADL        [数值] PDDL2.1/3.1        [派生] PDDL2.2
  [约束] PDDL3              [HDDL] 层次任务            [随机] PPDDL/RDDL
  [多智] MA-PDDL            [认知] EPDDL              [连续] PDDL+
-->
# 5-leaders 多方言规则源

;; 【规则】5-leaders 领域声明
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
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
    (is-commander ?l - leader)
    (leader-retreat-pending ?l - leader)
    (same-org ?u - combat-unit ?o - officer)
    (at ?l - leader ?h - hex)
    (captured ?l - leader)
    (is-commander ?l - leader)
    (leader-at-risk ?l - leader)
    (off-map ?l - leader)
  )

;; 【规则】5-leaders 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:functions
    (av ?l - leader)
    (return-turn ?l - leader)
    (turn)
  )

;; 【规则】5-leaders action — leader-at-risk 由 12.3/13.x 等触发条件置真（相邻敌方战斗单位且其控制区覆盖该格， / 或作为炮击目标且炮击取得相应结果）；此处执行 1–5 移开 / 6 被俘。
;; 【方言】[随机] PPDDL
;; 【代码】
(:action leader-capture-check
    :parameters (?l - leader ?h ?to - hex)
    :precondition (and
      (leader-at-risk ?l)
      (at ?l ?h)
      (not (captured ?l))
    )
    :effect (probabilistic
      (/ 5 6)
      (and (not (at ?l ?h)) (at ?l ?to) (not (leader-at-risk ?l)))
      (/ 1 6)
      (and (not (at ?l ?h)) (off-map ?l) (captured ?l) (not (leader-at-risk ?l)))
    )
  )

;; 【规则】5-leaders action — ---------- 5.42：与己方战斗单位堆叠的将领撤退检定（5/6 随堆叠撤退，1/6 被俘） ----------
;; 【方言】[随机] PPDDL
;; 【代码】
(:action leader-retreat-check
    :parameters (?l - leader ?h ?to - hex)
    :precondition (and
      (leader-retreat-pending ?l)
      (at ?l ?h)
      (not (captured ?l))
    )
    :effect (probabilistic
      (/ 5 6)
      (and (not (at ?l ?h)) (at ?l ?to) (not (leader-retreat-pending ?l)))
      (/ 1 6)
      (and (not (at ?l ?h)) (off-map ?l) (captured ?l) (not (leader-retreat-pending ?l)))
    )
  )

;; 【规则】5-leaders action — ---------- 5.52：替代军官在两回合后的指挥阶段开始返回 ----------
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:action leader-returns
    :parameters (?l - leader ?h - hex)
    :precondition (and
      (off-map ?l)
      (not (captured ?l))
      (not (is-commander ?l))
      (= (turn) (return-turn ?l))
      (exists (?u - combat-unit ?h2 - hex)
        (and (at ?u ?h2)
             (or (= ?h2 ?h) (adjacent ?h2 ?h))
             (or (is-commander ?l)
                 (exists (?o - officer) (and (= ?o ?l) (same-org ?u ?o))))))
    )
    :effect (and
      (not (off-map ?l))
      (at ?l ?h)
      (decrease (av ?l) 1)
    )
  )
