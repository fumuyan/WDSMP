(define (domain napoleon-20-march-orders-classical)
  (:requirements :adl)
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
  (:constants
    d1 d2 d3 d4 d5 d6 - die-face
    r1 r2 r3 r4 r5 r6 - roll
    Ae Ar Ar2 Ar3 Dr Dr2 Dr3 Dr4 De Ex Sk R1 S R2 Pr Pr1 Pr2 OR ArStar DrStar - result
    los-adj bombard-forbidden pontoon-forbidden fortification-forbidden charge-plus-1 river-frozen arstar-to-melee move-double infantry-factor-low artillery-factor-low artillery-factor-adjacent-low bombard-mod-2 bombard-mod-1 extinguishes-fire - effect-kind
    mode tactical game arrival march leader-card - card-type
  )
  (:predicates
    (roll-face ?r - roll ?d - die-face)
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
  ;; 规则：20-march-orders action — ---------- r20.21：开局选定部队的行军命令（每方每局一次） ----------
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
  ;; 规则：20-march-orders action — ---------- r20.42：夜晚分派阶段下达/改变行军命令 ---------- / 次日的第一个白天回合生效；因此只设置 pending，由 activate-night-orders 生效。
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
  ;; 规则：20-march-orders action — 20.42：次日第一个白天回合开始时，夜晚命令生效，替换旧目标
  (:action activate-night-orders
      :parameters ()
      :precondition (phase-day-start)
      :effect (and
        (not (night))
        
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
  ;; 规则：20-march-orders action — ---------- r20.23：解除行军命令 ----------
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
  ;; 规则：20-march-orders action — ---------- r20.52：到达地图边缘目标格的单位离图 ----------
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
  ;; 规则：20-march-orders action — 20.52：到达目标格但选择留在地图上的单位，其全体撤退命令取消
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
)
