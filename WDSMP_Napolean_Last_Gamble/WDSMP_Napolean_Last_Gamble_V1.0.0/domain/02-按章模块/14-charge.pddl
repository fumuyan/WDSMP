; ============================================================
; 《拿破仑的孤注一掷》按章模块：charge（从基准 domain.pddl 重新输出）
; ============================================================
(define (domain napoleon-charge)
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
    (low-morale ?u - unit)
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
  (:functions
  )
; ============================================================
; 《拿破仑的孤注一掷》14 骑兵冲锋 —— PDDL 2.1 + PPDDL
;
; 14 只有一条动作型规则：
;   r14.2 骑兵冲锋（a = <charge>，冲锋步骤中移动 + 查冲锋战斗表 + 掷骰）
; 14.1 是前置（哪些骑兵能冲锋、目标格必须同时被己方步兵/炮兵常规进攻）；
; 14.23 是结果（Ae/Pr/OR）；14.24 是后续战斗的接口；14.3 是天气限制。
;
; 冲锋战斗表是数据：静态谓词 (charge-table ?column ?roll ?result)；
; 表的内容放问题文件，动作只查表与执行结果。
; ============================================================
  ; 规则 r14.2.1.1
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
      (not (low-morale ?u))
      ; 14.1：目标格同时被己方步兵/炮兵常规进攻
      (also-attacked ?h1)
      ; 14.22：不能进入果园、树林、城镇、城堡或工事化阵地
      (not (woods ?h1))
      (not (orchard ?h1))
      (not (town ?h1))
      (not (castle ?h1))
      ; 14.22：不能穿过斜坡上坡、浅滩/溪流、跨桥格边
      (not (slope-up ?h0 ?h1))
      (not (stream-edge ?h0 ?h1))
      (not (bridge-edge ?h0 ?h1))
      ; 14.3：泥泞与夜晚不能冲锋
      (not (mud))
      (not (night))
      ; 14.22：道路行军状态的骑兵不能冲锋
      (not (road-march ?u))
      ; 14.22：一阶段一格只能被冲锋一次
      (not (charged ?h1))
      ; 14.21：查冲锋战斗表
      (charge-table ?c ?d ?res)
    )
    :effect (and
      (charged ?h1)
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

; ============================================================
; 接口与边界：
;   14.1 的“目标格必须同时被己方步兵/炮兵常规进攻”用 also-attacked 表示，
;     由 10.3 的划定战斗填充；同一骑兵单位同一玩家回合不能既冲锋又常规进攻。
;   14.21 的“花费全部移动力、进入敌格额外 1 MP、较短距离”折进前置/牌面，
;     本域不逐步扣 MP。
;   14.22 的“经过敌方控制区（除非该控制区是冲锋目标）、穿过己方单位”
;     需要路径判定，未在 charge 前置展开。
;   14.23 的 Pr 细节（撤退至起始格、减损 1–2 个单位、目标后续移动消耗加倍、
;     方阵标记）用 reduced/square-hex/road-cost-doubled 表示。
;   14.24 的后续战斗：冲锋骑兵不能把战斗力加入后续战斗；Dr/De 时防御方
;     全灭、Ae/Ar 时冲锋骑兵消灭、Ex 时骑兵先承受、Sk 时骑兵为领军、
;     Ex/Sk 未清除敌方则骑兵消灭——这些是 10.x 战斗结果执行的接口。
;   14.3 天气：下雪/雪暴/雷暴/沙暴/炎热时冲锋掷骰 +1（23.13）；泥泞与
;     夜晚不能冲锋（前置已写）。
; ============================================================
)
