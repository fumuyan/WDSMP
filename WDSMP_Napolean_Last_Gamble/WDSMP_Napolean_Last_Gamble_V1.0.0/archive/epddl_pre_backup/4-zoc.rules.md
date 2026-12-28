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
# 4-zoc 多方言规则源

;; 【规则】4-zoc 领域声明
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
    (leader-blocked ?u - unit ?h - hex)
    (must-stop ?u - unit)
    (vehicle-blocked ?u - unit ?h - hex)
    (active ?s - side)
    (adjacent ?h1 ?h2 - hex)
    (at ?u - unit ?h - hex)
    (attacked ?u - combat-unit)
    (castle ?h - hex)
    (combat-done)
    (enemy ?s1 ?s2 - side)
    (ezoc ?s - side ?h - hex)
    (fortified ?h - hex)
    (fortification ?h - hex)
    (frozen-edge ?h1 ?h2 - hex)
    (river-edge ?h1 ?h2 - hex)
    (side-of ?u - unit ?s - side)
    (zoc ?s - side ?h - hex)
  )

;; 【规则】4-zoc 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:functions
  )

;; 【规则】4-zoc derived — 4.5：夜晚脱离接触（2.2A1）、将领（5.3）、撤退（12.31）、侦骑（16.25）、 / 补给线（无影响，17.44）、全体撤退（20.51）。
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (zoc ?s - side ?h - hex)
    (exists (?u - zoc-unit ?h1 - hex)
      (and
        (at ?u ?h1)
        (side-of ?u ?s)
        (adjacent ?h1 ?h)
        ; 不能跨过未冻结的河流格边（桥梁、浅滩也不行）
        (not (and (river-edge ?h1 ?h) (not (frozen-edge ?h1 ?h))))
        ; 不能进入工事化阵地与城堡
        (not (fortified ?h))
        (not (fortification ?h))
        (not (castle ?h)))))

;; 【规则】4-zoc derived — 敌方控制区
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (ezoc ?s - side ?h - hex)
    (exists (?s2 - side)
      (and (enemy ?s ?s2) (zoc ?s2 ?h))))

;; 【规则】4-zoc derived — 4.31：进入敌方控制区后必须停止（仅战斗单位/侦骑）
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (must-stop ?u - unit)
    (exists (?s - side ?h - hex)
      (and (at ?u ?h) (side-of ?u ?s) (ezoc ?s ?h)
           (or (exists (?c - combat-unit) (= ?c ?u))
               (exists (?v - vedette) (= ?v ?u))))))

;; 【规则】4-zoc derived — 4.32：车辆不能进入敌方控制区
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (vehicle-blocked ?u - unit ?h - hex)
    (and (exists (?v - vehicle) (= ?v ?u))
         (exists (?s - side) (and (side-of ?u ?s) (ezoc ?s ?h)))))

;; 【规则】4-zoc derived — 4.32：将领不能进入敌方控制区，除非该格有己方战斗单位
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (leader-blocked ?u - unit ?h - hex)
    (and (exists (?l - leader) (= ?l ?u))
         (exists (?s - side)
           (and (side-of ?u ?s) (ezoc ?s ?h)
                (not (exists (?c - combat-unit)
                       (and (at ?c ?h) (side-of ?c ?s))))))))

;; 【规则】4-zoc constraints — 4.4：战斗阶段末，处于敌方控制区的当前玩家战斗单位必须已进攻； / 位于己方控制区中的敌方战斗单位必须已被进攻（例外 10.31 / 10.2）
;; 【方言】[约束] PDDL3
;; 【代码】
(:constraints
    (and
      (always
        (imply (combat-done)
          (forall (?u - combat-unit ?s - side ?h - hex)
            (imply
              (and (at ?u ?h) (side-of ?u ?s) (active ?s) (ezoc ?s ?h)
                   (not (fortification ?h)))
              (attacked ?u)))))
      (always
        (imply (combat-done)
          (forall (?v - combat-unit ?s - side ?h - hex ?s2 - side)
            (imply
              (and (at ?v ?h) (side-of ?v ?s) (active ?s2)
                   (enemy ?s2 ?s) (zoc ?s2 ?h))
              (attacked ?v)))))))
