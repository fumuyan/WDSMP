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
# 12-combat-result 多方言规则源

;; 【规则】12-combat-result 领域声明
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
    (artillery ?u - unit)
    (formation-of ?u - unit ?f - formation)
    (guard-infantry ?u - unit)
    (guard-morale-exempt ?f - formation)
    (guard-morale-pending ?f - formation)
    (low-morale-unit ?u - unit)
    (can-advance ?u - unit)
    (adjacent ?h1 ?h2 - hex)
    (advance-pending ?a - unit)
    (at ?u - unit ?h - hex)
    (blocked-by-units ?u - unit)
    (blocked-edge ?h1 ?h2 - hex)
    (castle ?h - hex)
    (crt ?c - column ?r - roll ?res - result)
    (eliminated ?u - unit)
    (empty ?h - hex)
    (enemy ?s1 ?s2 - side)
    (enemy-occupied ?h - hex)
    (engaged ?a - unit ?d - unit)
    (ezoc-nonvedette ?s - side ?h - hex)
    (fortified ?h - hex)
    (frozen-edge ?h1 ?h2 - hex)
    (melee ?ra - roll ?rd - roll ?res - result)
    (melee-done ?a - unit ?d - unit)
    (melee-pending ?a - unit ?d - unit)
    (reduced ?u - unit)
    (resolved ?a - unit ?d - unit)
    (retreat-blocked ?u - unit ?to - hex)
    (retreat-pending ?d - unit)
    (river-edge ?h1 ?h2 - hex)
    (side-of ?u - unit ?s - side)
    (surrounded ?u - unit)
    (vedette ?u - unit)
    (waiting ?u - unit)
  )

;; 【规则】12-combat-result 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:functions
    (retreat-distance ?u - unit)
  )

;; 【规则】12-combat-result action — 结构与接口，不手写 36 支。 / 规则 r12.1.1
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:action apply-result
    :parameters (?a - unit ?d - unit ?c - column ?r - roll ?res - result ?ha ?hd - hex)
    :precondition (and
      (engaged ?a ?d)
      (resolved ?a ?d)
      (at ?a ?ha)
      (at ?d ?hd)
      (crt ?c ?r ?res)
    )
    :effect (and
      (when (= ?res Ae) (and (eliminated ?a) (not (engaged ?a ?d))))
      (when (= ?res Ar)  (and (retreat-pending ?a) (assign (retreat-distance ?a) 1)))
      (when (= ?res Ar2) (and (retreat-pending ?a) (assign (retreat-distance ?a) 2)))
      (when (= ?res Ar3) (and (retreat-pending ?a) (assign (retreat-distance ?a) 3)))
      (when (= ?res Dr)  (and (retreat-pending ?d) (assign (retreat-distance ?d) 1)))
      (when (= ?res Dr2) (and (retreat-pending ?d) (assign (retreat-distance ?d) 2)))
      (when (= ?res Dr3) (and (retreat-pending ?d) (assign (retreat-distance ?d) 3)))
      (when (= ?res Dr4) (and (retreat-pending ?d) (assign (retreat-distance ?d) 4)))
      (when (= ?res De) (and (eliminated ?d) (not (engaged ?a ?d))))
      (when (= ?res Sk) (melee-pending ?a ?d))
      ; Ex 是“较弱方全灭、较强方损失至少一半”，此处从简为双方结算，
      ; 具体损失在 12.1 的交换说明里按未修正战斗力计算。
      (when (= ?res Ex) (and (eliminated ?a) (eliminated ?d) (not (engaged ?a ?d))))
      ; 16.24：与参战战斗单位同格的侦骑承受同一堆叠结果
      (when (or (= ?res Ae) (= ?res Ex))
        (forall (?v - vedette)
          (when (and (at ?v ?ha)
                     (exists (?s - side)
                       (and (side-of ?a ?s) (side-of ?v ?s))))
            (eliminated ?v))))
      (when (or (= ?res De) (= ?res Ex))
        (forall (?v - vedette)
          (when (and (at ?v ?hd)
                     (exists (?s - side)
                       (and (side-of ?d ?s) (side-of ?v ?s))))
            (eliminated ?v))))
      (when (or (= ?res Ar) (= ?res Ar2) (= ?res Ar3))
        (forall (?v - vedette)
          (when (and (at ?v ?ha)
                     (exists (?s - side)
                       (and (side-of ?a ?s) (side-of ?v ?s))))
            (retreat-pending ?v))))
      (when (= ?res Ar)
        (forall (?v - vedette)
          (when (and (at ?v ?ha)
                     (exists (?s - side)
                       (and (side-of ?a ?s) (side-of ?v ?s))))
            (assign (retreat-distance ?v) 1))))
      (when (= ?res Ar2)
        (forall (?v - vedette)
          (when (and (at ?v ?ha)
                     (exists (?s - side)
                       (and (side-of ?a ?s) (side-of ?v ?s))))
            (assign (retreat-distance ?v) 2))))
      (when (= ?res Ar3)
        (forall (?v - vedette)
          (when (and (at ?v ?ha)
                     (exists (?s - side)
                       (and (side-of ?a ?s) (side-of ?v ?s))))
            (assign (retreat-distance ?v) 3))))
      (when (or (= ?res Dr) (= ?res Dr2) (= ?res Dr3) (= ?res Dr4))
        (forall (?v - vedette)
          (when (and (at ?v ?hd)
                     (exists (?s - side)
                       (and (side-of ?d ?s) (side-of ?v ?s))))
            (retreat-pending ?v))))
      (when (= ?res Dr)
        (forall (?v - vedette)
          (when (and (at ?v ?hd)
                     (exists (?s - side)
                       (and (side-of ?d ?s) (side-of ?v ?s))))
            (assign (retreat-distance ?v) 1))))
      (when (= ?res Dr2)
        (forall (?v - vedette)
          (when (and (at ?v ?hd)
                     (exists (?s - side)
                       (and (side-of ?d ?s) (side-of ?v ?s))))
            (assign (retreat-distance ?v) 2))))
      (when (= ?res Dr3)
        (forall (?v - vedette)
          (when (and (at ?v ?hd)
                     (exists (?s - side)
                       (and (side-of ?d ?s) (side-of ?v ?s))))
            (assign (retreat-distance ?v) 3))))
      (when (= ?res Dr4)
        (forall (?v - vedette)
          (when (and (at ?v ?hd)
                     (exists (?s - side)
                       (and (side-of ?d ?s) (side-of ?v ?s))))
            (assign (retreat-distance ?v) 4))))
      ; 11.3：近卫步兵参与进攻且结果 Ae/Ar/Ex -> 其编制进入士气惩罚待结算
      (when (and (guard-infantry ?a)
                 (or (= ?res Ae) (= ?res Ar) (= ?res Ex)))
        (forall (?f - formation)
          (when (and (formation-of ?a ?f) (not (guard-morale-exempt ?f)))
            (guard-morale-pending ?f))))
    )
  )

;; 【规则】12-combat-result action — 再查近战表。这里用 melee 表 + 概率效果；36 支由表生成。 / 规则 r12.2.1
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
(:action resolve-melee
    :parameters (?a - unit ?d - unit ?ra ?rd - roll ?res - result)
    :precondition (and
      (melee-pending ?a ?d)
      (not (melee-done ?a ?d))
      (melee ?ra ?rd ?res)
    )
    :effect (and
      (not (melee-pending ?a ?d))
      ; 概率部分由 melee 表生成：Pr(ra,rd)=1/36，结果为 (melee ra rd res)
      ; 此处只写结构；生成时把 36 支 (and (roll-ra ra) (roll-rd rd)) 展开。
      (melee-done ?a ?d)
    )
  )

;; 【规则】12-combat-result derived — 故派生只排除“非侦骑”的敌方控制区（ezoc-nonvedette）。 / 12.34：一个相邻格都进不去 = 包围（surrounded），按掷骰处置，见 retreat-no-path。
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (ezoc-nonvedette ?s - side ?h - hex)
    (exists (?s2 - side ?u - zoc-unit ?h1 - hex)
      (and
        (enemy ?s ?s2)
        (at ?u ?h1)
        (side-of ?u ?s2)
        (not (vedette ?u))
        (adjacent ?h1 ?h)
        ; 与 zoc 同构：不能跨过未冻结的河流格边，不能进入工事化阵地与城堡
        (not (and (river-edge ?h1 ?h) (not (frozen-edge ?h1 ?h))))
        (not (fortified ?h))
        (not (castle ?h)))))

;; 【规则】12-combat-result derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (retreat-blocked ?u - unit ?to - hex)
    (exists (?h - hex ?s - side)
      (and
        (at ?u ?h)
        (side-of ?u ?s)
        (or (enemy-occupied ?to)
            (ezoc-nonvedette ?s ?to)
            (blocked-edge ?h ?to)))))

;; 【规则】12-combat-result derived — 包围（术语表 p28）：所有相邻格 = 敌方单位、敌方控制区或禁入格边
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (surrounded ?u - unit)
    (exists (?h - hex ?s - side)
      (and
        (at ?u ?h)
        (side-of ?u ?s)
        (forall (?h2 - hex)
          (imply (adjacent ?h ?h2)
                 (or (enemy-occupied ?h2)
                     (ezoc-nonvedette ?s ?h2)
                     (blocked-edge ?h ?h2)))))))

;; 【规则】12-combat-result derived — 12.34：只被“敌方单位/禁入格边”封死（区分于“只被控制区/地图边缘挡住”）
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (blocked-by-units ?u - unit)
    (exists (?h - hex)
      (and
        (at ?u ?h)
        (forall (?h2 - hex)
          (imply (adjacent ?h ?h2)
                 (or (enemy-occupied ?h2) (blocked-edge ?h ?h2)))))))

;; 【规则】12-combat-result action — 12.34：无路可退按掷骰处置，见 retreat-no-path；12.35/12.36 为接口。 / 规则 r12.3.1.1
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:action retreat
    :parameters (?u - unit ?h ?to - hex)
    :precondition (and
      (retreat-pending ?u)
      (at ?u ?h)
      (adjacent ?h ?to)
      (not (retreat-blocked ?u ?to))      ; 12.31（12.32 侦骑例外未展开）
    )
    :effect (and
      (not (at ?u ?h))
      (at ?u ?to)
      (decrease (retreat-distance ?u) 1)
      (when (= (retreat-distance ?u) 1)   ; 最后一步完成
            (and (not (retreat-pending ?u)))))
  )

;; 【规则】12-combat-result action — “部分路径被挡”的 12.34 判定需要路径搜索，仍按接口外置。 / 规则 r12.3.4.1
;; 【方言】[随机] PPDDL
;; 【代码】
(:action retreat-no-path
    :parameters (?u - unit ?h - hex)
    :precondition (and
      (retreat-pending ?u)
      (at ?u ?h)
      (surrounded ?u)
    )
    :effect (and
      (not (retreat-pending ?u))
      (when (reduced ?u) (eliminated ?u))
      (when (and (not (reduced ?u)) (not (blocked-by-units ?u)))
            (waiting ?u))
      (when (and (not (reduced ?u)) (blocked-by-units ?u))
            (probabilistic
              (/ 1 2) (waiting ?u)
              (/ 1 2) (eliminated ?u))))
  )

;; 【规则】12-combat-result action — 士气低落、脱离指挥不能推进；不能超过堆叠；骑兵突破后推进等。 / 规则 r12.4.1
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
(:action advance
    :parameters (?a - unit ?h ?to - hex)
    :precondition (and
      (advance-pending ?a)
      (can-advance ?a)
      (not (low-morale-unit ?a))
      (not (artillery ?a))
      (at ?a ?h)
      (adjacent ?h ?to)
      (empty ?to)
    )
    :effect (and
      (not (at ?a ?h))
      (at ?a ?to)
      (not (advance-pending ?a))
    )
  )
