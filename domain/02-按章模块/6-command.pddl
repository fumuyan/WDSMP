; ============================================================
; 《拿破仑的孤注一掷》按章模块：command（从基准 domain.pddl 重新输出）
; ============================================================
(define (domain napoleon-command)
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
    (can-advance ?u - unit)
    (can-bridge ?u - unit)
    (checked ?o - unit)
    (effectively-in-command ?u - unit)
    (failed ?u - unit)
    (formation-of ?u - unit ?f - formation)
    (force-anchor ?f - force ?u - unit)
    (force-formation ?f - force ?fm - formation)
    (force-of ?u - unit ?f - force)
    (in-command ?x - object)
    (in-range3 ?o - officer ?u - combat-unit)
    (in-range4 ?l - leader ?x - object)
    (leader ?u - unit)
    (march-order ?u - unit)
    (may-move ?u - unit)
    (officer ?u - unit)
    (out-of-command ?x - object)
    (passed ?u - unit)
    (phase-active-move)
    (phase-command)
    (phase-command-end)
    (reorg-ooc ?o - unit)
    (same-org ?u - combat-unit ?o - officer)
    (vehicle ?u - unit)
  )
  (:functions
    (av ?u - unit)
    (cp ?l - leader)
  )
; ---- 6.1 ----
; ============================================================
; 《拿破仑的孤注一掷》6.1 指挥环节 —— PDDL 2.1
;
; 对应关系：
;   r_1 = <assign-command-points>      （6.1 步骤 1）
;   settle-command-markers              （6.1 步骤 3，自动动作，仍写作 :action，是 非规则动作）
;   6.1 步骤 2（6.3.1 军官检定）属 6.3，不在本文件定义；
;   2.1-D-4a 的“指挥环节开始清除 OOC 标记”属规则链 2，本文件从已带 OOC 标记的环节开始
;
; 编码约定：
;   - 参数 z = <l,o,u>：l 为统帅，o 为军官，u 为战斗单位或整师堆叠；
;   - 代价：cp(l) >= 1 是前置，(decrease (cp l) 1) 是效果；
;   - 4 格 / 3 格的可达性（含 6.4 的路径限制）由问题文件预计算成静态谓词
;     in-range4 / in-range3，PDDL 本身不表达几何；
;   - 6.1 步骤 1 末句的“军官接受 -> 3 格内同编制单位自动接受”写成条件效果
;     （若要按 6.1 S3 作为系统公理，也可改写成 :derived）。
; ============================================================
  ; 规则 r6.1.1
  (:action assign-command-points
    :parameters (?l - leader ?o - officer ?u - command-target)
    :precondition (and
      (phase-command)
      (>= (cp ?l) 1)
      (in-range4 ?l ?o)
      (in-range4 ?l ?u)
      (not (in-command ?o))
    )
    :effect (and
      (in-command ?o)
      (in-command ?u)
      (not (out-of-command ?o))
      (not (out-of-command ?u))
      (decrease (cp ?l) 1)
      ; 6.1 步骤 1 末句：军官接受 -> 3 格内同编制单位自动接受
      (forall (?s - combat-unit)
        (when (and (same-org ?s ?o) (in-range3 ?o ?s))
          (and (in-command ?s) (not (out-of-command ?s)))))
    )
  )

  ; ---------- 非规则动作：6.1 步骤 3 的自动动作（指挥环节末放置标记） ----------
  ; 自动动作由系统执行、不由规划器选择，但按定义仍是原子动作，写作 :action。
  ; 整军 / 部分接受的特殊放置（6.1 S7/S8）未展开——它们只影响标记放在谁头上，
  ; 不影响 in-command / out-of-command 状态，故此处用逐单位结算表达。
  ; 注意：PDDL 的 :action 默认可被规划器选择；自动性需由控制层（该阶段只允许它）
  ; 或 HTN 方法保证。
  ; 规则 —（非规则动作）
  (:action settle-command-markers
    :parameters ()
    :precondition (phase-command-end)
    :effect (and
      (forall (?o - officer)
        (when (not (in-command ?o)) (out-of-command ?o)))
      (forall (?u - combat-unit)
        (when (not (in-command ?u)) (out-of-command ?u)))
      (forall (?s - stack)
        (when (not (in-command ?s)) (out-of-command ?s)))
    )
  )

; ---- 6.2 ----
; ============================================================
; 《拿破仑的孤注一掷》6.2 指挥的影响 —— PDDL 2.2（派生谓词）
;
; 6.2 没有原子动作（R_{6.2} = 空组），所以这个文件里没有 :action。
; 它给出的是一组“状态公理”，在 PDDL 里写成 :derived：
;   S1/S4  状态保持到下一指挥环节   —— 由框架公理 + 2.1-D-4a 的清除动作承担（属规则链 2）
;   S2     接受指挥 -> 可移动、可战后推进 —— may-move / can-advance
;   S3     车辆、统帅、行军命令下恒接受 —— effectively-in-command 的析取项
;   S6     脱离指挥 -> 不能破坏/修复跨桥 —— can-bridge
;   S7     脱离指挥只能经 6.32 才能移动 —— may-move 含 passed
;   S8     脱离指挥 -> 不能战后推进 —— can-advance
;   S9     进攻/炮击/冲锋不要求接受指挥 —— 10/13/14 的前置不引用本谓词，故无代码
; ============================================================
  ; 6.2 的四个派生（effectively-in-command / may-move / can-advance / can-bridge）
  ; 在下方 6.3 段统一定义一次。合并时此处曾重复定义，PDDL 不允许同名 :derived 重复。

  ; 部队（术语表 p28 / 20.1）：一个编制或一个堆叠的成员，排除脱离指挥的单位
  ; （“接受指挥的编制中任何一部分单位都可视为一支部队”）。
  ; 编制口径由 force-formation 指到编制，堆叠口径由 force-anchor 锚定一个单位；
  ; 这两条关系是数据，由问题文件给出（堆叠随移动变化，锚定单位不变）。
  (:derived (force-of ?u - unit ?f - force)
    (and
      (not (out-of-command ?u))
      (or
        (exists (?fm - formation)
          (and (force-formation ?f ?fm) (formation-of ?u ?fm)))
        (exists (?a - unit ?h - hex)
          (and (force-anchor ?f ?a) (at ?a ?h) (at ?u ?h))))))

; ---- 6.3 ----
; ============================================================
; 《拿破仑的孤注一掷》6 指挥 —— PDDL 2.2（派生）+ PPDDL（概率）
;
; 6 的三条规则：
;   r1 分配指挥点   （6.1，n=1）
;   r6.3.1.1 军官主动性检定（6.3.1，n=1，随机）
;   r3 战斗单位主动性检定（6.32，n=1，随机）
; 6.2 不含动作，只提供状态公理（派生）；6.4 是指挥范围定义（静态谓词）。
;
; 约定：
;   - av 是“有效主动值”（6.33 士气 -1、5.52 替代 -1、6.34 取最好已折进去）；
;   - 4 格/3 格可达性（含 6.4 的路径限制）由问题文件预计算成 in-range4/in-range3；
;   - 6.2 的闭包（军官接受 -> 3 格内同编制接受）写成 derived；
;   - 6.2 S9“进攻/炮击/冲锋不要求接受指挥”是别章前置的缺省，不在此域写。
; ============================================================
  (:derived (effectively-in-command ?u - unit)
    (or
      (in-command ?u)
      (exists (?o - unit)
        (and (officer ?o) (in-command ?o) (same-org ?u ?o) (in-range3 ?o ?u)))
      (leader ?u)
      (vehicle ?u)
      (march-order ?u)))

  ; 6.2 S2 + S7：接受指挥可移动；脱离指挥须经 6.32
  (:derived (may-move ?u - unit)
    (or (effectively-in-command ?u) (passed ?u)))

  ; 6.2 S2 + S8：接受指挥可战后推进；脱离指挥不能
  (:derived (can-advance ?u - unit)
    (effectively-in-command ?u))

  ; 6.2 S6：脱离指挥不能破坏/修复跨桥
  (:derived (can-bridge ?u - unit)
    (effectively-in-command ?u))

  ; ---------- r6.1.1：分配指挥点（6.1 步骤 1） ----------
  ; 规则 r6.1.1
  (:action assign-command-points-6-3
    :parameters (?l - unit ?o - unit ?u - combat-unit)
    :precondition (and
      (leader ?l)
      (officer ?o)
      (phase-command)
      (>= (cp ?l) 1)
      (in-range4 ?l ?o)
      (in-range4 ?l ?u)
      (not (in-command ?o))
    )
    :effect (and
      (in-command ?o)
      (in-command ?u)
      (not (out-of-command ?o))
      (not (out-of-command ?u))
      (decrease (cp ?l) 1)
    )
  )

  ; ---------- r6.3.1.1：军官主动性检定（6.3.1） ----------
  ; 规则 r6.3.1.1
  (:action officer-check
    :parameters (?o - unit)
    :precondition (and
      (officer ?o)
      (phase-command)
      (not (in-command ?o))
      (not (checked ?o))
      (not (reorg-ooc ?o))
    )
    :effect (probabilistic
      (/ (av ?o) 6)
      (and (in-command ?o) (checked ?o) (not (out-of-command ?o)))
      (- 1 (/ (av ?o) 6))
      (and (out-of-command ?o) (checked ?o))
    )
  )

  ; ---------- r6.3.2.1：战斗单位主动性检定（6.3.2） ----------
  ; 规则 r6.3.2.1
  (:action unit-check
    :parameters (?u - combat-unit)
    :precondition (and
      (phase-active-move)
      (out-of-command ?u)
      (not (exists (?o - unit)
             (and (officer ?o) (checked ?o) (same-org ?u ?o) (in-range3 ?o ?u))))
    )
    :effect (probabilistic
      (/ (av ?u) 6)
      (passed ?u)
      (- 1 (/ (av ?u) 6))
      (failed ?u)
    )
  )
)
