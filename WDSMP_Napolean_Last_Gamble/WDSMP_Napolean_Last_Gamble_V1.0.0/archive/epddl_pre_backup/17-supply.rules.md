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
# 17-supply 多方言规则源

;; 【规则】17-supply 领域声明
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
    (active ?s - side)
    (at ?u - unit ?h - hex)
    (auto-supply ?u - unit)
    (enemy-blocked ?s - side ?h - hex)
    (formation-of ?u - unit ?f - formation)
    (in-supply ?u - unit ?s - side)
    (in-supply-normal ?u - unit ?s - side)
    (on-path ?p - path ?h - hex)
    (out-of-supply ?u - unit)
    (path-clear ?s - side ?p - path)
    (path-from ?p - path ?h - hex)
    (path-terrain-ok ?p - path)
    (path-to-source ?p - path ?s - source)
    (path-to-train ?p - path ?t - train)
    (side-of ?u - unit ?s - side)
    (source-of ?s - source ?side - side)
    (phase-supply-check)
    (supply-resolved ?s - side)
    (train-formation ?t - train ?f - formation)
    (train-of ?t - train ?side - side)
    (train-serves ?t - train ?u - unit)
    (train-supplies ?t - train ?u - unit)
  )

;; 【规则】17-supply 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:functions
    (path-length ?p - path)
  )

;; 【规则】17-supply derived — path-to-source/path-to-train），本域只做“路径是否被敌人阻断”与“是否在补给”。 / 17.44：敌方控制区不阻断补给，故不写 EZOC 条件。
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (enemy-blocked ?s - side ?h - hex)
    ; 17.44：只有敌方战斗单位和侦骑阻断补给线；车辆、辎重车不阻断
    (exists (?u - zoc-unit)
      (and (at ?u ?h) (not (side-of ?u ?s)))))

;; 【规则】17-supply derived — 路径上没有敌方战斗单位/侦骑
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (path-clear ?s - side ?p - path)
    (not (exists (?h - hex)
           (and (on-path ?p ?h) (enemy-blocked ?s ?h)))))

;; 【规则】17-supply derived — 18.21/17.41：某辆辎重车只补给本编制全部单位，以及另一编制的一个堆叠； / “另一个编制的一个堆叠”由问题数据 train-serves 指认，域内不聚合计数。
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (train-supplies ?t - train ?u - unit)
    (or
      (exists (?f - formation)
        (and (formation-of ?u ?f) (train-formation ?t ?f)))
      (train-serves ?t ?u)))

;; 【规则】17-supply derived — 17.1 的正常补给判定：不含 auto-supply（17.3），供补给环节使用
;; 【方言】[派生] PDDL2.2；[数值] PDDL2.1
;; 【代码】
(:derived (in-supply-normal ?u - unit ?s - side)
    (exists (?h - hex ?p - path ?src - source ?tr - train)
      (and
        (at ?u ?h)
        (side-of ?u ?s)
        (path-from ?p ?h)
        (<= (path-length ?p) 14)   ; 17.41：不超过 14 格
        (path-terrain-ok ?p)       ; 17.42：地形条件（已预计算）
        (path-clear ?s ?p)         ; 17.44：无敌人阻断
        (or
          (and (path-to-source ?p ?src) (source-of ?src ?s))
          (and (path-to-train ?p ?tr) (train-of ?tr ?s)
               (train-supplies ?tr ?u))))))

;; 【规则】17-supply derived — 17.3：自动补给期间，单位在补给判定之外视为有补给
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (in-supply ?u - unit ?s - side)
    (or
      (auto-supply ?u)
      (in-supply-normal ?u ?s)))

;; 【规则】17-supply action — 当前玩家在补给环节逐单位判定；断补标记一直保持到下一个天气/回复回合。 / phase-supply-check 由控制层在天气/回复回合的补给环节置真。
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
(:action resolve-supply
    :parameters (?s - side)
    :precondition (and
      (phase-supply-check)
      (active ?s)
      (not (supply-resolved ?s))
    )
    :effect (and
      (forall (?u - combat-unit)
        (when (and (side-of ?u ?s) (in-supply-normal ?u ?s))
          (not (out-of-supply ?u))))
      (forall (?u - combat-unit)
        (when (and (side-of ?u ?s) (not (in-supply-normal ?u ?s)))
          (out-of-supply ?u)))
      (supply-resolved ?s)
    )
  )

;; 【规则】17-supply action — 本回合先按 in-supply-normal 结算 out-of-supply，再清除 auto-supply： / 自动补给的单位到下一个天气/回复回合按正常补给线判定（17.3）。
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
(:action expire-auto-supply
    :parameters (?s - side)
    :precondition (supply-resolved ?s)
    :effect (and
      (forall (?u - unit)
        (when (and (auto-supply ?u) (side-of ?u ?s))
          (not (auto-supply ?u))))
      (not (supply-resolved ?s))
    )
  )

;; 【规则】17-supply constraints — 17.41/18.21：每辆辎重车的“另一编制”补给对象只能是同一格、同一编制的一个堆叠； / 本编制单位由 train-formation 供给，不得同时由 train-serves 重复指认。
;; 【方言】[约束] PDDL3
;; 【代码】
(:constraints
    (and
      (always
        (forall (?t - train ?u1 ?u2 - unit ?h1 ?h2 - hex)
          (imply
            (and (train-serves ?t ?u1) (train-serves ?t ?u2)
                 (at ?u1 ?h1) (at ?u2 ?h2))
            (and (= ?h1 ?h2)
                 (exists (?f - formation)
                   (and (formation-of ?u1 ?f) (formation-of ?u2 ?f)))))))
      (always
        (forall (?t - train ?u - unit ?f - formation)
          (not (and (train-serves ?t ?u) (formation-of ?u ?f)
                    (train-formation ?t ?f))))))
  )
