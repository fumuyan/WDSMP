(define (domain napoleon-18-vehicles-classical)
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
    (active ?s - side)
    (adjacent ?h1 ?h2 - hex)
    (at ?u - unit ?h - hex)
    (blocked ?e - edge)
    (bridge-edge ?h1 ?h2 - hex)
    (captured-by ?v - unit ?s - side)
    (damaged-bridge ?h1 ?h2 - hex)
    (deployed ?p - unit ?e - edge)
    (edge ?e - edge ?h1 - hex ?h2 - hex)
    (eliminated ?u - unit)
    (enemy ?s1 ?s2 - side)
    (enemy-occupied ?h - hex)
    (ezoc__vehicles ?h - hex)
    (frost)
    (off-map ?u - unit)
    (out-of-supply ?u - unit)
    (phase-command)
    (phase-command-start)
    (phase-combat)
    (phase-move)
    (phase-move-start)
    (pontoon ?u - unit)
    (pontoon-forbidden)
    (fire-pontoon-forbidden ?h - hex)
    (pontoon-bridge ?h1 ?h2 - hex)
    (pontoon-captured ?p - unit)
    (retreat-blocked ?u - unit ?to - hex)
    (retreat-pending ?u - unit)
    (river-edge ?h1 ?h2 - hex)
    (road-edge ?h1 ?h2 - hex)
    (road-hex ?h - hex)
    (road-march ?u - unit)
    (side-of ?u - unit ?s - side)
    (slope-bottom ?h - hex)
    (snow)
    (snowstorm)
    (stream-edge ?h1 ?h2 - hex)
    (train ?u - unit)
    (train-captured ?v - unit)
    (trail-edge ?h1 ?h2 - hex)
    (vehicle ?u - unit)
    (vehicle-captured ?v - unit)
    (vehicle-destroyed ?v - unit)
    (vehicle-move-blocked ?u - unit ?to - hex)
    (vehicle-resolved ?v - unit)
    (vehicle-side ?p - unit)
    (vehicle-terrain-blocked ?u - unit ?from - hex ?to - hex)
    (waiting ?u - unit)
  )
  ;; 规则：18-vehicles action — 18.2/18.34：下一个己方指挥环节开始时，浮桥不再阻塞
  (:action ready-pontoons
      :parameters ()
      :precondition (phase-command-start)
      :effect (forall (?e - edge) (not (blocked ?e)))
    )
  ;; 规则：18-vehicles action — 18.14：每个移动阶段清一次车辆的“本阶段已检定”标记
  (:action begin-vehicle-phase
      :parameters ()
      :precondition (phase-move-start)
      :effect (forall (?v - unit) (not (vehicle-resolved ?v)))
    )
  ;; 规则：18-vehicles action — 规则 r18.3.1.1
  (:action deploy-pontoon
      :parameters (?p - unit ?h1 ?h2 - hex ?e - edge)
      :precondition (and
        (phase-move)
        (pontoon ?p)
        (at ?p ?h1)
        (vehicle-side ?p)
        (edge ?e ?h1 ?h2)
        
        (not (enemy-occupied ?h1))
        (not (enemy-occupied ?h2))
        
        (or (not (slope-bottom ?h1)) (road-hex ?h1))
        (or (not (slope-bottom ?h2)) (road-hex ?h2))
        
        (not (snowstorm))
        (not (frost))
        (not (snow))
        
        (not (pontoon-forbidden))
        (not (fire-pontoon-forbidden ?h1))
        (not (fire-pontoon-forbidden ?h2))
        
        (not (road-march ?p))
      )
      :effect (and
        (not (at ?p ?h1))
        (not (vehicle-side ?p))
        (deployed ?p ?e)
        (blocked ?e)               
      )
    )
  ;; 规则：18-vehicles action — ---------- r18.34：收起浮桥车 ---------- / 规则 r18.3.4.1
  (:action restore-pontoon
      :parameters (?p - unit ?e - edge ?h - hex ?h2 - hex)
      :precondition (and
        (phase-command)
        (deployed ?p ?e)
        (edge ?e ?h ?h2)
        
        (not (ezoc__vehicles ?h))
      )
      :effect (and
        (not (deployed ?p ?e))
        (not (blocked ?e))
        (at ?p ?h)
        (vehicle-side ?p)
      )
    )
  ;; 规则：18-vehicles action — ---------- r18.16：撤退时唯一的可用格是己方车辆格 ---------- / 车辆被摧毁（永久），撤退单位/堆叠进等待回复栏（waiting）。
  (:action displace-vehicle-retreat
      :parameters (?u - unit ?v - unit ?h ?to - hex ?s - side)
      :precondition (and
        (retreat-pending ?u)
        (at ?u ?h)
        (adjacent ?h ?to)
        (at ?v ?to)
        (vehicle ?v)
        (side-of ?u ?s)
        (side-of ?v ?s)
        (not (retreat-blocked ?u ?to))
        (forall (?h2 - hex)
          (imply (adjacent ?h ?h2)
                 (or (= ?h2 ?to) (retreat-blocked ?u ?h2))))
      )
      :effect (and
        (vehicle-destroyed ?v)
        (not (at ?v ?to))
        (off-map ?v)
        (eliminated ?u)
        (not (retreat-pending ?u))
        (waiting ?u))
    )
)
