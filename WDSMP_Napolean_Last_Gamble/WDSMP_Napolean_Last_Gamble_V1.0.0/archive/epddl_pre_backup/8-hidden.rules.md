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
# 8-hidden 多方言规则源

;; 【规则】8-hidden 领域声明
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
    (adjacent ?h1 ?h2 - hex)
    (at ?u - unit ?h - hex)
    (between ?h1 ?hm ?h2 - hex)
    (blocked-edge ?h1 ?h2 - hex)
    (enemy ?s1 ?s2 - side)
    (hidden ?u - unit)
    (fire-los-blocked ?h1 - hex ?h2 - hex)
    (light-cavalry ?u - unit)
    (ezoc ?s - side ?h - hex)
    (advance-pending ?u - unit)
    (retreat-pending ?u - unit)
    (expelled ?u - unit)
    (phase-move)
    (vedette ?u - unit)
    (line ?h1 ?h2 - hex)
    (los ?h1 ?h2 - hex)
    (los-adjacent)
    (obstacle-hex ?h - hex)
    (occupied ?h - hex)
    (phase-combat-end)
    (phase-combat-start)
    (revealed ?u - unit)
    (side-of ?u - unit ?s - side)
    (visible ?u - unit)
  )

;; 【规则】8-hidden 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:functions
  )

;; 【规则】8-hidden derived — 视线的几何部分（3 格直线、障碍格、障碍格边、单位阻挡）由问题文件预计算 / 成 line/between/obstacle/blocked-edge 等静态谓词，PDDL 不表达几何。
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (occupied ?h - hex)
    (exists (?u - unit) (at ?u ?h)))

;; 【规则】8-hidden derived — 8.41–8.43：视线
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (los ?h1 ?h2 - hex)
    (or
      ; 相邻的单位始终彼此拥有视线（8.41 例外）
      (adjacent ?h1 ?h2)
      (and
        (line ?h1 ?h2)
        ; 中间格不能是障碍格
        (not (exists (?hm - hex)
               (and (between ?h1 ?hm ?h2) (obstacle-hex ?hm))))
        ; 中间格不能有单位（8.41：某一方单位所在格阻挡）
        (not (exists (?hm - hex)
               (and (between ?h1 ?hm ?h2) (occupied ?hm))))
        ; 障碍格边（山坡、山脊，已扣除 8.43 的例外）
        (not (blocked-edge ?h1 ?h2))
        ; 23.13/23.15：天气把视线降到相邻格；着火格阻挡视线
        (not (los-adjacent))
        (not (fire-los-blocked ?h1 ?h2)))))

;; 【规则】8-hidden derived — 某单位在敌方视线中（山顶单向视线另见 13.34，此处按对称处理）
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (visible ?u - unit)
    (exists (?h - hex ?v - unit ?s - side ?s2 - side ?h2 - hex)
      (and
        (at ?u ?h)
        (side-of ?u ?s)
        (at ?v ?h2)
        (side-of ?v ?s2)
        (enemy ?s ?s2)
        (los ?h ?h2))))

;; 【规则】8-hidden event — 8.3：战斗阶段开始时的视线步骤，处于敌方视线中的隐藏单位展示
;; 【方言】[连续] PDDL+
;; 【代码】
(:event reveal-in-los
    :parameters (?u - unit ?s - side ?h - hex)
    :precondition (and
      (hidden ?u)
      (side-of ?u ?s)
      (at ?u ?h)
      (phase-combat-start)
      (or (visible ?u) (ezoc ?s ?h))
    )
    :effect (and
      (not (hidden ?u))
      (revealed ?u)
    )
  )

;; 【规则】8-hidden event — 8.3：驱逐（9.0）时，仅展示相关单位
;; 【方言】[连续] PDDL+
;; 【代码】
(:event reveal-expelled
    :parameters (?u - unit)
    :precondition (and (hidden ?u) (expelled ?u) (phase-move))
    :effect (and (not (hidden ?u)) (revealed ?u))
  )

;; 【规则】8-hidden event — 8.3：撤退或战后推进到敌方控制区时，仅展示双方的相邻单位
;; 【方言】[连续] PDDL+
;; 【代码】
(:event reveal-retreat-advance
    :parameters (?u - unit ?s - side ?h - hex)
    :precondition (and
      (hidden ?u) (at ?u ?h) (side-of ?u ?s)
      (or (retreat-pending ?u) (advance-pending ?u))
      (ezoc ?s ?h) (phase-move)
    )
    :effect (and (not (hidden ?u)) (revealed ?u))
  )

;; 【规则】8-hidden event — 8.3：移动阶段进入敌方控制区时，先展示该格内己方轻骑兵/侦骑（侦察表部分为概率数据）
;; 【方言】[连续] PDDL+
;; 【代码】
(:event reveal-recon
    :parameters (?u - unit ?s - side ?h - hex)
    :precondition (and
      (hidden ?u) (at ?u ?h) (side-of ?u ?s)
      (phase-move) (ezoc ?s ?h)
      (or (light-cavalry ?u) (vedette ?u))
    )
    :effect (and (not (hidden ?u)) (revealed ?u))
  )

;; 【规则】8-hidden event — 8.5：战斗阶段结束时，不在视线中的单位重新隐藏
;; 【方言】[连续] PDDL+
;; 【代码】
(:event rehide
    :parameters (?u - unit)
    :precondition (and
      (revealed ?u)
      (phase-combat-end)
      (not (visible ?u))
    )
    :effect (and
      (not (revealed ?u))
      (hidden ?u)
    )
  )
