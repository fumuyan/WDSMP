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
# _shared 多方言共享常量

;; 【规则】0.0 共享常量：骰面、结果、天气效果种类、卡牌类型（声明层归 [经典]/[数值]；[随机] PPDDL 块同样引用这些常量，生成器合并共享层时一并带入）
;; 【方言】[经典] PDDL1.2/ADL；[数值] PDDL2.1
;; 【代码】
;; 规则主干：共享常量：骰面、roll、结果、天气效果种类与卡牌类型。
(:constants
    d1 d2 d3 d4 d5 d6 - die-face
    r1 r2 r3 r4 r5 r6 - roll
    ; 结果常量：R1/R2 对应表面上的 1R/2R，ArStar/DrStar 对应 Ar*/Dr*
    ; （PDDL 的对象名不能以数字开头、不能带 *，故用内部名）
    Ae Ar Ar2 Ar3 Dr Dr2 Dr3 Dr4 De Ex Sk R1 S R2 Pr Pr1 Pr2 OR ArStar DrStar - result
    los-adj bombard-forbidden pontoon-forbidden fortification-forbidden
    charge-plus-1 river-frozen arstar-to-melee - effect-kind
    move-double infantry-factor-low artillery-factor-low
    artillery-factor-adjacent-low bombard-mod-2 bombard-mod-1
    extinguishes-fire - effect-kind
    ; 24.1 的卡牌类型；将领卡在卡 07 的域里记作 leader-card
    mode tactical game arrival march leader-card - card-type
  )

;; 【规则】0.1 骰面与 roll 的对照
;; 【方言】[经典] PDDL1.2/ADL；[数值] PDDL2.1
;; 【代码】
;; 规则主干：共享谓词：骰面与 roll 的对照 roll-face。
(:predicates
    (roll-face ?r - roll ?d - die-face)
  )
