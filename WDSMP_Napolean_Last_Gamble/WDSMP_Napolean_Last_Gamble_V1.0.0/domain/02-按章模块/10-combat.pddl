; ============================================================
; 《拿破仑的孤注一掷》按章模块：combat（从基准 domain.pddl 重新输出）
; ============================================================
(define (domain napoleon-combat)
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
    (artillery ?u - unit)
    (at ?u - unit ?h - hex)
    (cavalry ?u - unit)
    (declared ?a - unit ?d - unit)
    (die ?d - die-face)
    (ezoc ?s - side ?h - hex)
    (in-contact ?a - unit ?d - unit)
    (phase-combat)
    (phase-combat-start)
    (pre-retreat-done ?u - unit)
    (resolved ?a - unit ?d - unit)
    (side-of ?u - unit ?s - side)
  )
  (:functions
  )
; ============================================================
; 《拿破仑的孤注一掷》10 战斗 —— PDDL 2.1 + PPDDL
;
; 10 的规则：
;   r10.2 战前撤退（10.21–10.26，a = <pre-battle-retreat>，确定性）
;   r10.3 划定战斗（10.31–10.33，a = <declare-attack>，确定性）
;   r10.4 战斗结算（步骤 1–3，a = <resolve-combat>，掷 D6）
;
; 10.4 的步骤 1（战斗力比、地形修正）用 11；步骤 2 的列×骰点查表是
; 12 的战斗结果表；本域只到“掷出骰点”，把 (die ?d) 交给 12 的
; apply-crt 动作消费，避免把 12 的表抄进 10。
; ============================================================
  ; 规则 r10.2.1.1
  (:action pre-battle-retreat
    :parameters (?u - unit ?h ?to - hex ?s - side)
    :precondition (and
      (phase-combat-start)
      (at ?u ?h)
      (adjacent ?h ?to)
      (side-of ?u ?s)
      (ezoc ?s ?h)                 ; 位于敌方控制区
      (or (cavalry ?u) (artillery ?u))
      (not (pre-retreat-done ?u))  ; 同一回合只能一次
      (not (ezoc ?s ?to))          ; 撤退必须离开敌方控制区（10.21）
    )
    :effect (and
      (not (at ?u ?h))
      (at ?u ?to)
      (pre-retreat-done ?u)
    )
  )

  ; ---------- r10.3：划定战斗 ----------
  ; 10.31 的“所有接触单位都必须被进攻/炮击”是阶段末约束；
  ; 10.33 的多格战斗（最多 6 个进攻堆叠、堆叠整体进攻）在此从简为
  ; 单位对单位的 declared，堆叠合并由 12 的战斗力聚合处理。
  ; 规则 r10.3.1.1
  (:action declare-attack
    :parameters (?a - unit ?d - unit)
    :precondition (and
      (phase-combat)
      (in-contact ?a ?d)
      (not (declared ?a ?d))
    )
    :effect (declared ?a ?d)
  )

  ; ---------- r10.4：战斗结算（掷 D6） ----------
  ; 步骤 1 的战斗力比与 11 地形修正、步骤 2 的查表属 11/12；
  ; 本动作只掷骰，结果由 12 的 apply-crt 消费 (die ?d)。
  ; 规则 r10.4.1
  (:action resolve-combat
    :parameters (?a - unit ?d - unit)
    :precondition (and
      (declared ?a ?d)
      (not (resolved ?a ?d))
    )
    :effect (probabilistic
      (/ 1 6) (and (resolved ?a ?d) (die d1))
      (/ 1 6) (and (resolved ?a ?d) (die d2))
      (/ 1 6) (and (resolved ?a ?d) (die d3))
      (/ 1 6) (and (resolved ?a ?d) (die d4))
      (/ 1 6) (and (resolved ?a ?d) (die d5))
      (/ 1 6) (and (resolved ?a ?d) (die d6))
    )
  )

; ============================================================
; 接口与边界：
;   10.11 视线步骤：8 的 reveal-in-los 在战斗阶段开始时触发，本域只置
;     phase-combat-start。
;   10.31 强制进攻：阶段末约束“每个在敌方控制区/接触中的单位都被进攻或
;     炮击”，用 PDDL 3 的约束或 10.x 的 check 动作表达，本域只给 declared。
;   10.32 河流：无桥不能进攻未冻结河流对岸，但可炮击；有桥可进攻但不能
;     追击——进攻动作的前置/效果加 (bridge ?from ?to) 与 (no-pursuit ?a)。
;   10.33 多格战斗：一个防御堆叠最多被 6 个堆叠进攻、堆叠必须整体进攻、
;     一个进攻堆叠可同时进攻多个防御堆叠——需把“堆叠”建成复合对象，
;     本域的 unit 对 unit 是简化。
;   11 地形修正：城镇/斜坡/树林/桥梁/山脊/城堡/沼泽/河流对战斗力的
;     修正折进 strength；11.2 兵种协同、11.3 押上近卫、11.4 拿破仑是
;   12 战斗结果表：本域只掷 D6；列×骰点的查表与结果执行在 12。
; ============================================================
)
