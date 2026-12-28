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
# 23-weather 多方言规则源

;; 【规则】23-weather 领域声明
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
(:constants
    los-adj bombard-forbidden pontoon-forbidden fortification-forbidden
    charge-plus-1 river-frozen arstar-to-melee
    move-double infantry-factor-low artillery-factor-low
    artillery-factor-adjacent-low bombard-mod-2 bombard-mod-1
    extinguishes-fire - effect-kind
  )
(:predicates
    (arstar-to-melee)
    (artillery-factor-adjacent-low)
    (artillery-factor-low)
    (bombard-forbidden)
    (bombard-mod-1)
    (bombard-mod-2)
    (between ?h1 ?hm ?h2 - hex)
    (charge-plus-1)
    (fire ?h - hex)
    (fire-arstar-to-melee ?h - hex)
    (fire-bombard-forbidden ?h - hex)
    (fire-charge-forbidden ?h - hex)
    (fire-fortification-forbidden ?h - hex)
    (fire-los-blocked ?h1 - hex ?h2 - hex)
    (fire-move-plus-1 ?h - hex)
    (fire-pontoon-forbidden ?h - hex)
    (fortification-forbidden)
    (infantry-factor-low)
    (los-adjacent)
    (move-double)
    (pontoon-forbidden)
    (river-frozen)
    (weather-extinguishes-fire)
    (weather ?w - weather-kind)
    (weather-effect ?w - weather-kind ?e - effect-kind)
  )

;; 【规则】23-weather 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:functions
  )

;; 【规则】23-weather derived — 代码是“天气 -> 效果”的派生，表的内容用静态谓词 / weather-effect 表示（问题文件按 25 页的表填）。
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (los-adjacent)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w los-adj))))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (bombard-forbidden)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w bombard-forbidden))))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (pontoon-forbidden)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w pontoon-forbidden))))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (fortification-forbidden)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w fortification-forbidden))))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (charge-plus-1)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w charge-plus-1))))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (river-frozen)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w river-frozen))))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (arstar-to-melee)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w arstar-to-melee))))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (move-double)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w move-double))))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (infantry-factor-low)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w infantry-factor-low))))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (artillery-factor-low)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w artillery-factor-low))))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (artillery-factor-adjacent-low)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w artillery-factor-adjacent-low))))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (bombard-mod-2)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w bombard-mod-2))))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (bombard-mod-1)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w bombard-mod-1))))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (weather-extinguishes-fire)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w extinguishes-fire))))

;; 【规则】23-weather derived — 23.15：着火格逐格的禁止/修正
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (fire-bombard-forbidden ?h - hex) (fire ?h))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (fire-pontoon-forbidden ?h - hex) (fire ?h))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (fire-fortification-forbidden ?h - hex) (fire ?h))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (fire-charge-forbidden ?h - hex) (fire ?h))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (fire-arstar-to-melee ?h - hex) (fire ?h))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (fire-move-plus-1 ?h - hex) (fire ?h))

;; 【规则】23-weather derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (fire-los-blocked ?h1 - hex ?h2 - hex)
    (exists (?h - hex)
      (and (fire ?h) (between ?h1 ?h ?h2))))

;; 【规则】23-weather action — 23.15：下雨/雷暴立刻熄灭火；是否熄灭由天气表的 extinguishes-fire 给出
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
(:action extinguish-fire
    :parameters (?h - hex)
    :precondition (and (fire ?h) (weather-extinguishes-fire))
    :effect (not (fire ?h))
  )
