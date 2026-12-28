; ============================================================
; 《拿破仑的孤注一掷》规则 3–24 规划域（domain.pddl）
;
; 2.0 规则链不在本文件（规则链不是规则集）。
; 动作/派生/约束段按各章原文搬入；
; 编号按标题层级：10.0→10，10.1→10.1，10.11→10.1.1；
; 规则在三级标题下用四级编号（r10.1.1.1），二级标题下用三级编号（r10.4.1）。
; 
; 统计：38 个 :action = 33 条规则 r 的动作 + 1 个非规则动作（settle-command-markers）
;   + 4 个同一规则的额外动作；多动作规则：r6.1.1 有 2 个动作
;   （assign-command-points、assign-command-points-6-3），r7.1.1 有 4 个动作
;   （move-one-hex、move-road-normal、move-road-march、move-minimum），
;   其余规则各 1 个动作。
; ============================================================
(define (domain napoleon-last-gamble)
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
  (:constants
    d1 d2 d3 d4 d5 d6 - die-face
    ; 结果常量：R1/R2 对应表面上的 1R/2R，ArStar/DrStar 对应 Ar*/Dr*
    ; （PDDL 的对象名不能以数字开头、不能带 *，故用这两组内部名）
    Ae Ar Ar2 Ar3 Dr Dr2 Dr3 Dr4 De Ex Sk R1 S R2 Pr Pr1 Pr2 OR ArStar DrStar - result
    los-adj bombard-forbidden pontoon-forbidden fortification-forbidden
    charge-plus-1 river-frozen arstar-to-melee - effect-kind
    ; 24.1 的卡牌类型；将领卡在卡 07 的域里记作 leader-card
    mode tactical game arrival march leader-card - card-type
  )
  (:predicates
    (accepted ?u - unit)
    (active ?s - side)
    (adjacent ?h1 ?h2 - hex)
    (adjacent-enemy ?u - unit)
    (advance-pending ?a - unit)
    (also-attacked ?h - hex)
    (arstar-to-melee)
    (artillery ?u - unit)
    (at ?u - unit ?h - hex)
    (attacked ?u - combat-unit)
    (auto-supply ?u - unit)
    (available ?l - leader)
    (between ?h1 ?hm ?h2 - hex)
    (blocked ?e - edge)
    (blocked-by-units ?u - unit)
    (blocked-edge ?h1 ?h2 - hex)
    (bomb-result ?h - hex ?r - result)
    (bomb-table ?c - column ?d - roll ?r - result)
    (bombard-forbidden)
    (bombarded ?h - hex)
    (bridge-edge ?h1 ?h2 - hex)
    (can-advance ?u - unit)
    (can-bridge ?u - unit)
    (can-reorganize ?l - leader ?u - combat-unit)
    (canceled-order ?u - unit)
    (captured ?l - leader)
    (card-type ?c - card ?t - card-type)
    (castle ?h - hex)
    (castle-active ?h - hex)
    (cavalry ?u - unit)
    (charge-plus-1)
    (charge-table ?c - column ?d - roll ?r - result)
    (charged ?h - hex)
    (checked ?o - unit)
    (combat-done)
    (combined-arms ?u - unit)
    (committed ?s - side)
    (crt ?c - column ?r - roll ?res - result)
    (declared ?a - unit ?d - unit)
    (deployed ?p - unit ?e - edge)
    (die ?d - die-face)
    (discarded ?c - card)
    (edge ?e - edge ?h1 - hex ?h2 - hex)
    (effectively-in-command ?u - unit)
    (eliminated ?u - unit)
    (empty ?h - hex)
    (enemy ?s1 ?s2 - side)
    (enemy-blocked ?s - side ?h - hex)
    (enemy-occupied ?h - hex)
    (engaged ?a - unit ?d - unit)
    (entry-hex ?u - unit ?h - hex)
    (expelled ?d - unit)
    (exposed ?l - leader)
    (ezoc ?s - side ?h - hex)
    (ezoc-nonvedette ?s - side ?h - hex)
    (ezoc__artillery ?h - hex)
    (ezoc__recovery ?h - hex)
    (ezoc__vedettes ?h - hex)
    (ezoc__vehicles ?h - hex)
    (failed ?u - unit)
    (fire ?h - hex)
    (formation-of ?u - unit ?f - formation)
    ; 部队（术语表 p28 / 20.1）：成员关系的两条数据来源，成员判定见 force-of 派生。
    ; force-formation：部队 = 一个编制的全部接受指挥单位；force-anchor：部队 = 一个堆叠。
    (force-anchor ?f - force ?u - unit)
    (force-formation ?f - force ?fm - formation)
    (force-of ?u - unit ?f - force)
    (fortification ?h - hex)
    (fortification-forbidden)
    (fortified ?h - hex)
    (frost)
    (frozen-edge ?h1 ?h2 - hex)
    (full-strength ?u - unit)
    (game-start)
    (general-retreat ?s - side ?h - hex)
    (guard ?u - unit)
    (guard-infantry ?u - unit)
    (has-officer ?h - hex)
    (hidden ?u - unit)
    (in ?u - unit ?h - hex)
    (in-combat ?f - formation)
    (in-command ?x - object)
    (in-contact ?a - unit ?d - unit)
    (in-hand ?c - card ?s - side)
    (in-pool ?u - unit)
    (in-range3 ?o - officer ?u - combat-unit)
    (in-range4 ?l - leader ?x - object)
    (in-supply ?u - unit ?s - side)
    (in-supply__reinforcements ?u - unit)
    (infantry ?u - unit)
    (is-commander ?l - leader)
    (leader ?u - unit)
    (light-cavalry ?u - unit)
    (line ?h1 ?h2 - hex)
    (long-term ?c - card)
    (los ?h1 ?h2 - hex)
    (los-adjacent)
    (low-morale ?u - unit)
    (low-morale-formation ?f - formation)
    (low-morale-unit ?u - unit)
    (march-order ?u - unit)
    (march-order__march_orders ?u - unit ?h - hex)
    (may-move ?u - unit)
    (melee ?ra - roll ?rd - roll ?res - result)
    (melee-done ?a - unit ?d - unit)
    (melee-pending ?a - unit ?d - unit)
    (mode-order ?c - card ?n - object)
    (moved ?u - unit)
    (movement-ended ?u - unit)
    (mud)
    (must-attack ?u - unit ?d - unit)
    (napoleon ?u - unit)
    (napoleon-shift ?u - unit)
    (night)
    (obstacle-hex ?h - hex)
    (occupied ?h - hex)
    (off-map ?u - unit)
    (officer ?u - unit)
    (on-path ?p - path ?h - hex)
    (ooc ?l - leader)
    (orchard ?h - hex)
    (out-of-command ?x - object)
    (out-of-supply ?u - unit)
    (parent ?v - unit ?c - unit)
    (passed ?u - unit)
    (path-clear ?s - side ?p - path)
    (path-from ?p - path ?h - hex)
    (path-terrain-ok ?p - path)
    (path-to-source ?p - path ?s - source)
    (path-to-train ?p - path ?t - train)
    (phase-active-move)
    (phase-bombard)
    (phase-card)
    (phase-charge)
    (phase-combat)
    (phase-combat-end)
    (phase-combat-start)
    (phase-command)
    (phase-command-end)
    (phase-command-move)
    (phase-end)
    (phase-move)
    (phase-night)
    (phase-night-distribution)
    (phase-reaction)
    (phase-recovery)
    (phase-reorg)
    (played ?c - card)
    (pontoon ?u - unit)
    (pontoon-forbidden)
    (pre-retreat-done ?u - unit)
    (reached-target ?u - unit)
    (recovered ?u - unit)
    (reduced ?u - unit)
    (reinforcement ?u - unit)
    (reorg-ooc ?o - unit)
    (resolved ?a - unit ?d - unit)
    (retreat-blocked ?u - unit ?to - hex)
    (retreat-pending ?d - unit)
    (revealed ?u - unit)
    (river-edge ?h1 ?h2 - hex)
    (river-frozen)
    (road-column ?u - unit)
    (road-cost-doubled ?h - hex)
    (road-edge ?h1 ?h2 - hex)
    (road-hex ?h - hex)
    (road-march ?u - unit)
    (same-division-hex ?h - hex)
    (same-division-unit ?u1 ?u2 - combat-unit)
    (same-org ?u - combat-unit ?o - officer)
    (side-of ?u - unit ?s - side)
    (slope-bottom ?h - hex)
    (slope-up ?h1 ?h2 - hex)
    (snow)
    (snowstorm)
    (source-of ?s - source ?side - side)
    (square-hex ?h - hex)
    (stack-legal ?h - hex)
    (stacked ?l - leader ?u - combat-unit)
    (stacked-with ?u - unit ?v - unit)
    (stacked__movement ?u - unit)
    (stream-edge ?h1 ?h2 - hex)
    (suppressed ?u - unit)
    (surrounded ?u - unit)
    (swamp ?h - hex)
    (town ?h - hex)
    (train ?u - unit)
    (train-of ?t - train ?side - side)
    (used-general-retreat ?s - side)
    (vedette ?u - unit)
    (vehicle ?u - unit)
    (vehicle-side ?p - unit)
    (visible ?u - unit)
    (waiting ?u - unit)
    (weather ?w - weather-kind)
    (weather-effect ?w - weather-kind ?e - effect-kind)
    (woods ?h - hex)
    (zoc ?s - side ?h - hex)
  )
  (:functions
    (arrival-turn ?u - unit)
    (artillery-factor ?w - weather-kind)
    (attack-strength ?u - unit)
    (av ?u - unit)
    (bombard-mod ?w - weather-kind)
    (casualty-marker ?f - formation)
    (cav-mp ?c - card)
    (column-shift ?s - side)
    (command-range ?l - leader)
    (command-value ?l - leader)
    (cp ?l - leader)
    (defense-strength ?h - hex ?s - side)
    (distance ?h1 ?h2)
    (entry-surcharge ?h - hex)
    (expelled-count ?d - unit)
    (hex-cost ?h - hex)
    (inf-mp ?c - card)
    (infantry-count ?h - hex)
    (infantry-factor ?w - weather-kind)
    (morale ?f - formation)
    (morale-level ?f - formation)
    (move-cost ?h - hex)
    (move-factor ?w - weather-kind)
    (mp ?u - unit)
    (path-length ?p - path)
    (retreat-distance ?u - unit)
    (return-turn ?l - leader)
    (score ?s - side)
    (side-cav-mp ?s - side)
    (side-inf-mp ?s - side)
    (slowest-mp ?s - side)
    (stack-count ?h - hex)
    (strength ?u - unit)
    (terrain-cost ?u - unit ?h - hex)
    (turn)
    (vedette-count ?h - hex)
    (vedette-value ?u - unit)
    (vp ?c - card)
  )

  ; ============================================================
  ; 【stacking】
  ; ============================================================
; ============================================================
; 《拿破仑的孤注一掷》3 堆叠 —— PDDL 3（约束）+ PDDL 2.2（派生）
;
; 3 没有原子动作：3.1 是移动的代价与检查时点，3.21–3.24 是堆叠上限，
; 3.3 是移动/移开的限制。它们全部是 Φ（合法状态的不变式）与 Ω（代价与
; 上限公理），所以本域没有 :action；用 :constraints 表达“阶段结束时必须
; 成立”，用 :derived 表达“同师整堆”与“堆叠合法”。
;
; 3.1 的代价、3.3 的道路行军/浮桥限制是对 7 移动与 18 移开动作的
; 接口，写在文件末尾的注释里，不在本域新增动作。
; ============================================================
  (:derived (same-division-hex ?h - hex)
    (forall (?u1 ?u2 - combat-unit)
      (or (not (and (in ?u1 ?h) (in ?u2 ?h)))
          (same-division-unit ?u1 ?u2))))

  ; 3.21 / 3.22 / 3.23 / 3.24 的合取
  (:derived (stack-legal ?h - hex)
    (and
      ; 总数：基本 2；同师无将 3；有军官 5
      (or (<= (stack-count ?h) 2)
          (and (same-division-hex ?h) (<= (stack-count ?h) 3))
          (and (has-officer ?h) (<= (stack-count ?h) 5)))
      ; 步兵：有军官时最多 2，整堆同师则 3
      (or (not (has-officer ?h))
          (and (same-division-hex ?h) (<= (infantry-count ?h) 3))
          (and (not (same-division-hex ?h)) (<= (infantry-count ?h) 2)))
      ; 3.24：额外侦骑最多 3
      (<= (vedette-count ?h) 3)))

  ; 3.1：仅在一个阶段结束时检查堆叠上限
  (:constraints
    (and
      (always
        (imply (phase-end)
               (forall (?h - hex) (stack-legal ?h))))))

; ============================================================
; 以下不是 3 的动作，而是 3 对别章动作的接口（写进 7 / 18）：
;
; 3.1 代价：
;   移动到有己方战斗单位的格：地形消耗 + 1 MP；
;   经过（不停留）：不额外花费。
;   在 7 里用两个动作变体实现：
;     move-into-empty   : 正常地形消耗
;     move-into-stack   : 地形消耗 + 1
;   并维护 (stack-count ?to) 的增减。
;
; 3.3 道路行军：
;   move-into-stack 的前置加 (not (road-march ?u))；
;   move-through 的前置加：
;     (not (exists (?v - unit)
;            (and (in ?v ?to) (road-march ?v))))
;   道路行军单位穿过非道路行军单位：默认允许，不加前置。
;
; 3.3 浮桥与辎重车：
;   不能与任何单位同格；被移开时消灭（18.16）。
;   可在 18 的移开动作里写：
;     (when (or (pontoon ?u) (train ?u)) (not (in ?u ?h)))
;   并在状态里标记该单位被消灭。
;
; 3.23 将领离开导致超堆叠：
;   由 (always (imply (phase-end) (stack-legal ?h))) 迫使超出的单位在
;   阶段结束前离开；离格本身按 12.3（撤退）或 12.36（移开），不属 3。
; ============================================================

  ; ============================================================
  ; 【zoc】
  ; ============================================================
; ============================================================
; 《拿破仑的孤注一掷》4 控制区 —— PDDL 2.2（派生）+ PDDL 3（约束）
;
; 4 同样没有原子动作：4.1/4.2 定义控制区，4.3/4.4/4.5 是对移动、战斗、
; 撤退、补给等动作的限制。所以本域没有 :action；控制区用 :derived 定义，
; 战斗义务用 :constraints 表达，移动限制作为接口写进 7.x。
;
; 4.1：相邻六格；战斗单位与侦骑向外延伸；将领、浮桥、辎重车无控制区；
;      可进入敌方单位所在格；双方同时受对方控制区影响。
; 4.2：可进入所有地形；例外——不能跨过未冻结的河流（即使有桥梁或浅滩），
;      不能进入工事化阵地与城堡。
; 4.3：4.31 进入敌方控制区后必须停止；4.32 将领须有己方战斗单位占格才能
;      进入，车辆不能进入。
; 4.4：战斗阶段中，处于敌方控制区的己方战斗单位必须进攻；位于己方控制区
;      的敌方战斗单位必须被进攻（例外见 10.31、10.2）。
; 4.5：夜晚脱离接触（2.2A1）、将领（5.3）、撤退（12.31）、侦骑（16.25）、
;      补给线（无影响，17.44）、全体撤退（20.51）。
; ============================================================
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
        (not (castle ?h)))))

  ; 敌方控制区
  (:derived (ezoc ?s - side ?h - hex)
    (exists (?s2 - side)
      (and (enemy ?s ?s2) (zoc ?s2 ?h))))

  ; 4.4：战斗阶段末，处于敌方控制区的当前玩家战斗单位必须已进攻；
  ;      位于己方控制区中的敌方战斗单位必须已被进攻（例外 10.31 / 10.2）
  (:constraints
    (and
      (always
        (imply (combat-done)
          (forall (?u - combat-unit ?s - side ?h - hex)
            (imply
              (and (at ?u ?h) (side-of ?u ?s) (active ?s) (ezoc ?s ?h))
              (attacked ?u)))))
      (always
        (imply (combat-done)
          (forall (?v - combat-unit ?s - side ?h - hex ?s2 - side)
            (imply
              (and (at ?v ?h) (side-of ?v ?s) (active ?s2)
                   (enemy ?s2 ?s) (zoc ?s2 ?h))
              (attacked ?v)))))))

; ============================================================
; 4.3 是移动动作的前置，不是 4 的动作（写进 7.x）：
;
; 4.31 停止移动（战斗单位 / 侦骑）：
;   可进入敌方控制区，但进入后必须停止；在 7.x 用 (must-stop ?u) 记账：
;     move-combat-unit / move-vedette：
;       :effect (and ... (when (ezoc ?s ?to) (must-stop ?u)))
;     后续移动动作前置加 (not (must-stop ?u))。
;
; 4.32 阻止移动：
;   move-leader 前置：(or (not (ezoc ?s ?to))
;                         (exists (?v - combat-unit)
;                           (and (at ?v ?to) (side-of ?v ?s))));
;   move-vehicle 前置：(not (ezoc ?s ?to))。
;
; 4.5 的其余影响都落在别章：
;   夜晚脱离接触 2.2A1 / 将领 5.3 / 撤退 12.31 / 侦骑 16.25 /
;   补给线无影响 17.44 / 全体撤退 20.51。
; ============================================================

  ; ============================================================
  ; 【leaders】
  ; ============================================================
; ============================================================
; 《拿破仑的孤注一掷》5 将领 —— PDDL+（事件/过程）
;
; 5 没有新的原子动作：
;   5.1 用途、5.2 种类是数据与定义（指挥值、主动值、移动力、指挥范围）；
;   5.3 是对 7.x 移动的限制（将领进入敌方控制区）；
;   5.41/5.42 是对 12.4 推进、12.3 撤退的修改；
;   5.52 是定时归队（两回合后，主动值 -1），属 PDDL+ 事件。
;
; 所以本域 E=T=∅，只有数据、5.52 的事件，以及 5.51 的触发点；
; ============================================================

  ; ============================================================
  ; 【command】
  ; ============================================================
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

  ; ============================================================
  ; 【movement】
  ; ============================================================
; ============================================================
; 《拿破仑的孤注一掷》7 移动 —— PDDL 2.1（数值流）
;
; 7 的规则：
;   r1 移动          （7.1/7.2/7.3/7.4，a = <move-one-hex> 及其变体）
;   r7.5.1.1 宣告道路行军  （7.5.1，a = <declare-road-march>）
;   r3 结束道路行军  （7.5.6，a = <end-road-march>）
; 7.52/7.53/7.54/7.55/7.57/7.58 是代价、限制与接口，不另立动作。
;
; 约定：
;   - 一格一步；一步的代价由 (terrain-cost u h) 给出（7.21/7.22，问题文件按
;     通用表填）；
;   - 道路行军沿道路每格 0.5，非道路行军沿道路每格 1（7.52）；
;   - 7.3 的最小移动用 move-minimum：第一个格代价 > 移动力时，可进入并结束；
;   - 7.4 不能进入敌方单位所在格（骑兵冲锋在 14 另算）；
;   - 7.1 的“只有接受指挥/行军命令/通过主动性检定的单位才能移动”用
;     may-move（由 6.2 派生）作为前置。
; ============================================================
  ; 规则 r7.1.1
  (:action move-one-hex
    :parameters (?u - unit ?from ?to - hex)
    :precondition (and
      (phase-move)
      (at ?u ?from)
      (adjacent ?from ?to)
      (may-move ?u)
      (not (enemy-occupied ?to))
      (not (road-edge ?from ?to))        ; 道路格走 move-road-*（7.52）
      (>= (mp ?u) (terrain-cost ?u ?to))
    )
    :effect (and
      (not (at ?u ?from))
      (at ?u ?to)
      (decrease (mp ?u) (terrain-cost ?u ?to))
      (moved ?u)
    )
  )

  ; ---------- 7.52：非道路行军单位沿道路/小径，每格 1 ----------
  ; 规则 r7.1.1
  (:action move-road-normal
    :parameters (?u - unit ?from ?to - hex)
    :precondition (and
      (phase-move)
      (at ?u ?from)
      (adjacent ?from ?to)
      (road-edge ?from ?to)
      (not (road-march ?u))
      (may-move ?u)
      (not (enemy-occupied ?to))
      (>= (mp ?u) 1)
    )
    :effect (and
      (not (at ?u ?from))
      (at ?u ?to)
      (decrease (mp ?u) 1)
      (moved ?u)
    )
  )

  ; ---------- 7.52：道路行军单位沿道路，每格 0.5 ----------
  ; 规则 r7.1.1
  (:action move-road-march
    :parameters (?u - unit ?from ?to - hex)
    :precondition (and
      (phase-move)
      (at ?u ?from)
      (adjacent ?from ?to)
      (road-edge ?from ?to)
      (road-march ?u)
      (may-move ?u)
      (not (enemy-occupied ?to))
      (not (stacked__movement ?u))                 ; 7.53：不能堆叠或作为堆叠移动
      (not (exists (?v - unit)           ; 7.53：不能穿过其他道路行军单位
             (and (at ?v ?to) (road-march ?v))))
      (>= (mp ?u) 0.5)
    )
    :effect (and
      (not (at ?u ?from))
      (at ?u ?to)
      (decrease (mp ?u) 0.5)
      (moved ?u)
    )
  )

  ; ---------- 7.3：最小移动（第一个格代价 > 移动力） ----------
  ; 规则 r7.1.1
  (:action move-minimum
    :parameters (?u - unit ?from ?to - hex)
    :precondition (and
      (phase-move)
      (at ?u ?from)
      (adjacent ?from ?to)
      (may-move ?u)
      (not (enemy-occupied ?to))
      (not (moved ?u))                   ; 必须是本阶段的第一次移动
      (> (terrain-cost ?u ?to) (mp ?u))
    )
    :effect (and
      (not (at ?u ?from))
      (at ?u ?to)
      (assign (mp ?u) 0)
      (moved ?u)
    )
  )

  ; ---------- r7.5.1.1：宣告道路行军（7.5.1） ----------
  ; 规则 r7.5.1.1
  (:action declare-road-march
    :parameters (?u - unit ?h - hex)
    :precondition (and
      (phase-move)
      (at ?u ?h)
      (may-move ?u)
      (not (road-march ?u))
      (not (leader ?u))                  ; 7.57：将领与侦骑无需标记
      (not (vedette ?u))
      (exists (?h2 - hex) (road-edge ?h ?h2))
    )
    :effect (and (road-march ?u))
  )

  ; ---------- r7.5.6.1：结束道路行军（7.5.6，花 1 MP） ----------
  ; 规则 r7.5.6.1
  (:action end-road-march
    :parameters (?u - unit)
    :precondition (and
      (phase-move)
      (road-march ?u)
      (>= (mp ?u) 1)
    )
    :effect (and
      (not (road-march ?u))
      (decrease (mp ?u) 1)
    )
  )

; ============================================================
; 以下不是 7 的动作，而是接口：
;
; 7.1 移动顺序：一个单位/堆叠移动完成后才能动下一个——PDDL 无“手离开”概念，
;   由问题求解顺序或额外记账（moving ?u）表达，不写成动作。
; 7.2 未用移动力作废：每阶段开始时由 (assign (mp ?u) (printed-mp ?u)) 重置。
; 7.4 不能进入敌方单位所在格；骑兵冲锋（14）是例外，走 14 的动作。
; 7.53 道路行军的第三种限制（不能进入与相邻己方道路行军单位以道路相连的格）
;   需要“相邻+道路连通”的复合前置，未在 move-road-march 里展开。
; 7.54 道路行军单位不能常规进攻/炮击/冲锋：10.x/13.x/14.x 的动作前置加
;   (not (road-march ?u))；被进攻时移除标记是那些动作的效果。
;   进入敌方控制区必须尝试驱逐（9），属 9 的前置。
; 7.55 道路行军与指挥：6.4 的“2 格内同编制已接受单位”已在 6.x 的闭包里。
; 7.57 将领/侦骑：无需标记，始终按道路移动支付消耗（1/格），且忽略限制、
;   被道路行军单位忽略——用 leader/vedette 谓词在别处处理。
; ============================================================

  ; ============================================================
  ; 【hidden】
  ; ============================================================
; ============================================================
; 《拿破仑的孤注一掷》8 隐藏部队 —— PDDL+（事件）+ PDDL 2.2（派生）
;
; 8 没有原子动作：
;   8.1/8.2 隐藏状态与遮盖算子（状态与记账）；
;   8.3 展示（侦察）是触发式状态变化；
;   8.4 判定视线是派生谓词（几何）；
;   8.5 重新隐藏是战斗阶段末的自动状态变化。
;
; 所以 E=T=∅；代码是 los/visible 的派生 + 展示/重新隐藏的 PDDL+ 事件。
; 视线的几何部分（3 格直线、障碍格、障碍格边、单位阻挡）由问题文件预计算
; 成 line/between/obstacle/blocked-edge 等静态谓词，PDDL 不表达几何。
; ============================================================
  (:derived (occupied ?h - hex)
    (exists (?u - unit) (at ?u ?h)))

  ; 8.41–8.43：视线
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
        (not (blocked-edge ?h1 ?h2)))))

  ; 某单位在敌方视线中（山顶单向视线另见 13.34，此处按对称处理）
  (:derived (visible ?u - unit)
    (exists (?h - hex ?v - unit ?s - side ?s2 - side ?h2 - hex)
      (and
        (at ?u ?h)
        (side-of ?u ?s)
        (at ?v ?h2)
        (side-of ?v ?s2)
        (enemy ?s ?s2)
        (los ?h ?h2))))

  ; 8.3：战斗阶段开始时的视线步骤，处于敌方视线中的隐藏单位展示
  (:event reveal-in-los
    :parameters (?u - unit ?s - side)
    :precondition (and
      (hidden ?u)
      (side-of ?u ?s)
      (phase-combat-start)
      (visible ?u)
    )
    :effect (and
      (not (hidden ?u))
      (revealed ?u)
    )
  )

  ; 8.5：战斗阶段结束时，不在视线中的单位重新隐藏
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

; ============================================================
; 8.2 的遮盖算子、8.3 的其它展示时刻、8.4 的天气修正：
;
; 8.2 遮盖：将领、侦骑、战斗力 1 的单位（背面旗帜）盖住堆叠；没有则用
;   道路行军/士气低落/断补标记，否则用隐藏部队标记。属记账，不设动作；
;   若要把“哪个算子在最上面”也建模，加 (cover ?h ?u) 与堆叠顺序即可。
;
; 8.3 的其它展示时刻：
;   - 移动阶段驱逐（9）：只展示相关单位 -> 9 的动作效果里加 reveal；
;   - 移动阶段进入敌方控制区：查侦察表，未尝试驱逐则双方展示轻骑兵/侦骑，
;   - 撤退或战后推进进入敌方控制区：只展示相邻单位 -> 12.x 的效果里加 reveal。
;
; 8.42 的山顶/山坡例外：在问题文件预计算 blocked-edge/los 时扣除，
;   山顶单向视线（13.34）也在此处折算；本域的 los 按对称处理。
; ============================================================

  ; ============================================================
  ; 【expulsion】
  ; ============================================================
; ============================================================
; 《拿破仑的孤注一掷》9 驱逐 —— PDDL 2.1（数值流 + 条件效果）
;
; 9 只有一条规则：驱逐尝试
; 9.2 是成功/失败的后果：
;   成功（9.21）：被驱逐方按 12.3 撤退 2 格，驱逐方进入空出的格，可继续移动，
;                同一单位一回合最多被驱逐 2 次；
;   失败（9.22）：双方移除道路行军标记，驱逐方移动终止，下一战斗阶段必须进攻
;                同一敌方单位，战斗力比左移两列。
;
; 战斗力比是确定性的（不是掷骰），所以用条件效果分成功/失败两支，不引入概率。
; 双方战斗力由 (attack-strength)/(defense-strength) 给出；后者是“产生控制区
; 至该格的所有单位战斗力之和”，PDDL 不能聚合，需由状态维护或外部计算。
; ============================================================
  ; 规则 r9.1.1.1
  (:action expel
    :parameters (?u - unit ?d - unit ?h ?he - hex ?s - side)
    :precondition (and
      (phase-move)
      (at ?u ?h)
      (at ?d ?he)
      (adjacent ?h ?he)
      (side-of ?u ?s)
      (not (side-of ?d ?s))              ; 敌方
      (not (vedette ?u))                 ; 9.14：侦骑不能尝试驱逐
      (>= (mp ?u) (move-cost ?he))       ; 9.11：先支付敌方格的消耗
      (< (expelled-count ?d) 2)          ; 9.21：同一单位最多被驱逐 2 次
    )
    :effect (and
      (decrease (mp ?u) (move-cost ?he))

      ; 成功：对侦骑总是成功；否则战斗力比 >= 5:1
      (when
        (or (vedette ?d)
            (>= (/ (attack-strength ?u) (defense-strength ?h ?s)) 5))
        (and
          (not (at ?u ?h))
          (at ?u ?he)                    ; 进入空出的格
          (retreat-pending ?d)           ; 12.3 的撤退 2 格
          (expelled ?d)
          (increase (expelled-count ?d) 1)))

      ; 失败：移除道路行军标记、移动终止、下一战斗阶段必须进攻
      (when
        (and (not (vedette ?d))
             (< (/ (attack-strength ?u) (defense-strength ?h ?s)) 5))
        (and
          (not (road-march ?u))
          (not (road-march ?d))
          (movement-ended ?u)
          (must-attack ?u ?d))))
  )

; ============================================================
; 接口：
;   9.12 的战斗力比 = attack-strength / defense-strength；defense-strength 是
;     “产生控制区至该格的所有单位战斗力之和”，PDDL 不能聚合，需由状态维护
;     或问题文件按局面计算；地形修正（11.1）已折进这两个函数。
;   9.21 的撤退交 12.3（retreat-pending）；撤退 2 格的选择按 12.3 的优先级，
;     不在 9 里展开。
;   9.22 的“战斗力比左移两列、其他列修正不适用”交 10.x：must-attack 被 10.x
;     消费时，把列修正固定为左移 2 列。
;   9.21 的“可继续移动、可再次驱逐”由不设 movement-ended 表达；
;     “同一单位一回合最多被驱逐 2 次”由 expelled-count 前置表达。
; ============================================================

  ; ============================================================
  ; 【combat】
  ; ============================================================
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

  ; ============================================================
  ; 【combat-mods】
  ; ============================================================
; ============================================================
; 《拿破仑的孤注一掷》11 战斗修正 —— PDDL 2.1
;
; 11 只有一条规则：
;   r11.3 押上近卫单位（a = <commit-guard>，每局每方一次，+1 列）
;   11.1 地形：城镇/斜坡/溪流/树林/桥梁/山脊/城堡/沼泽/河流对战斗力或
;        结果类型的修正；对同一方不累加，取对防御方最有利的一项；
;   11.2 兵种协同：进攻方步、炮、骑齐全 +1 列；
;   11.4 拿破仑：与参战部队堆叠时向有利方向 +1 列（炮击/冲锋不适用）；
;   11.5 其它：驱逐失败（9.22）、工事化阵地（15.3）、天气（23）。
;
; 地形修正折进 (strength ?u)；列修正汇总到 (column-shift ?s)，由 10.4 的
; 查表消费。11.3 的“近卫步兵进攻且结果 Ae/Ar/Ex -> 编制士气永久 -4”
; 是 12 结果执行时的触发效果，写在接口注释里。
; ============================================================
  (:derived (combined-arms ?u - unit)
    (and
      (exists (?i - unit) (and (stacked-with ?u ?i) (infantry ?i)))
      (exists (?g - unit) (and (stacked-with ?u ?g) (artillery ?g)))
      (exists (?c - unit) (and (stacked-with ?u ?c) (cavalry ?c)))))

  ; 11.4：拿破仑与参战部队堆叠
  (:derived (napoleon-shift ?u - unit)
    (exists (?n - unit) (and (napoleon ?n) (stacked-with ?u ?n))))

  ; ---------- r11.3：押上近卫单位 ----------
  ; 规则 r11.3.1
  (:action commit-guard
    :parameters (?g - unit ?s - side)
    :precondition (and
      (phase-combat)
      (guard ?g)
      (side-of ?g ?s)
      (not (committed ?s))         ; 每局每方一次
    )
    :effect (and
      (committed ?s)
      (increase (column-shift ?s) 1)  ; 战斗结果表正向一列
    )
  )

; ============================================================
; 11.1 地形（折进 strength，或作为 12 结果转换的条件）：
;   A 城镇：防御步兵总战斗力 +50%；Ar*/Dr* -> 近战；主动值 1 的单位无增益；
;           骑兵不能冲锋进城镇。
;   B 斜坡/溪流/栈桥：所有进攻堆叠穿过溪流/栈桥或上坡 -> 防御总战斗力 +50%；
;           仅当防御方在山顶且进攻来自坡底；骑兵不能冲锋上坡/过溪流/栈桥。
;   C 树林：攻入或防守的骑兵/炮兵战斗力减半；Ar*/Dr* -> 近战；骑兵不能冲锋进树林。
;   D 桥梁：所有进攻单位经桥/浮桥过河 -> 防御战斗力加倍；桥损坏见 7.63。
;   E 山脊：Ar*/Dr* -> 近战。
;   F 城堡：最多 2 个防御步兵战斗力加倍；防御方非士气低落时 Dr（至 Dr4）->
;           近战；混有其他单位则取消（15.21）；骑兵不能冲锋进城堡。
;   G 沼泽：攻入或防守的骑兵/炮兵战斗力减半；Ar*/Dr* -> 近战。
;   H 河流/湖泊：只能经桥/浮桥跨越未冻结河流进攻；冻结的河湖视为溪流。
;   说明：同一方地形修正不累加，取对防御方最有利的一项。
;
; 11.2 兵种协同：进攻方步+炮+骑齐全 -> +1 列；防御方在城镇/树林/果园/
;   工事/沼泽/城堡（非士气低落）/过桥时不适用；过溪流可以；被消灭的冲锋
;   骑兵仍计入。
;
; 11.3 的士气惩罚：任何近卫步兵参与进攻且结果为 Ae/Ar/Ex 时，其军官 10 格
;   内（或无军官但有单位在 10 格内）的该编制所有单位士气永久 -4；若因此
;   导致敌方士气下降则己方不降；每编制每局最多一次；法军骑兵与 ≤4 单位
;   的编制不降。此效果在 12 执行结果时触发。
;
; 11.4 拿破仑：与参战部队堆叠时 +1 列（炮击/冲锋不适用）。
;
; 11.5 其它：驱逐失败（9.22，左移两列）、工事化阵地（15.3）、雪暴/雷暴/
;   炮兵泥泞天气（23）。
; ============================================================

  ; ============================================================
  ; 【combat-result】
  ; ============================================================
; ============================================================
; 《拿破仑的孤注一掷》12 战斗结果 —— PDDL 2.1（表驱动）
;
; 12 的规则：
;   r12.1 战斗结果的执行（Ae/Ar/Dr/De/Ex/Sk，12.1）
;   r12.2 近战（Sk，双方各掷一骰，12.2）
;   r12.3 撤退（12.31–12.36）
;   r12.4 战后推进（12.4-A–H）
;
; 战斗结果表（46 页）与近战表（12.2）是数据：这里用静态谓词
;   (crt ?column ?roll ?result)
;   (melee ?att-roll ?def-roll ?result)
; 表示，表的内容放问题文件；动作只负责“查表 + 执行结果”。
; 近战是 6×6=36 种骰点组合，PDDL 里应由表生成 36 支概率效果，此处只给
; 结构与接口，不手写 36 支。
; ============================================================
  ; 规则 r12.1.1
  (:action apply-result
    :parameters (?a - unit ?d - unit ?c - column ?r - roll ?res - result)
    :precondition (and
      (engaged ?a ?d)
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
    )
  )

  ; ---------- r12.2：近战（Sk） ----------
  ; 双方各掷一颗骰，1-2 +0、3-4 +1、5-6 +2，加到“领军”单位主动值上，
  ; 再查近战表。这里用 melee 表 + 概率效果；36 支由表生成。
  ; 规则 r12.2.1
  (:action resolve-melee
    :parameters (?a - unit ?d - unit ?ra ?rd - roll)
    :precondition (and
      (melee-pending ?a ?d)
    )
    :effect (and
      (not (melee-pending ?a ?d))
      ; 概率部分由 melee 表生成：Pr(ra,rd)=1/36，结果为 (melee ra rd res)
      ; 此处只写结构；生成时把 36 支 (and (roll-ra ra) (roll-rd rd)) 展开。
      (melee-done ?a ?d)
    )
  )

  ; ---------- 12.3 的派生：撤退受阻 / 包围 ----------
  ; 12.31：撤退不能进入敌方单位格、敌方控制区或禁入格边；
  ; 12.32 的侦骑例外（可退入敌方侦骑控制区、移开孤立侦骑）此处不展开，
  ;   故派生只排除“非侦骑”的敌方控制区（ezoc-nonvedette）。
  ; 12.34：一个相邻格都进不去 = 包围（surrounded），按掷骰处置，见 retreat-no-path。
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

  (:derived (retreat-blocked ?u - unit ?to - hex)
    (exists (?h - hex ?s - side)
      (and
        (at ?u ?h)
        (side-of ?u ?s)
        (or (enemy-occupied ?to)
            (ezoc-nonvedette ?s ?to)
            (blocked-edge ?h ?to)))))

  ; 包围（术语表 p28）：所有相邻格 = 敌方单位、敌方控制区或禁入格边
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

  ; 12.34：只被“敌方单位/禁入格边”封死（区分于“只被控制区/地图边缘挡住”）
  (:derived (blocked-by-units ?u - unit)
    (exists (?h - hex)
      (and
        (at ?u ?h)
        (forall (?h2 - hex)
          (imply (adjacent ?h ?h2)
                 (or (enemy-occupied ?h2) (blocked-edge ?h ?h2)))))))

  ; ---------- r12.3：撤退（12.31–12.36） ----------
  ; 12.31：不能进入敌方单位格、不能超过堆叠、不能穿过禁止格边；
  ; 12.32：可以退入敌方侦骑控制区/孤立侦骑格（侦骑被移开）——未展开；
  ; 12.33：过桥撤退有被消灭风险（掷骰），无桥无浮桥时 4-6 消灭——未展开；
  ; 12.34：无路可退按掷骰处置，见 retreat-no-path；12.35/12.36 为接口。
  ; 规则 r12.3.1.1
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
      (when (= (retreat-distance ?u) 1)   ; 最后一步完成
            (and (not (retreat-pending ?u)))))
  )

  ; ---------- r12.34：无法撤退完全程（包围） ----------
  ; 减损单位无路可退 -> 永久消灭（12.34 末句）。
  ; 只被敌方控制区/地图边缘挡住 -> 等待回复单位栏，不掷骰。
  ; 被禁入格边/敌方单位挡住 -> 1–3 等待回复单位栏、4–6 永久消灭（12.34 表）。
  ; “部分路径被挡”的 12.34 判定需要路径搜索，仍按接口外置。
  ; 规则 r12.3.4.1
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

  ; ---------- r12.4：战后推进（12.4-A–H） ----------
  ; 只有敌方空出的格；将领与其堆叠的步兵/骑兵可推进；炮兵不能推进；
  ; 士气低落、脱离指挥不能推进；不能超过堆叠；骑兵突破后推进等。
  ; 规则 r12.4.1
  (:action advance
    :parameters (?a - unit ?h ?to - hex)
    :precondition (and
      (advance-pending ?a)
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

; ============================================================
; 表与接口：
;   战斗结果表（46 页）的每一格写成 (crt 列 骰点 结果)，列对象取
;   1:5+、1:4、1:3、1:2、1:1.5、1:1、1.5:1、2:1、3:1、4:1、5:1、6+:1，
;   骰点 1–6；
;   近战表（12.2）的每一格写成 (melee 攻方主动值 守方主动值 结果)。
;   12.2 的“领军”单位、近战说明 A–E（士气 -1、炮兵独处主动值 1、
;   突破骑兵为领军、3:1 以上攻方 +1、1R 减损最高战斗力/主动值单位）
;   都在查表前由 av 与表的选择处理。
;   12.1 的 Ar*/Dr* -> 近战：在查表时按地形把结果替换为 Sk（11.1）。
;   12.3 的 12.33 过桥掷骰、12.35/12.36 的撤退路径与移开仍未展开；
;   12.34 的包围处置见 retreat-no-path（部分路径被挡需路径搜索，外置）。
;   12.4 的“只有攻击方坦克（此处为骑兵）推进”“将领增益”“炮兵不能
;   推进”等，在 advance 的前置里按 12.4-A–H 加条件。
; ============================================================

  ; ============================================================
  ; 【artillery】
  ; ============================================================
; ============================================================
; 《拿破仑的孤注一掷》13 炮击 —— PDDL 2.1 + PPDDL
;
; 13 的规则：
;   r13.3 炮击（13.31–13.38，a = <bombard>，查炮击表 + 掷骰）
;   r13.5 反炮兵射击（a = <counter-battery>，反应射击，战斗力先减目标炮兵的一半）
;   13.39 坚守阵地（a = <hold-ground>，Dr 可改为 1R，做主动性检定）
;
; 13.32 的“何时不能炮击”、13.33 的目标条件、13.35 的战斗力相加/3 格减半、
; 13.36 的地形修正、13.37 的炮击表、13.38 的结果执行都在前置/效果/表里；
; 13.4 与 13.6 是约束（EZOC 中的炮兵、饱和），不另立动作。
;
; 炮击表是数据：静态谓词 (bomb-table ?column ?roll ?result)，表的内容放
; 问题文件；动作只负责“查表 + 落结果”。
; ============================================================
  ; 规则 r13.3.1.1
  (:action bombard
    :parameters (?u - unit ?h ?ht - hex ?c - column ?d - roll ?res - result)
    :precondition (and
      (phase-bombard)
      (artillery ?u)
      (at ?u ?h)
      (enemy-occupied ?ht)
      ; 13.2：距离 2 或 3 格（跨无桥未冻结河流的炮击例外，未展开）
      (or (= (distance ?h ?ht) 2) (= (distance ?h ?ht) 3))
      ; 13.34：视线
      (los ?h ?ht)
      ; 13.32/13.33：果园、树林、城堡不能炮击；相邻不能炮击
      (not (woods ?ht))
      (not (castle ?ht))
      (not (adjacent ?h ?ht))
      ; 13.32：道路行军不能炮击
      (not (road-march ?u))
      ; 13.32：孤立于敌方控制区不能炮击
      (or (not (ezoc__artillery ?h))
          (exists (?v - unit) (stacked-with ?u ?v)))
      ; 13.33：同格一阶段只炮击一次
      (not (bombarded ?ht))
      ; 13.37：查炮击表
      (bomb-table ?c ?d ?res)
    )
    :effect (and
      (bombarded ?ht)
      (bomb-result ?ht ?res)
    )
  )

  ; ---------- r13.5：反炮兵射击 ----------
  ; 有效战斗力先减去目标格炮兵战斗力的一半（向下取整），再按天气/距离/地形修正；
  ; 若目标无视线或孤立于 EZOC，则不减。此处的战斗力修正折进 strength。
  ; 规则 r13.5.1
  (:action counter-battery
    :parameters (?u - unit ?h ?ht - hex ?c - column ?d - roll ?res - result)
    :precondition (and
      (phase-reaction)
      (artillery ?u)
      (at ?u ?h)
      (enemy-occupied ?ht)
      (or (= (distance ?h ?ht) 2) (= (distance ?h ?ht) 3))
      (los ?h ?ht)
      (not (bombarded ?ht))
      (bomb-table ?c ?d ?res)
    )
    :effect (and
      (bombarded ?ht)
      (bomb-result ?ht ?res)
    )
  )

  ; ---------- 13.39：坚守阵地 ----------
  ; Dr 结果可改为 1R：领军单位做主动性检定，通过则减 1 级、不撤退。
  ; 规则 r13.3.9.1
  (:action hold-ground
    :parameters (?u - unit ?ht - hex)
    :precondition (and
      (bomb-result ?ht Dr)
      (at ?u ?ht)
    )
    :effect (probabilistic
      (/ (av ?u) 6)
      (and (not (bomb-result ?ht Dr)) (bomb-result ?ht R1))
      (- 1 (/ (av ?u) 6))
      (bomb-result ?ht Dr)
    )
  )

; ============================================================
; 表与接口：
;   炮击表每格写成 (bomb-table 列 骰点 结果)，结果取 Dr/1R/S/2R；
;   13.37 的泥泞回合 -2 骰点修正，在问题文件或查表前的修正里处理。
;   13.35：同一目标的所有炮兵战斗力相加；距离 3 格减半（向下取整）——折进
;     strength 的赋值。
;   13.36：城镇 -1/3、沼泽 -1/2、树林/城堡不能炮击/被炮击——折进 strength
;     与 bombard 的前置。
;   13.38：结果作用于目标格所有单位；Dr 为撤退 1 格、1R 为减损 1 个单位、
;     S 为压制、2R 为减损 2 个单位；由 12.1/21.1 执行，本域只落 bomb-result。
;   13.42：炮兵孤立于 EZOC 时必须常规进攻，不能炮击；常规进攻中炮兵承受
;     战斗结果的方式同其他单位——17.x/10.x 的接口。
;   13.6：同一回合被炮击过的单位视为已被进攻（饱和），在 10.31 的强制进攻
;     判定里用 bombarded 消费。
; ============================================================

  ; ============================================================
  ; 【charge】
  ; ============================================================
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

  ; ============================================================
  ; 【fortifications】
  ; ============================================================
; ============================================================
; 《拿破仑的孤注一掷》15 筑垒 —— PDDL 2.1
;
; 15 只有一条动作型规则：
;   r15.32 构筑工事化阵地（a = <build-fortification>）
; 其余是约束与修正：
;   15.11 控制区不延伸进筑垒格；相邻单位必须进攻筑垒中的敌方单位；
;   15.12 筑垒中的单位不强制进攻；若进攻，则其相邻敌方单位都必须被进攻；
;   15.13 可推进/撤退进筑垒；
;   15.14 不能对筑垒骑兵冲锋；15.15 进攻筑垒无兵种协同增益；
;   15.21 城堡内炮兵/骑兵/车辆或 >2 步兵时，城堡对战斗无影响；
;   15.22 城堡防御：Dr/Dr2/Dr3/Dr4 按“近战”处理（例外：全士气低落、
;        或撤退结果来自近战表）；
;   15.23 炮兵不能炮击城堡格，但可常规进攻；
;   15.31 完成工事化阵地中的防御步兵战斗力加倍；城镇中构筑则两者都生效。
;
; 这些修正落在 4.x（控制区）、11.x（兵种协同/地形）、12.x（结果）、
; 13.x（炮击）、14.x（冲锋）的前置或效果里，本域只写构筑动作与城堡生效的派生。
; ============================================================
  (:derived (castle-active ?h - hex)
    (and
      (castle ?h)
      (<= (infantry-count ?h) 2)
      (not (exists (?u - unit)
             (and (at ?u ?h)
                  (or (artillery ?u) (cavalry ?u) (vehicle ?u)))))))

  ; ---------- r15.32：构筑工事化阵地 ----------
  ; 构筑格中至少有 2 个在本移动阶段未移动的步兵；城镇中只需 2 点兵力的步兵。
  ; 规则 r15.3.2.1
  (:action build-fortification
    :parameters (?h - hex ?i1 ?i2 - unit)
    :precondition (and
      (phase-move)
      (at ?i1 ?h)
      (at ?i2 ?h)
      (infantry ?i1)
      (infantry ?i2)
      (not (= ?i1 ?i2))
      (not (moved ?i1))
      (not (moved ?i2))
      (not (fortification ?h))
    )
    :effect (and (fortification ?h))
  )

; ============================================================
; 接口：
;   15.11 控制区不延伸进筑垒格：4.1 的 zoc 派生加 (not (or (castle ?h)
;     (fortification ?h)))；相邻单位进入敌方战斗单位相邻格必须停止。
;   15.12 筑垒中的单位不强制进攻；若进攻，其相邻敌方单位都必须被进攻——
;     10.31 的强制进攻判定的例外。
;   15.13 可推进/撤退进筑垒：12.4/12.3 的效果允许进入 (castle ?h) 或
;     (fortification ?h)。
;   15.14 不能对筑垒骑兵冲锋：14.2 的 charge 前置加
;     (not (or (castle ?h1) (fortification ?h1)))。
;   15.15 进攻筑垒无兵种协同：11.2 的 combined-arms 在目标为筑垒时不适用。
;   15.21 城堡失效：castle-active 为假时，4.2、11.1F、11.2、13.33、14.22
;     的城堡效果都不生效；城镇地形仍生效。
;   15.22 城堡防御：castle-active 且非全士气低落时，Dr/Dr2/Dr3/Dr4 改为 Sk
;     （12.1 的结果执行）；若撤退结果来自近战表，则不改。
;   15.23 炮兵不能炮击城堡格：13 的 bombard 前置加 (not (castle ?ht))。
;   15.31 工事化阵地防御：其中的步兵 strength 加倍；城镇中构筑则城镇与工事
;     的效果都生效（strength 的赋值）。
; ============================================================

  ; ============================================================
  ; 【vedettes】
  ; ============================================================
; ============================================================
; 《拿破仑的孤注一掷》16 侦骑 —— PDDL 2.1
;
; 16 有两条动作型规则：
;   r16.11 建立侦骑（a = <create-vedettes>，重组环节）
;   r16.12 再集结（a = <reassemble>，移动环节，整堆 +1 MP）
; 16.13 从混合类型单位创建/恢复侦骑是这两条的变体；
; 16.14 军属侦骑是可选约束；
; 16.2 的移动/堆叠/驱逐/战斗/控制区/战前撤退都是特性与接口，不另立动作。
;
; 侦骑在 PDDL 里是固定对象池：in-pool 表示未上场，at 表示已放置；
; 守卫单位在池中，创建时把其所属侦骑从池中放到地图，再集结时相反。
; ============================================================
  ; 规则 r16.1.1.1
  (:action create-vedettes
    :parameters (?c - unit ?h - hex)
    :precondition (and
      (phase-reorg)
      (light-cavalry ?c)
      (full-strength ?c)
      (at ?c ?h)
    )
    :effect (and
      ; 轻骑兵单位移出地图，放入完整战斗力放置栏
      (not (at ?c ?h))
      (in-pool ?c)
      ; 其所属侦骑从池中放到原位置（数量 = 侦骑值）
      (forall (?v - unit)
        (when (and (vedette ?v) (parent ?v ?c) (in-pool ?v))
          (at ?v ?h)))
    )
  )

  ; ---------- r16.12：再集结（移动环节） ----------
  ; 规则 r16.1.2.1
  (:action reassemble
    :parameters (?c - unit ?h - hex)
    :precondition (and
      (phase-move)
      (in-pool ?c)
      (>= (mp ?c) 1)                       ; 整堆 +1 MP
      (not (ezoc__vedettes ?h))                      ; 不能在敌方控制区中
      (exists (?v - unit)
        (and (vedette ?v) (parent ?v ?c) (at ?v ?h)))
    )
    :effect (and
      (not (in-pool ?c))
      (at ?c ?h)
      (decrease (mp ?c) 1)
      ; 侦骑移出地图、回到池中
      (forall (?v - unit)
        (when (and (vedette ?v) (parent ?v ?c) (at ?v ?h))
          (and (not (at ?v ?h)) (in-pool ?v))))
      ; 任一侦骑接受指挥，则再集结后的轻骑兵接受指挥
      (when (exists (?v - unit)
              (and (vedette ?v) (parent ?v ?c) (accepted ?v)))
            (accepted ?c))
    )
  )

; ============================================================
; 接口与边界：
;   16.13 混合类型单位：完整战斗力且有侦骑值的战斗单位，可翻到减损面并放置
;     相应数量侦骑（create-vedettes 的变体，前置加 (reduced ?c) 与翻转效果）；
;     移动阶段中与相应数量侦骑堆叠且不在 EZOC 时可翻回完整面并移除侦骑
;     （reassemble 的变体）。
;   16.14 军属侦骑：parent 关系限定在同一编制内，可选。
;   16.21 移动：侦骑按骑兵移动，须接受指挥或经主动性检定；道路上始终按道路
;     消耗，忽略道路行军限制，被道路行军单位忽略——7 的接口。
;   16.22 堆叠：同格最多 3 个侦骑（16.12 再集结时暂时超堆叠）。
;   16.23 驱逐：侦骑不能尝试驱逐；对侦骑的驱逐总是成功——9 的接口。
;   16.24 战斗：侦骑非战斗单位，不能进攻/防御，不计兵种协同，但与己方战斗
;     单位堆叠时承受该堆叠的战斗结果；被消灭的侦骑可经重组（22.25）返回。
;   16.25 控制区与撤退：侦骑有控制区但不阻挡敌方撤退；单位可退入敌方侦骑
;     控制区，必要时移开己方侦骑（12.31/12.32 的接口）。
;   16.26 战前撤退：与敌方接触且未与己方战斗单位堆叠的侦骑，须在骑兵撤退
;     步骤退 1–2 格，无法撤退则消灭（12.34）；侦骑不能阻止敌方战前撤退。
; ============================================================

  ; ============================================================
  ; 【supply】
  ; ============================================================
; ============================================================
; 《拿破仑的孤注一掷》17 补给 —— PDDL 2.2（派生谓词）
;
; 17 没有原子动作：
;   17.1 补给环节是判定（自动），17.2 是断补影响，
;   17.3 是自动补给，17.4/17.5 是补给线与补给源的定义。
; 所以 E=T=∅；代码是 in-supply 的派生 + 断补的状态标记。
;
; 补给线是路径问题（≤14 格、可穿地形、敌战斗单位/侦骑阻断），PDDL 不
; 表达路径搜索：问题文件预计算 path 对象（path-from、on-path、path-length、
; path-to-source/path-to-train），本域只做“路径是否被敌人阻断”与“是否在补给”。
; 17.44：敌方控制区不阻断补给，故不写 EZOC 条件。
; ============================================================
  (:derived (enemy-blocked ?s - side ?h - hex)
    (exists (?u - blocker)
      (and (at ?u ?h) (not (side-of ?u ?s)))))

  ; 路径上没有敌方战斗单位/侦骑
  (:derived (path-clear ?s - side ?p - path)
    (not (exists (?h - hex)
           (and (on-path ?p ?h) (enemy-blocked ?s ?h)))))

  ; 17.41/17.42/17.43：补给线
  (:derived (in-supply ?u - unit ?s - side)
    (or
      (auto-supply ?u)               ; 17.3
      (exists (?h - hex ?p - path ?src - source ?tr - train)
        (and
          (at ?u ?h)
          (side-of ?u ?s)
          (path-from ?p ?h)
          (<= (path-length ?p) 14)   ; 17.41：不超过 14 格
          (path-terrain-ok ?p)       ; 17.42：地形条件（已预计算）
          (path-clear ?s ?p)         ; 17.44：无敌人阻断
          (or
            (and (path-to-source ?p ?src) (source-of ?src ?s))
            (and (path-to-train ?p ?tr) (train-of ?tr ?s)))))))

; ============================================================
; 接口与边界：
;   17.1 的补给环节：每个天气/回复回合判定每个己方战斗单位；断补标记保持到
;     下一个天气/回复回合。判定动作本身不属“可选动作”，用 in-supply 的派生 +
;     阶段末的标记结算（chain）表达。
;   17.2 断补影响与士气低落（21.2）一致，且两者不累加：21.2 的修正函数里
;     把 out-of-supply 当作 low-morale 的同类，只在“是否已受罚”上取一次。
;   17.3 自动补给：开局在图的单位与进场增援用 auto-supply 表示；到下一个
;     天气/回复回合改为正常判定。
;   17.41 的“每个辎重车最多给一个其他编制的堆叠提供补给”：需要“每个 train
;     只服务一个 stack”的分配约束，PDDL 不能聚合/计数，属问题文件的分配
;     或外部求解；本域只判“能连到某个 train”。
;   17.42 的地形：湖泊、未冻结河流格边不能穿（冻结或有完好桥/浮桥可以）；
;     这些在预计算 path-terrain-ok 时扣除。
;   17.43 干线：通往补给源的连续道路/小径，长度不限；预计算 path-to-source。
;   17.5 补给源字母：C 反法同盟、A 奥地利/英盟军、P 普鲁士、R 俄罗斯、F 法国。
; ============================================================

  ; ============================================================
  ; 【vehicles】
  ; ============================================================
; ============================================================
; 《拿破仑的孤注一掷》18 辎重车与浮桥车 —— PDDL 2.1
;
; 18 有两条动作型规则：
;   r18.31 架设浮桥（a = <deploy-pontoon>，移动环节，不花 MP）
;   r18.34 收起浮桥车（a = <restore-pontoon>，指挥环节）
; 其余是约束与修正：
;   18.11/18.12 车辆移动（MP 4、骑兵消耗、不能进坡底/不能堆叠/不能进 EZOC、
;     辎重车不能过河或溪流，除非桥/浮桥）；
;   18.13/18.14/18.15 车辆无战斗力、无控制区，邻敌即被缴获/摧毁（掷骰）；
;   18.16 不能移开车辆；18.17 辎重车属于编制；
;   18.2 辎重车补给（18.21–18.23）；
;   18.32 架设限制；18.33 过浮桥消耗；18.35 缴获浮桥。
;
; ============================================================
  ; 规则 r18.3.1.1
  (:action deploy-pontoon
    :parameters (?p - unit ?h1 ?h2 - hex ?e - edge)
    :precondition (and
      (phase-move)
      (pontoon ?p)
      (at ?p ?h1)
      (vehicle-side ?p)
      (edge ?e ?h1 ?h2)
      ; 18.32：不能延伸进敌方所在格（但可架进敌方控制区）
      (not (enemy-occupied ?h1))
      (not (enemy-occupied ?h2))
      ; 18.32：任一端不能在坡底格，除非该格有道路或小径
      (or (not (slope-bottom ?h1)) (road-hex ?h1))
      (or (not (slope-bottom ?h2)) (road-hex ?h2))
      ; 18.32：不能在雪暴、霜冻或下雪天气架设
      (not (snowstorm))
      (not (frost))
      (not (snow))
      ; 18.32：浮桥车不能带道路行军标记
      (not (road-march ?p))
    )
    :effect (and
      (not (at ?p ?h1))
      (not (vehicle-side ?p))
      (deployed ?p ?e)
      (blocked ?e)               ; 架设后到下一己方回合开始前不能通过
    )
  )

  ; ---------- r18.34：收起浮桥车 ----------
  ; 规则 r18.3.4.1
  (:action restore-pontoon
    :parameters (?p - unit ?e - edge ?h - hex ?h2 - hex)
    :precondition (and
      (phase-command)
      (deployed ?p ?e)
      (edge ?e ?h ?h2)
      ; 18.34：若一端在敌方控制区，放到另一端
      (not (ezoc__vehicles ?h))
    )
    :effect (and
      (not (deployed ?p ?e))
      (not (blocked ?e))
      (at ?p ?h)
      (vehicle-side ?p)
    )
  )

; ============================================================
; 接口与边界：
;   18.11 车辆移动：MP 4、骑兵消耗、可道路行军；泥泞/雷暴/雪暴回合全地形
;     消耗加倍——7 的接口。
;   18.12 车辆移动限制：不能进坡底（除道路/小径）、不能堆叠、不能进敌方
;     控制区、辎重车不能过河/溪流（除非桥/浮桥）、不能过损坏桥梁——7
;     的车辆版 move 前置。
;   18.13/18.14：车辆无战斗力、无控制区；与敌方战斗单位相邻时掷骰：
;     1-3 缴获（浮桥车 18.35、辎重车 18.23）、4-6 摧毁；架设浮桥一端被己方
;   18.15 被摧毁车辆移出游戏（永久消灭栏），不能重组。
;   18.16 不能移开车辆；若车辆所在格是己方单位唯一撤退格，车辆被摧毁，
;     撤退单位/堆叠消灭（等待回复栏）。
;   18.17 辎重车属于算子所印编制；浮桥车不属于任何编制。
;   18.21 辎重车补给：为本编制所有单位以及另一个编制的一个堆叠提供补给；
;     无专用辎重车的单位可追溯到任意辎重车，每个堆叠需要不同辎重车——
;     17 的接口（train-of / 分配约束）。
;   18.22 丢失辎重：该编制只有一个堆叠能追溯补给到另一辆辎重车。
;   18.23 缴获辎重：缴获方 +2 VP；若断补单位缴获敌方辎重车，缴获方及与
;     辎重车相邻的所有单位移除断补标记。
;   18.32 架设限制已写；18.33 过浮桥消耗（溪流 +1、河流 +2、已有桥/浮桥 +0）
;     是 7 的代价修正；18.35 缴获完好浮桥可收为浮桥车再次使用。
; ============================================================

  ; ============================================================
  ; 【reinforcements】
  ; ============================================================
; ============================================================
; 《拿破仑的孤注一掷》19 增援 —— PDDL 2.1（数值流）
;
; 19 只有一条动作型规则：
;   r19.1 增援进场（a = <enter-reinforcement>，己方指挥移动环节）
; 19.21 的堆叠进场代价、19.22 的道路行军进场代价、19.23 的过剩堆叠等待
; 都是进场动作的代价/前置；19.1 的隐藏、接受指挥、有补给、轻骑兵拆分侦骑
; 是进场后的状态与 8/16 的接口。
;
; 进场格、进场回合由剧本给定；进场代价用 hex-cost 与 entry-surcharge：
; 同一回合同一格每多进一个单位/堆叠，surcharge +1（19.22；19.21 的“支付
; 先前堆叠的消耗”是同一思想的堆叠版，此处从简为 +1 递进）。
; ============================================================
  ; 规则 r19.1.1
  (:action enter-reinforcement
    :parameters (?u - unit ?h - hex)
    :precondition (and
      (phase-command-move)
      (reinforcement ?u)
      (off-map ?u)
      (= (turn) (arrival-turn ?u))          ; 按剧本回合进场
      (entry-hex ?u ?h)                     ; 按剧本进场格
      (>= (mp ?u) (+ (hex-cost ?h) (entry-surcharge ?h)))
    )
    :effect (and
      (not (off-map ?u))
      (at ?u ?h)
      (decrease (mp ?u) (+ (hex-cost ?h) (entry-surcharge ?h)))
      (increase (entry-surcharge ?h) 1)     ; 同回合后续单位/堆叠多花 1
      (accepted ?u)                         ; 19.1：进场回合接受指挥
      (in-supply__reinforcements ?u)                        ; 19.1：保持有补给到下次检定
      (hidden ?u)                           ; 19.1：进场时隐藏
    )
  )

; ============================================================
; 接口与边界：
;   19.1：增援在指挥移动环节进场，可在进场回合自由移动、接触敌方；可置于
;     “行军命令”下（20.3）；进场回合接受指挥、有补给，直到下次补给检定；
;     轻骑兵可作为战斗单位进场，也可拆分为侦骑进场（16.11 的变体）。
;   19.21 堆叠进场：同回合到达同格的多个战斗单位在满足堆叠限制时作为堆叠
;     进场；超出限制时，每个后续堆叠支付自身进入格的消耗，以及此前每个
;     堆叠的消耗。本域的 entry-surcharge 是 +1 递进（19.22 的模型）；
;     19.21 的“支付先前堆叠的消耗”需把 entry-surcharge 改为“累加先前
;     堆叠的 hex-cost 之和”，属问题文件的数值。
;   19.22 道路行军进场：每个单位占一个空格；第一个付第一格道路消耗；同回合
;     同格后续每个单位/堆叠比前一个多花 1；将领跟随本编制第一个堆叠进场，
;     辎重车在该编制最后到达单位之后进场——本域只写 +1 递进，将领/辎重车
;     的进场顺序属剧本/链的接口。
;   19.23 过剩堆叠：移动点数不足的堆叠在地图外等待后续回合；进场时仍接受
;     指挥。precondition 的 mp >= cost 已表达“不足则不能进场”。
; ============================================================

  ; ============================================================
  ; 【march-orders】
  ; ============================================================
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

  ; ============================================================
  ; 【morale】
  ; ============================================================
; ============================================================
; 《拿破仑的孤注一掷》21 士气低落 —— PDDL 2.2（派生谓词）
;
; 21 没有原子动作：
;   21 是士气低落状态的定义（三个触发），
;   21.1 是伤亡程度标记与士气低落等级，
;   21.2 是影响（主动值 -1、不能推进/冲锋、炮击 1R 可退、重组掷骰），
;   21.3 是从士气低落中重整（重组降低标记、低于等级即恢复）。
; 所以 E=T=∅；代码是 low-morale / low-morale-unit 的派生。
;
; 关键：low-morale 由“伤亡标记 >= 士气低落等级”派生，重组（22.2）降低
; 标记后自动恢复；脱离补给与解除行军命令是单位级触发，用 low-morale-unit
; 的析取项表达。
; ============================================================
  (:derived (low-morale-formation ?f - formation)
    (>= (casualty-marker ?f) (morale-level ?f)))

  ; 21 的三个触发：编制低士气、断补（17.2）、解除行军命令（20.23）
  (:derived (low-morale-unit ?u - unit)
    (or
      (exists (?f - formation)
        (and (formation-of ?u ?f) (low-morale-formation ?f)))
      (out-of-supply ?u)
      (canceled-order ?u)))

; ============================================================
; 21.2 的影响（接口，不写成动作）：
;   主动值：低士气的军官/战斗单位 AV -1（例外：回复 22.12）——6.3/12.2 的
;     AV 取值时判断 low-morale-unit。
;   移动：不影响移动；将领与战斗单位可用道路行军、可接受行军命令。
;   战斗：不能战后推进；骑兵不能冲锋；城堡中的低士气单位不获得 15.22 的
;     增益；低士气单位被消灭时移除其低士气标记——12.4/14.2/15.22 的接口。
;   炮击：承受 1R 结果（13.38）时可撤退 1 格——13.38 的接口。
;   重组：重组时当前玩家必须为低士气编制的每个战斗单位掷骰（22.23-3），
;     5 或 6 则该单位永久消灭；若该编制本回合接受了全体撤退，+1 骰点；
;   21.1 说明：出现在战斗中的单位少于 3 个的编制，只会因缺补给而低士气。
;   21.3：被消灭单位重组时，伤亡标记减少其完整（非减损）战斗力格数；
;     再次被消灭则增加同样格数；低于等级即恢复并移除标记；作为伤亡标记
;     的单位在该编制其余单位全部回复后才能重组。
; ============================================================

  ; ============================================================
  ; 【recovery】
  ; ============================================================
; ============================================================
; 《拿破仑的孤注一掷》22 回复与重组 —— PDDL 2.1 + PPDDL
;
; 22 有两条动作型规则：
;   r22.12 回复（a = <recover-unit>，回复环节，主动性检定）
;   r22.22 重组（a = <reorganize>，重组环节，将领把已回复单位带回地图）
; 22.13 夜晚自动回复是自动事件（不是可选动作）；
; 22.23/22.24/22.25 是重组的限制、军官标记与侦骑返回。
; ============================================================
  ; 规则 r22.1.2.1
  (:action recover-unit
    :parameters (?u - unit)
    :precondition (and
      (phase-recovery)
      (waiting ?u)
      (not (night))                     ; 夜晚用 22.13 的自动回复
    )
    :effect (probabilistic
      (/ (av ?u) 6)
      (and (not (waiting ?u)) (recovered ?u) (reduced ?u))
      (- 1 (/ (av ?u) 6))
      (waiting ?u)
    )
  )

  ; ---------- 22.23/22.24 的派生：谁能重组谁、谁不脱离指挥 ----------
  ; 22.23：军官仅能重组其编制的单位；统帅可以重组在其指挥范围内的军官
  ;   对应的己方编制的单位（术语表把统帅写成“任意单位”，与 22.23 不一致，
  ;   本域以正文 22.23 为准）。
  ; 22.24：统帅和统帅—军官在重组时不脱离指挥。
  (:derived (is-commander ?l - leader)
    (or (exists (?c - commander) (= ?c ?l))
        (exists (?co - commander-officer) (= ?co ?l))))

  (:derived (can-reorganize ?l - leader ?u - combat-unit)
    (or
      ; 军官：本编制单位
      (exists (?o - officer) (and (= ?o ?l) (same-org ?u ?o)))
      ; 统帅/统帅—军官：指挥范围内军官对应的己方编制单位
      (and (is-commander ?l)
           (exists (?o - officer) (and (in-range4 ?l ?o) (same-org ?u ?o))))))

  ; ---------- r22.22：重组 ----------
  ; 每个符合条件的将领可带回 2 个战斗单位（加最多 3 个侦骑）；
  ; 22.23：将领在敌方控制区不能重组；军官仅能重组本编制单位；
  ; 22.24：尝试重组的军官放脱离指挥标记，直到下一个己方指挥环节
  ;        （侦骑例外；统帅/统帅—军官不脱离指挥）。
  ; 规则 r22.2.2.1
  (:action reorganize
    :parameters (?l - leader ?h - hex ?u1 ?u2 - combat-unit)
    :precondition (and
      (phase-reorg)
      (at ?l ?h)
      (not (ezoc__recovery ?h))
      (recovered ?u1)
      (recovered ?u2)
      (not (= ?u1 ?u2))
      (can-reorganize ?l ?u1)
      (can-reorganize ?l ?u2)
    )
    :effect (and
      (not (recovered ?u1))
      (at ?u1 ?h)
      (not (recovered ?u2))
      (at ?u2 ?h)
      ; 22.24：统帅与统帅—军官不脱离指挥
      (when (not (is-commander ?l)) (ooc ?l))
    )
  )

; ============================================================
; 接口与边界：
;   22.13 夜晚自动回复：夜晚 AM 回合的己方回复环节开始时，把所有仍在等待
;     回复单位栏的战斗单位翻到减损面并移到已回复区——自动事件，不写成
;     可选动作；可用 PDDL+ 事件或链的阶段结算表达。
;   22.23 限制：将领在敌方控制区不能重组；军官仅能重组本编制；统帅可在
;     指挥范围内重组军官对应的单位（can-reorganize）；低士气编制的单位
;     重组时有被消灭风险（仍为接口）。
;     术语表 28 页把统帅写成“可以重组任意单位”，与正文 22.23 不一致；
;     本域以 22.23 为准。
;   22.24：军官重组不必接受指挥，但每次尝试后放脱离指挥标记直到下一个
;     己方指挥环节（侦骑例外）；统帅与统帅—军官重组时不脱离指挥
;     （is-commander）。
;   22.25：战斗中被消灭的侦骑放等待回复单位栏的未回复区；侦察中被消灭的
;     按侦察表放置。战斗力减损的轻骑兵单位没有侦骑值，减损后不能放侦骑。
;   22.22 的“每个将领 2 个战斗单位 + 最多 3 个侦骑”：本动作取 2 个战斗
;     单位；侦骑需另加参数或另写变体。
; ============================================================

  ; ============================================================
  ; 【weather】
  ; ============================================================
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

  ; ============================================================
  ; 【cards】
  ; ============================================================
; ============================================================
; 《拿破仑的孤注一掷》24 加入卡牌 —— PDDL 2.1
;
; 24 有一条动作型规则：
;   r24.35/24.36 打出卡牌（a = <play-card>）
; 24.31–24.33 的抓牌是自动的（从牌堆顶抓），不是玩家可选动作；
; 24.4 的卡牌移动力、24.5 的模式卡、24.6/24.7 的卡牌类型是动作的效果/数据。
;
; 卡牌本身是数据：类型、移动力（步/骑）、胜利点数、事件，用静态谓词/函数
; 表示；play-card 只做“打出 + 应用移动力 + 计分 + 标记”，事件效果按卡牌
; 类型另加条件效果（本域给出骨架）。
; ============================================================
  ; 规则 r24.3.5.1
  (:action play-card
    :parameters (?c - card ?s - side)
    :precondition (and
      (in-hand ?c ?s)
      (not (played ?c))
      (or
        (phase-card)
        (and (phase-combat) (card-type ?c tactical)))
    )
    :effect (and
      (played ?c)
      ; 24.37：效果持续到下一个己方卡牌环节（帧条件由链维护）
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (increase (score ?s) (vp ?c))
      ; 24.38：长期生效卡（★）放地图边缘，效果持续到结束
      (when (long-term ?c) (not (discarded ?c)))
    )
  )

  ; ---------- 24.52：打出模式卡（第一回合，按点数升序） ----------
  ; 规则 r24.5.2.1
  (:action play-mode-card
    :parameters (?c - card ?s - side)
    :precondition (and
      (phase-card)
      (in-hand ?c ?s)
      (card-type ?c mode)
      (not (played ?c))
    )
    :effect (and
      (played ?c)
      (increase (score ?s) (vp ?c))
    )
  )

; ============================================================
; 接口与边界：
;   24.3 抓牌：卡牌环节从主牌堆顶抓牌，自动，不是可选动作；24.33 每人每个
;     己方卡牌环节必须打出 1 张（例外 24.36）。
;   24.4 卡牌移动力：`inf-mp`/`cav-mp` 是卡牌顶部 4/6 的值，打出后适用于
;     己方所有单位直到下一次抓牌；轻骑兵额外 +1；24.41 将领与侦骑始终用
;     算子印刷移动力，不受卡牌限制——7 的接口。
;   24.31 第一回合模式卡：双方从模式牌堆抓指定数量，先手先打、后手后打，
;     未使用的放一边移出游戏；24.52 按点数升序打出；24.53 最后一张模式卡
;     决定该方第一回合移动力。
;   24.36 战术卡：可在己方/敌方战斗阶段打出；在卡牌环节打出时用 4/6 移动力
;     并忽略事件。
;   24.37 生效回合：效果在被打出的阶段生效，持续到下一个己方卡牌环节；
;     24.38 长期生效卡（★）持续到游戏结束/被敌方视线发现/掷骰决定。
;   24.39 侦骑与将领：除非明确提到，侦骑与将领忽略卡牌指示；将领忽略模式卡
;     （卡 2“推迟开始”除外）。
;   24.23 弃牌与胜利点：使用后正面朝上放弃牌堆；每天结束记录当日打出的
;     胜利点数；夜晚 AM 结算净胜利点后洗回主牌堆；候补增援进场卡永久移出。
; ============================================================
)
