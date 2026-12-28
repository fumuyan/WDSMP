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
# 19-reinforcements 多方言规则源

;; 【规则】19-reinforcements 领域声明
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
    (accepted ?u - unit)
    (at ?u - unit ?h - hex)
    (auto-supply ?u - unit)
    (blocked-entry ?h - hex)
    (delayed ?u - unit)
    (enemy-occupied ?h - hex)
    (entry-open ?u - unit ?h - hex)
    (entry-available ?h - hex)
    (entry-unblocked ?u - unit ?h - hex)
    (entry-hex ?u - unit ?h - hex)
    (ezoc ?s - side ?h - hex)
    (formation-of ?u - unit ?f - formation)
    (hidden ?u - unit)
    (in-pool ?v - unit)
    (light-cavalry ?c - unit)
    (nearest-open-entry ?h0 - hex ?h - hex)
    (off-map ?u - unit)
    (parent ?v - unit ?c - unit)
    (phase-command-move)
    (phase-command-move-start)
    (reinforcement ?u - unit)
    (same-reinforcement-group ?u1 - unit ?u2 - unit)
    (side-of ?u - unit ?s - side)
    (vedette ?v - unit)
  )

;; 【规则】19-reinforcements 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:functions
    (arrival-turn ?u - unit)
    (entry-prior-cost ?h - hex)
    (entry-distance ?h1 - hex ?h2 - hex)
    (entry-surcharge ?h - hex)
    (hex-cost ?h - hex)
    (mp ?u - unit)
    (turn)
  )

;; 【规则】19-reinforcements derived — 进场格、进场回合由剧本给定。entry-surcharge 是道路行军进场的 +1 递进； / entry-prior-cost 是堆叠进场时此前每个堆叠的 hex-cost 之和（19.21）。
;; 【方言】[派生] PDDL2.2；[数值] PDDL2.1
;; 【代码】
(:derived (entry-open ?u - unit ?h - hex)
    (or (and (not (delayed ?u)) (= (turn) (arrival-turn ?u)))
        (and (delayed ?u) (>= (turn) (arrival-turn ?u)))))

;; 【规则】19-reinforcements derived — 19.32：同格存在被推迟的其他编制增援时，后续增援必须等它进场
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (entry-unblocked ?u - unit ?h - hex)
    (not (exists (?d - unit)
           (and (delayed ?d) (off-map ?d) (entry-hex ?d ?h)
                (not (same-reinforcement-group ?d ?u))))))

;; 【规则】19-reinforcements derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (same-reinforcement-group ?u1 - unit ?u2 - unit)
    (or (= ?u1 ?u2)
        (exists (?f - formation)
          (and (formation-of ?u1 ?f) (formation-of ?u2 ?f)))))

;; 【规则】19-reinforcements derived — 19.31：进场格被敌方战斗单位/己方战斗单位/敌方控制区占据
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (blocked-entry ?h - hex)
    (or (exists (?c - combat-unit) (at ?c ?h))
        (exists (?s - side) (ezoc ?s ?h))))

;; 【规则】19-reinforcements derived — 19.31：无战斗单位且无敌方控制区的格；取距进场格最近的可用格
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (entry-available ?h - hex)
    (not (blocked-entry ?h)))

;; 【规则】19-reinforcements derived
;; 【方言】[派生] PDDL2.2；[数值] PDDL2.1
;; 【代码】
(:derived (nearest-open-entry ?h0 - hex ?h - hex)
    (and (entry-available ?h)
         (forall (?h2 - hex)
           (imply (entry-available ?h2)
                  (<= (entry-distance ?h0 ?h) (entry-distance ?h0 ?h2))))))

;; 【规则】19-reinforcements action — 19.1/19.22：指挥移动环节开始时，清空本回合的进场加价
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:action begin-reinforcement-phase
    :parameters ()
    :precondition (phase-command-move-start)
    :effect (and
      (not (phase-command-move-start))
      (forall (?h - hex) (assign (entry-surcharge ?h) 0))
      (forall (?h - hex) (assign (entry-prior-cost ?h) 0))
    )
  )

;; 【规则】19-reinforcements action — 规则 r19.1.1（19.22 道路行军进场）
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:action enter-reinforcement
    :parameters (?u - unit ?h - hex)
    :precondition (and
      (phase-command-move)
      (reinforcement ?u)
      (off-map ?u)
      (entry-open ?u ?h)
      (entry-unblocked ?u ?h)
      (entry-hex ?u ?h)
      (>= (mp ?u) (+ (hex-cost ?h) (entry-surcharge ?h)))
    )
    :effect (and
      (not (off-map ?u))
      (at ?u ?h)
      (decrease (mp ?u) (+ (hex-cost ?h) (entry-surcharge ?h)))
      (increase (entry-surcharge ?h) 1)
      (not (delayed ?u))
      (accepted ?u)
      (auto-supply ?u)
      (hidden ?u)
    )
  )

;; 【规则】19-reinforcements action — 19.21：非道路堆叠进场；后续堆叠支付自身 + 此前每个堆叠的进场消耗
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:action enter-reinforcement-stack
    :parameters (?u - unit ?h - hex)
    :precondition (and
      (phase-command-move)
      (reinforcement ?u)
      (off-map ?u)
      (entry-open ?u ?h)
      (entry-unblocked ?u ?h)
      (entry-hex ?u ?h)
      (>= (mp ?u) (+ (hex-cost ?h) (entry-prior-cost ?h)))
    )
    :effect (and
      (not (off-map ?u))
      (at ?u ?h)
      (decrease (mp ?u) (+ (hex-cost ?h) (entry-prior-cost ?h)))
      (increase (entry-prior-cost ?h) (hex-cost ?h))
      (not (delayed ?u))
      (accepted ?u)
      (auto-supply ?u)
      (hidden ?u)
    )
  )

;; 【规则】19-reinforcements action — 19.1：轻骑兵可作为战斗单位进场，也可拆分为侦骑进场（16.11 的变体）
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:action enter-reinforcement-vedettes
    :parameters (?c - unit ?h - hex)
    :precondition (and
      (phase-command-move)
      (reinforcement ?c)
      (off-map ?c)
      (entry-open ?c ?h)
      (entry-unblocked ?c ?h)
      (entry-hex ?c ?h)
      (light-cavalry ?c)
      (not (delayed ?c))
      (forall (?v - unit)
        (imply (and (vedette ?v) (parent ?v ?c)) (in-pool ?v)))
      (>= (mp ?c) (+ (hex-cost ?h) (entry-surcharge ?h)))
    )
    :effect (and
      (in-pool ?c)
      (not (delayed ?c))
      (decrease (mp ?c) (+ (hex-cost ?h) (entry-surcharge ?h)))
      (increase (entry-surcharge ?h) 1)
      (forall (?v - unit)
        (when (and (vedette ?v) (parent ?v ?c))
          (and (not (in-pool ?v))
               (at ?v ?h)
               (accepted ?v)
               (auto-supply ?v)
               (hidden ?v))))
    )
  )

;; 【规则】19-reinforcements action — 19.32：主动推迟一支增援部队；同一增援部队必须全部推迟或全部不推迟
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
(:action delay-reinforcement-group
    :parameters (?g - formation)
    :precondition (and
      (phase-command-move)
      (exists (?u - unit)
        (and (formation-of ?u ?g) (reinforcement ?u) (off-map ?u)))
      (forall (?u - unit)
        (imply (and (formation-of ?u ?g) (reinforcement ?u))
               (off-map ?u)))
    )
    :effect (forall (?u - unit)
      (when (and (formation-of ?u ?g) (reinforcement ?u) (off-map ?u))
        (delayed ?u)))
  )

;; 【规则】19-reinforcements action — 19.31：进场格被堵时，改到问题数据给出的最近可用格
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
(:action reroute-reinforcement
    :parameters (?u - unit ?h0 ?h - hex ?s - side)
    :precondition (and
      (phase-command-move)
      (reinforcement ?u)
      (off-map ?u)
      (entry-hex ?u ?h0)
      (blocked-entry ?h0)
      (nearest-open-entry ?h0 ?h)
      (not (exists (?c - combat-unit) (at ?c ?h)))
      (side-of ?u ?s)
      (not (ezoc ?s ?h))
    )
    :effect (and
      (not (entry-hex ?u ?h0))
      (entry-hex ?u ?h)
    )
  )
