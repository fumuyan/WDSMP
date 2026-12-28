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
# 3-stacking 多方言规则源

;; 【规则】3-stacking 领域声明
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
    (has-officer ?h - hex)
    (in ?u - unit ?h - hex)
    (no-vehicle-stack ?h - hex)
    (phase-end)
    (pontoon ?u - unit)
    (road-march ?u - unit)
    (same-division-hex ?h - hex)
    (same-division-unit ?u1 ?u2 - combat-unit)
    (stack-legal ?h - hex)
    (train ?u - unit)
  )

;; 【规则】3-stacking 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:functions
    (infantry-count ?h - hex)
    (stack-count ?h - hex)
    (vedette-count ?h - hex)
  )

;; 【规则】3-stacking derived — 3.1 的代价、3.3 的道路行军/浮桥限制是对 7 移动与 18 移开动作的 / 接口，写在文件末尾的注释里，不在本域新增动作。
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (same-division-hex ?h - hex)
    (forall (?u1 ?u2 - combat-unit)
      (or (not (and (in ?u1 ?h) (in ?u2 ?h)))
          (same-division-unit ?u1 ?u2))))

;; 【规则】3-stacking derived — 3.3：浮桥与辎重车不能与任何类型的单位堆叠（含其他车辆）
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (no-vehicle-stack ?h - hex)
    (not (exists (?u ?v - unit)
           (and (in ?u ?h) (in ?v ?h) (not (= ?u ?v))
                (or (pontoon ?u) (train ?u) (pontoon ?v) (train ?v))))))

;; 【规则】3-stacking derived — 3.21 / 3.22 / 3.23 / 3.24 的合取
;; 【方言】[派生] PDDL2.2；[数值] PDDL2.1
;; 【代码】
(:derived (stack-legal ?h - hex)
    (and
      (no-vehicle-stack ?h)
      ; 总数：基本 2；同师无将 3；有军官 5
      (or (<= (stack-count ?h) 2)
          (and (same-division-hex ?h) (<= (stack-count ?h) 3))
          (and (has-officer ?h) (<= (stack-count ?h) 5)))
      ; 步兵：有军官时最多 2，整堆同师则 3
      (or (not (has-officer ?h))
          (and (same-division-hex ?h) (<= (infantry-count ?h) 3))
          (and (not (same-division-hex ?h)) (<= (infantry-count ?h) 2)))
      ; 3.24：额外侦骑最多 3
      (<= (vedette-count ?h) 3)))

;; 【规则】3-stacking constraints — 3.1：仅在一个阶段结束时检查堆叠上限
;; 【方言】[约束] PDDL3
;; 【代码】
(:constraints
    (and
      (always
        (imply (phase-end)
               (forall (?h - hex) (stack-legal ?h))))))
