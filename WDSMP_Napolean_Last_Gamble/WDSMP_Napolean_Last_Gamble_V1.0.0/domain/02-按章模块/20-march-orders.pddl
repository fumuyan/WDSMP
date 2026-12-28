; ============================================================
; 《拿破仑的孤注一掷》按章模块：march-orders（从基准 domain.pddl 重新输出）
; ============================================================
(define (domain napoleon-march-orders)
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
    (at ?u - unit ?h - hex)
    (game-start)
    (general-retreat ?s - side ?h - hex)
    (low-morale ?u - unit)
    (march-order__march_orders ?u - unit ?h - hex)
    (off-map ?u - unit)
    (phase-command)
    (phase-night-distribution)
    (used-general-retreat ?s - side)
  )
  (:functions
  )
; ============================================================
; 《拿破仑的孤注一掷》20 行军命令 —— PDDL 2.1
;
; 20 有四条动作型规则：
;   r20.21 下达行军命令（a = <issue-march-order>）
;   r20.23 解除行军命令（a = <cancel-march-order>）
;   r20.51 下达全体撤退（a = <issue-general-retreat>，每局一次）
;   r20.52 离开地图（a = <exit-map>）
; 20.1/20.22/20.24/20.3/20.41/20.42 是资格、移动约束、夜晚规则与接口。
;
; 行军命令是“目标格 + 部队”的状态；下令/解除/全体撤退/离图是状态变化。
; 20.22 的“按最慢单位速度、以最短路径向目标移动”是 7 移动的前置约束，
; 不是 20 的动作。
; ============================================================
  ; 规则 r20.2.1.1
  (:action issue-march-order
    :parameters (?u - unit ?h - hex)
    :precondition (and
      (or (phase-night-distribution) (game-start))
      (not (march-order__march_orders ?u ?h))
    )
    :effect (and (march-order__march_orders ?u ?h))
  )

  ; ---------- r20.51：下达全体撤退 ----------
  ; 20.51：所有己方将领与单位（含脱离指挥）视为接到命令；目标为最近的己方
  ; 补给源（17.41）或剧本规定格；白天指挥环节或夜晚 AM 的命令分派阶段开始
  ; 时下达，立即生效；每局一次（卡牌除外）。
  ; 规则 r20.5.1.1
  (:action issue-general-retreat
    :parameters (?s - side ?h - hex)
    :precondition (and
      (or (phase-command) (phase-night-distribution))
      (not (used-general-retreat ?s))
    )
    :effect (and
      (general-retreat ?s ?h)
      (used-general-retreat ?s)
    )
  )

  ; ---------- r20.23：解除行军命令 ----------
  ; 到达目标、与敌方单位/侦骑相邻、或在己方指挥阶段由接受指挥的部队解除；
  ; 解除后到该玩家回合结束为士气低落；可自由使用剩余移动力。
  ; 规则 r20.2.3.1
  (:action cancel-march-order
    :parameters (?u - unit ?h - hex)
    :precondition (and
      (phase-command)
      (march-order__march_orders ?u ?h)
    )
    :effect (and
      (not (march-order__march_orders ?u ?h))
      (low-morale ?u)
    )
  )

  ; ---------- r20.52：离开地图 ----------
  ; 按全体撤退命令到达地图边缘目标格的单位，可选择全部/部分/完全不离开地图；
  ; 已到达目标且留在地图上的单位，其命令取消。
  ; 规则 r20.5.2.1
  (:action exit-map
    :parameters (?u - unit ?h - hex)
    :precondition (and
      (at ?u ?h)
      (or (march-order__march_orders ?u ?h)
          (exists (?s - side) (general-retreat ?s ?h)))
    )
    :effect (and
      (not (at ?u ?h))
      (off-map ?u)
    )
  )

; ============================================================
; 接口与边界：
;   20.1 资格：增援（20.3）、夜晚选定部队（20.4）、开局选定部队（每局一次）；
;     行军命令下的单位视为接受指挥，无视指挥范围。
;   20.22 移动限制：受领部队每回合按最慢单位速度、以最短路径（按 MP）向目标
;     移动；到达目标回合可用剩余 MP 继续，然后命令解除。这是 7 移动的
;     前置约束，不写成 20 的动作。
;   20.23 命令持续到最后单位到达或解除；解除后士气低落至玩家回合结束；
;     若统帅使某单位接受指挥，该编制其余单位不解除命令。
;   20.24 预设行军命令：开局即处于命令下的部队（仅配合卡牌），需遵守推迟
;     开始模式卡牌，在其将领被唤醒前不能解除。
;   20.3 增援的行军命令：增援可在进场回合接受命令，数量受到达增援数限制。
;   20.4 夜晚：20.41 行军命令下单位夜间移动力为步兵 2、骑兵 3，且是唯一能
;     在夜晚行军阶段移动的部队；20.42 夜晚命令分派阶段可对地图上一支部队
;     下命令（忽略指挥范围），次日的第一个白天回合生效。
;   20.5 全体撤退：所有单位按最慢速度移动；低士气单位在命令下达回合的重组
;     掷骰 +1；非低士气单位可通过主动性检定解除命令；部队必须保持命令
;     至少一个回合，除非移动到与敌方相邻。
; ============================================================
)
