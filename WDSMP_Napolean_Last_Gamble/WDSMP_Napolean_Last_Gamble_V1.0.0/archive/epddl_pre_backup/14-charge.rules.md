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
# 14-charge 多方言规则源

;; 【规则】14-charge 领域声明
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
    (fortified ?h - hex)
    (fortification ?h - hex)
    (fire-charge-forbidden ?h - hex)
    (charged-unit ?u - unit)
    (adjacent ?h1 ?h2 - hex)
    (also-attacked ?h - hex)
    (at ?u - unit ?h - hex)
    (bridge-edge ?h1 ?h2 - hex)
    (castle ?h - hex)
    (cavalry ?u - unit)
    (charge-table ?c - column ?d - roll ?r - result)
    (charged ?h - hex)
    (eliminated ?u - unit)
    (enemy-occupied ?h - hex)
    (light-cavalry ?u - unit)
    (low-morale-unit ?u - unit)
    (moved ?u - unit)
    (mud)
    (night)
    (orchard ?h - hex)
    (phase-charge)
    (reduced ?u - unit)
    (road-cost-doubled ?h - hex)
    (road-march ?u - unit)
    (slope-up ?h1 ?h2 - hex)
    (square-hex ?h - hex)
    (stream-edge ?h1 ?h2 - hex)
    (town ?h - hex)
    (woods ?h - hex)
  )

;; 【规则】14-charge 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:functions
    (mp ?u - unit)
  )

;; 【规则】14-charge action — 表的内容放问题文件，动作只查表与执行结果。 / 规则 r14.2.1.1
;; 【方言】[数值] PDDL2.1
;; 【代码】
(:action charge
    :parameters (?u - unit ?h0 ?h1 - hex ?c - column ?d - roll ?res - result)
    :precondition (and
      (phase-charge)
      (cavalry ?u)
      (at ?u ?h0)
      (adjacent ?h0 ?h1)
      (enemy-occupied ?h1)
      ; 14.1：之前移动阶段未移动、非轻骑兵、非士气低落
      (not (moved ?u))
      (not (light-cavalry ?u))
      (not (low-morale-unit ?u))
      ; 14.1：目标格同时被己方步兵/炮兵常规进攻
      (also-attacked ?h1)
      ; 14.22：不能进入果园、树林、城镇、城堡或工事化阵地
      (not (woods ?h1))
      (not (orchard ?h1))
      (not (town ?h1))
      (not (castle ?h1))
      (not (fortified ?h1))
      (not (fortification ?h1))
      ; 14.22：不能穿过斜坡上坡、浅滩/溪流、跨桥格边
      (not (slope-up ?h0 ?h1))
      (not (stream-edge ?h0 ?h1))
      (not (bridge-edge ?h0 ?h1))
      ; 14.3：泥泞与夜晚不能冲锋
      (not (mud))
      (not (night))
      ; 23.15：着火格禁止冲锋
      (not (fire-charge-forbidden ?h0))
      (not (fire-charge-forbidden ?h1))
      ; 14.22：道路行军状态的骑兵不能冲锋
      (not (road-march ?u))
      ; 14.22：一阶段一格只能被冲锋一次
      (not (charged ?h1))
      ; 14.1：同一骑兵单位同一玩家回合不能既冲锋又常规进攻
      (not (charged-unit ?u))
      (>= (mp ?u) 1)
      ; 14.21：查冲锋战斗表
      (charge-table ?c ?d ?res)
    )
    :effect (and
      (charged ?h1)
      (charged-unit ?u)
      (assign (mp ?u) 0)
      ; 14.23 Ae：冲锋单位被消灭（永久消灭栏）
      (when (= ?res Ae)
        (and (eliminated ?u) (not (at ?u ?h0))))
      ; 14.23 Pr：撤至起始格、减损 1–2 个单位、目标道路外消耗加倍、步兵方阵
      (when (= ?res Pr)
        (and (reduced ?u) (square-hex ?h1) (road-cost-doubled ?h1)))
      ; 14.23 OR（突破）：骑兵进入敌方所在格，控制区延伸，撤退路径被切断
      (when (= ?res OR)
        (and (not (at ?u ?h0)) (at ?u ?h1))))
  )

;; 【规则】14.2 冲锋掷骰——先用 D6 得到 roll，再查冲锋表执行结果
;; 【方言】[随机] PPDDL
;; 【代码】
(:predicates
    (charge-roll ?u - unit ?d - roll)
  )

(:action roll-charge
    :parameters (?u - unit ?h0 ?h1 - hex ?c - column)
    :precondition (and
      (phase-charge)
      (cavalry ?u)
      (at ?u ?h0)
      (adjacent ?h0 ?h1)
      (enemy-occupied ?h1)
      (not (moved ?u))
      (not (light-cavalry ?u))
      (not (low-morale-unit ?u))
      (also-attacked ?h1)
      (not (woods ?h1))
      (not (orchard ?h1))
      (not (town ?h1))
      (not (castle ?h1))
      (not (fortified ?h1))
      (not (fortification ?h1))
      (not (slope-up ?h0 ?h1))
      (not (stream-edge ?h0 ?h1))
      (not (bridge-edge ?h0 ?h1))
      (not (mud))
      (not (night))
      (not (fire-charge-forbidden ?h0))
      (not (fire-charge-forbidden ?h1))
      (not (road-march ?u))
      (not (charged ?h1))
      (not (charged-unit ?u))
      (>= (mp ?u) 1)
      (not (exists (?old - roll) (charge-roll ?u ?old)))
    )
    :effect (probabilistic
      (/ 1 6) (charge-roll ?u r1)
      (/ 1 6) (charge-roll ?u r2)
      (/ 1 6) (charge-roll ?u r3)
      (/ 1 6) (charge-roll ?u r4)
      (/ 1 6) (charge-roll ?u r5)
      (/ 1 6) (charge-roll ?u r6)
    )
  )

;; 【规则】14.2.1 冲锋战斗表结算（alternative：消费掷骰结果）
;; 【方言】[随机] PPDDL
;; 【代码】
(:action charge
    :parameters (?u - unit ?h0 ?h1 - hex ?c - column ?d - roll ?res - result)
    :precondition (and
      (phase-charge)
      (cavalry ?u)
      (at ?u ?h0)
      (adjacent ?h0 ?h1)
      (enemy-occupied ?h1)
      (not (moved ?u))
      (not (light-cavalry ?u))
      (not (low-morale-unit ?u))
      (also-attacked ?h1)
      (not (woods ?h1))
      (not (orchard ?h1))
      (not (town ?h1))
      (not (castle ?h1))
      (not (fortified ?h1))
      (not (fortification ?h1))
      (not (slope-up ?h0 ?h1))
      (not (stream-edge ?h0 ?h1))
      (not (bridge-edge ?h0 ?h1))
      (not (mud))
      (not (night))
      (not (fire-charge-forbidden ?h0))
      (not (fire-charge-forbidden ?h1))
      (not (road-march ?u))
      (not (charged ?h1))
      (not (charged-unit ?u))
      (>= (mp ?u) 1)
      (charge-roll ?u ?d)
      (charge-table ?c ?d ?res)
    )
    :effect (and
      (charged ?h1)
      (charged-unit ?u)
      (assign (mp ?u) 0)
      (not (charge-roll ?u ?d))
      (when (= ?res Ae)
        (and (eliminated ?u) (not (at ?u ?h0))))
      (when (= ?res Pr)
        (and (reduced ?u) (square-hex ?h1) (road-cost-doubled ?h1)))
      (when (= ?res OR)
        (and (not (at ?u ?h0)) (at ?u ?h1))))
  )
