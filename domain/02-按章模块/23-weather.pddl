; ============================================================
; 《拿破仑的孤注一掷》按章模块：weather（从基准 domain.pddl 重新输出）
; ============================================================
(define (domain napoleon-weather)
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
    (arstar-to-melee)
    (bombard-forbidden)
    (charge-plus-1)
    (fortification-forbidden)
    (los-adjacent)
    (pontoon-forbidden)
    (river-frozen)
    (weather ?w - weather-kind)
    (weather-effect ?w - weather-kind ?e - effect-kind)
  )
  (:functions
  )
; ============================================================
; 《拿破仑的孤注一掷》23 天气 —— PDDL 2.2（派生谓词 + 表）
;
; 23 没有原子动作：
;   23.11/23.12 天气掷骰与持续掷骰是随机事件（不是玩家可选动作）；
;   23.13 天气影响是一张表；
;   23.14 夜晚天气与视线、23.15 着火、23.16 雷暴是状态规则。
; 所以 E=T=∅；代码是“天气 -> 效果”的派生，表的内容用静态谓词
; weather-effect 表示（问题文件按 25 页的表填）。
;
; 以及它派生出的效果。
; ============================================================
  (:derived (los-adjacent)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w los-adj))))

  (:derived (bombard-forbidden)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w bombard-forbidden))))

  (:derived (pontoon-forbidden)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w pontoon-forbidden))))

  (:derived (fortification-forbidden)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w fortification-forbidden))))

  (:derived (charge-plus-1)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w charge-plus-1))))

  (:derived (river-frozen)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w river-frozen))))

  (:derived (arstar-to-melee)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w arstar-to-melee))))

; ============================================================
; 表（25 页）的填法：
;   下雪   ：los-adj bombard-forbidden pontoon-forbidden fortification-forbidden
;            charge-plus-1 river-frozen
;   雪暴   ：los-adj bombard-forbidden pontoon-forbidden fortification-forbidden
;            charge-plus-1 river-frozen arstar-to-melee；infantry-factor 0.75、
;            move-factor 2
;   霜冻   ：pontoon-forbidden fortification-forbidden river-frozen
;   下雨   ：los-adj bombard-forbidden；artillery-factor 0.75
;   雷暴   ：los-adj bombard-forbidden charge-plus-1 arstar-to-melee；
;            artillery-factor 0.75、infantry-factor 0.5、move-factor 2
;   泥泞   ：bombard-mod -2；fortification-forbidden；artillery-factor 0.5（相邻）、
;            move-factor 2
;   雾霭   ：los-adj bombard-forbidden
;   夜晚   ：los-adj bombard-forbidden fortification-forbidden
;   炎热   ：bombard-mod -1 charge-plus-1；artillery-factor 0.75
;   沙暴   ：los-adj bombard-forbidden charge-plus-1 arstar-to-melee
;   着火格 ：视线阻挡（不是“相邻”）、bombard-forbidden pontoon-forbidden
;            fortification-forbidden、冲锋禁止、移动 +1、arstar-to-melee
;
; 接口与边界：
;   23.14 夜晚：最后一个白天回合为雷暴或泥泞则夜晚为泥泞，否则良好；
;     夜晚视线降至 1 格——night 天气的 los-adj 已在表里。
;   23.15 着火：单位可移动/撤退/驱逐/道路行军经过着火格，无需停止；
;     指挥范围可延伸经过着火格；下雨与雷暴立刻熄灭——fire 的清除是事件。
;   23.16 雷暴：掷骰后仅持续 1 小时，接下来 2 个回合为下雨加泥泞天气——
;   天气与地形的影响不累计，仅使用其中较差者——修正取最不利值。
; ============================================================
)
