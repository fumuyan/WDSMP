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
# 20-march-orders 多方言规则源

;; 【规则】20-march-orders 领域声明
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
    (adjacent ?h1 ?h2 - hex)
    (adjacent-enemy ?u - unit)
    (at ?u - unit ?h - hex)
    (bridge-hex ?h - hex)
    (canceled-order ?u - unit)
    (cavalry ?u - unit)
    (enemy ?s1 ?s2 - side)
    (general-retreat ?s - side ?h - hex)
    (general-retreat-bonus ?u - unit)
    (general-retreat-exempt ?u - unit)
    (game-start)
    (in-command ?u - unit)
    (infantry ?u - unit)
    (leader-awake ?u - unit)
    (low-morale-unit ?u - unit)
    (map-edge ?h - hex)
    (march-eligible ?u - unit)
    (march-order ?u - unit)
    (march-order-reached ?u - unit)
    (march-order-target ?u - unit ?h - hex)
    (march-order__march_orders ?u - unit ?h - hex)
    (march-route-step ?h - hex ?from - hex ?to - hex)
    (march-step-allowed ?u - unit ?from - hex ?to - hex)
    (night)
    (night-move-allowed ?u - unit)
    (off-map ?u - unit)
    (passed ?u - unit)
    (pending-march-order ?u - unit ?h - hex)
    (phase-command)
    (phase-command-move)
    (phase-day-start)
    (phase-night-distribution)
    (phase-night-move-start)
    (phase-turn-end)
    (preset-order ?u - unit ?h - hex)
    (reinforcement ?u - unit)
    (retreat-target ?s - side ?h - hex)
    (side-of ?u - unit ?s - side)
    (town ?h - hex)
    (under-general-retreat ?u - unit ?h - hex)
    (used-general-retreat ?s - side)
    (used-night-order ?s - side)
    (used-start-order ?s - side)
    (vedette ?u - unit)
  )

;; 【规则】20-march-orders 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:functions
    (arrival-turn ?u - unit)
    (general-retreat-turn ?s - side)
    (march-speed ?u - unit)
    (mp ?u - unit)
    (turn)
  )

;; 【规则】20-march-orders derived — 20.4 夜晚：命令下步兵 2、骑兵 3，且只有命令下部队可在夜间移动； / 20.5 全体撤退：每局一次，全体视为接到命令，可逐单位释放，低士气重组 +1。
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (under-general-retreat ?u - unit ?h - hex)
    (exists (?s - side)
      (and (general-retreat ?s ?h) (side-of ?u ?s)
           (not (general-retreat-exempt ?u)))))

;; 【规则】20-march-orders derived — 20.1/6.2：行军命令（含全体撤退）下的单位视为接受指挥
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (march-order ?u - unit)
    (or (exists (?h - hex) (march-order__march_orders ?u ?h))
        (exists (?h - hex) (under-general-retreat ?u ?h))))

;; 【规则】20-march-orders derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (night-move-allowed ?u - unit)
    (or (not (night)) (march-order ?u)))

;; 【规则】20-march-orders derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (adjacent-enemy ?u - unit)
    (exists (?e - unit ?h ?he - hex ?s - side)
      (and (at ?u ?h) (side-of ?u ?s) (at ?e ?he)
           (not (side-of ?e ?s)) (adjacent ?h ?he))))

;; 【规则】20-march-orders derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (march-order-reached ?u - unit)
    (exists (?h - hex)
      (and (march-order__march_orders ?u ?h) (at ?u ?h))))

;; 【规则】20-march-orders derived — 20.22：普通行军命令或全体撤退的目标；march-route-step 是问题数据预计算 / 的最短路径下一步，march-step-allowed 让 7 的移动只能沿该下一步走。
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (march-order-target ?u - unit ?h - hex)
    (or (march-order__march_orders ?u ?h)
        (under-general-retreat ?u ?h)))

;; 【规则】20-march-orders derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (march-step-allowed ?u - unit ?from - hex ?to - hex)
    (or
      (not (exists (?h - hex) (march-order-target ?u ?h)))
      (exists (?h - hex)
        (and (march-order-target ?u ?h)
             (march-route-step ?h ?from ?to)))))

;; 【规则】20-march-orders derived — 20.51：命令下达回合，低士气部队的重组掷骰 +1
;; 【方言】[派生] PDDL2.2；[数值] PDDL2.1
;; 【代码】
(:derived (general-retreat-bonus ?u - unit)
    (and (low-morale-unit ?u)
         (exists (?s - side ?h - hex)
           (and (general-retreat ?s ?h) (side-of ?u ?s)
                (not (general-retreat-exempt ?u))
                (= (turn) (general-retreat-turn ?s))))))

;; 【规则】20-march-orders action — ---------- r20.21：开局选定部队的行军命令（每方每局一次） ----------
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
(:action issue-march-order
    :parameters (?u - unit ?h - hex ?s - side)
    :precondition (and
      (game-start)
      (side-of ?u ?s)
      (march-eligible ?u)
      (not (used-start-order ?s))
      (or (town ?h) (bridge-hex ?h))
      (not (exists (?h2 - hex) (march-order__march_orders ?u ?h2)))
      (not (pending-march-order ?u ?h))
    )
    :effect (and
      (march-order__march_orders ?u ?h)
      (used-start-order ?s)
    )
  )

;; 【规则】20-march-orders action — ---------- r20.42：夜晚分派阶段下达/改变行军命令 ---------- / 次日的第一个白天回合生效；因此只设置 pending，由 activate-night-orders 生效。
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
(:action issue-night-march-order
    :parameters (?u - unit ?h - hex ?s - side)
    :precondition (and
      (phase-night-distribution)
      (side-of ?u ?s)
      (march-eligible ?u)
      (not (used-night-order ?s))
      (or (town ?h) (bridge-hex ?h))
      (not (pending-march-order ?u ?h))
    )
    :effect (and
      (pending-march-order ?u ?h)
      (used-night-order ?s)
    )
  )

;; 【规则】20-march-orders action — 20.42：次日第一个白天回合开始时，夜晚命令生效，替换旧目标
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
(:action activate-night-orders
    :parameters ()
    :precondition (phase-day-start)
    :effect (and
      (not (night))
      ; 每个夜晚只允许一支部队接受新命令；次日起解除该限制
      (forall (?s - side) (not (used-night-order ?s)))
      (forall (?u - unit ?h - hex)
        (when (pending-march-order ?u ?h)
          (and
            (not (pending-march-order ?u ?h))
            (forall (?h2 - hex)
              (when (march-order__march_orders ?u ?h2)
                (not (march-order__march_orders ?u ?h2))))
            (march-order__march_orders ?u ?h))))
    )
  )

;; 【规则】20-march-orders action — ---------- 20.3：增援在进场回合接受行军命令 ----------
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:action issue-reinforcement-march-order
    :parameters (?u - unit ?h - hex)
    :precondition (and
      (phase-command-move)
      (reinforcement ?u)
      (off-map ?u)
      (march-eligible ?u)
      (= (turn) (arrival-turn ?u))
      (or (town ?h) (bridge-hex ?h))
      (not (pending-march-order ?u ?h))
    )
    :effect (march-order__march_orders ?u ?h)
  )

;; 【规则】20-march-orders action — ---------- r20.23：解除行军命令 ----------
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
(:action cancel-march-order
    :parameters (?u - unit ?h - hex)
    :precondition (and
      (march-order__march_orders ?u ?h)
      (not (pending-march-order ?u ?h))
      (or (not (preset-order ?u ?h)) (leader-awake ?u))
      (or (march-order-reached ?u)
          (adjacent-enemy ?u)
          (and (phase-command) (or (in-command ?u) (passed ?u))))
    )
    :effect (and
      (not (march-order__march_orders ?u ?h))
      (canceled-order ?u)
    )
  )

;; 【规则】20-march-orders action — ---------- r20.51：下达全体撤退 ----------
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:action issue-general-retreat
    :parameters (?s - side ?h - hex)
    :precondition (and
      (or (phase-command) (phase-night-distribution))
      (not (used-general-retreat ?s))
      (retreat-target ?s ?h)
    )
    :effect (and
      (general-retreat ?s ?h)
      (used-general-retreat ?s)
      (assign (general-retreat-turn ?s) (turn))
      (forall (?u - unit)
        (when (side-of ?u ?s) (not (general-retreat-exempt ?u))))
      (forall (?u - unit ?h2 - hex)
        (when (and (side-of ?u ?s) (march-order__march_orders ?u ?h2))
          (not (march-order__march_orders ?u ?h2))))
    )
  )

;; 【规则】20-march-orders action — 20.51：一个回合后（或已移动到与敌相邻），接受指挥的非低士气单位 / 可解除本部队的全体撤退命令，之后可自由移动。
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:action release-general-retreat
    :parameters (?u - unit ?h - hex ?s - side)
    :precondition (and
      (general-retreat ?s ?h)
      (side-of ?u ?s)
      (not (low-morale-unit ?u))
      (in-command ?u)
      (not (general-retreat-exempt ?u))
      (or (adjacent-enemy ?u)
          (> (turn) (general-retreat-turn ?s)))
    )
    :effect (general-retreat-exempt ?u)
  )

;; 【规则】20-march-orders action — ---------- r20.52：到达地图边缘目标格的单位离图 ----------
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
(:action exit-map
    :parameters (?u - unit ?h - hex ?s - side)
    :precondition (and
      (at ?u ?h)
      (side-of ?u ?s)
      (map-edge ?h)
      (general-retreat ?s ?h)
    )
    :effect (and
      (not (at ?u ?h))
      (off-map ?u)
    )
  )

;; 【规则】20-march-orders action — 20.52：到达目标格但选择留在地图上的单位，其全体撤退命令取消
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
(:action stay-after-general-retreat
    :parameters (?u - unit ?h - hex ?s - side)
    :precondition (and
      (at ?u ?h)
      (side-of ?u ?s)
      (map-edge ?h)
      (general-retreat ?s ?h)
    )
    :effect (general-retreat-exempt ?u)
  )

;; 【规则】20-march-orders action — 命令下的步兵 2 MP、骑兵 3 MP；非命令下单位 MP 置 0，且 7 的移动动作 / 还要通过 night-move-allowed 才能执行。
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:action begin-night-move-phase
    :parameters ()
    :precondition (phase-night-move-start)
    :effect (and
      (not (phase-night-move-start))
      (night)
      (forall (?u - unit)
        (when (and (march-order ?u) (infantry ?u)) (assign (mp ?u) 2)))
      (forall (?u - unit)
        (when (and (march-order ?u) (cavalry ?u)) (assign (mp ?u) 3)))
      (forall (?u - unit)
        (when (not (march-order ?u)) (assign (mp ?u) 0)))
    )
  )

;; 【规则】20-march-orders action — 20.23：解除行军命令造成的士气低落持续到该玩家回合结束
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:action end-player-turn
    :parameters ()
    :precondition (phase-turn-end)
    :effect (forall (?u - unit) (not (canceled-order ?u)))
  )
