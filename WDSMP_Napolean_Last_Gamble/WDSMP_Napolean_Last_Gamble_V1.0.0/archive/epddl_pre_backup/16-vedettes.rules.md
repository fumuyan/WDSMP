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
# 16-vedettes 多方言规则源

;; 【规则】16-vedettes 领域声明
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
    (ezoc__vedettes ?h - hex)
    (full-strength ?u - unit)
    (in-pool ?u - unit)
    (light-cavalry ?u - unit)
    (mixed-vedette ?c - unit)
    (parent ?v - unit ?c - unit)
    (phase-move)
    (phase-reorg)
    (reduced ?u - unit)
    (vedette ?u - unit)
  )

;; 【规则】16-vedettes 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:functions
    (mp ?u - unit)
  )

;; 【规则】16-vedettes action — 守卫单位在池中，创建时把其所属侦骑从池中放到地图，再集结时相反。 / 规则 r16.1.1.1
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:action create-vedettes
    :parameters (?c - unit ?h - hex)
    :precondition (and
      (phase-reorg)
      (light-cavalry ?c)
      (not (mixed-vedette ?c))
      (full-strength ?c)
      (not (reduced ?c))
      (at ?c ?h)
    )
    :effect (and
      ; 轻骑兵单位移出地图，放入完整战斗力放置栏
      (not (at ?c ?h))
      (in-pool ?c)
      ; 其所属侦骑从池中放到原位置（数量 = 侦骑值）
      (forall (?v - unit)
        (when (and (vedette ?v) (parent ?v ?c) (in-pool ?v))
          (and (not (in-pool ?v)) (at ?v ?h))))
    )
  )

;; 【规则】16-vedettes action — 移动点数继续移动；不在敌方控制区；任一侦骑接受指挥则母单位接受指挥。 / 规则 r16.1.2.1
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:action reassemble
    :parameters (?c - unit ?h - hex ?v0 - vedette)
    :precondition (and
      (phase-move)
      (not (mixed-vedette ?c))
      (in-pool ?c)
      (at ?v0 ?h)
      (vedette ?v0)
      (parent ?v0 ?c)
      (>= (mp ?v0) 1)                     ; 整堆 +1 MP
      (not (ezoc__vedettes ?h))           ; 不能在敌方控制区中
      ; 同一母单位仍在地图上的侦骑必须都在这一格，才构成“整堆”
      (forall (?v - unit)
        (imply (and (vedette ?v) (parent ?v ?c) (not (in-pool ?v)))
               (at ?v ?h)))
    )
    :effect (and
      (not (in-pool ?c))
      (at ?c ?h)
      ; 母单位继承侦骑堆叠的剩余移动点数（整堆共花 1 MP）
      (assign (mp ?c) (- (mp ?v0) 1))
      ; 侦骑移出地图、回到池中
      (forall (?v - unit)
        (when (and (vedette ?v) (parent ?v ?c) (at ?v ?h))
          (and (not (at ?v ?h)) (in-pool ?v))))
      ; 任一侦骑接受指挥，则再集结后的轻骑兵接受指挥
      (when (exists (?v - unit)
              (and (vedette ?v) (parent ?v ?c) (accepted ?v)))
            (accepted ?c))
    )
  )

;; 【规则】16-vedettes action — 混合类型单位是“完整面/减损面”双面单位：完整面阶段有侦骑值； / 在重组环节把完整面翻到减损面，并把相应数量侦骑放到原格。
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:action create-mixed-vedettes
    :parameters (?c - unit ?h - hex)
    :precondition (and
      (phase-reorg)
      (mixed-vedette ?c)
      (full-strength ?c)
      (not (reduced ?c))
      (at ?c ?h)
    )
    :effect (and
      (not (full-strength ?c))
      (reduced ?c)
      (forall (?v - unit)
        (when (and (vedette ?v) (parent ?v ?c) (in-pool ?v))
          (and (not (in-pool ?v)) (at ?v ?h))))
    )
  )

;; 【规则】16-vedettes action — 移动阶段中，与相应数量侦骑堆叠在同一格且不在敌方控制区时，翻回 / 完整面，并把侦骑移出地图。
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:action reassemble-mixed-vedettes
    :parameters (?c - unit ?h - hex ?v0 - vedette)
    :precondition (and
      (phase-move)
      (mixed-vedette ?c)
      (reduced ?c)
      (at ?c ?h)
      (at ?v0 ?h)
      (vedette ?v0)
      (parent ?v0 ?c)
      (not (ezoc__vedettes ?h))
      ; 仍在地图上的同母侦骑必须全部位于该格
      (forall (?v - unit)
        (imply (and (vedette ?v) (parent ?v ?c) (not (in-pool ?v)))
               (at ?v ?h)))
    )
    :effect (and
      (not (reduced ?c))
      (full-strength ?c)
      (forall (?v - unit)
        (when (and (vedette ?v) (parent ?v ?c) (at ?v ?h))
          (and (not (at ?v ?h)) (in-pool ?v))))
      (when (exists (?v - unit)
              (and (vedette ?v) (parent ?v ?c) (accepted ?v)))
            (accepted ?c))
    )
  )
