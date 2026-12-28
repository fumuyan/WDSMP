; probabilistic track：去 PDDL3 :constraints，保留 probabilistic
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
    :derived-predicates :probabilistic-effects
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
    move-double infantry-factor-low artillery-factor-low
    artillery-factor-adjacent-low bombard-mod-2 bombard-mod-1
    extinguishes-fire - effect-kind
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
    (can-reorganize-vedette ?l - leader ?v - vedette)
    (phase-command-start)
    (phase-recovery-start)
    (recon-eliminated ?v - vedette)
    (recovery-tested ?u - unit)
    (reorg-checked ?u - unit)
    (same-org-vedette ?v - vedette ?o - officer)
    (phase-reorg-start)
    (leader-at-risk ?l - leader)
    (no-vehicle-stack ?h - hex)
    (vehicle-blocked ?u - unit ?h - hex)
    (must-stop ?u - unit)
    (leader-blocked ?u - unit ?h - hex)
    (leader-retreat-pending ?l - leader)
    (phase-move-start)
    (trail-edge ?h1 ?h2 - hex)
    (no-pursuit ?a - unit)
    (guard-morale-pending ?f - formation)
    (guard-morale-done ?f - formation)
    (guard-morale-exempt ?f - formation)
    (phase-bombard-start)
    (bombarded-unit ?u - unit)
    (charged-unit ?u - unit)
    (castle-defense ?h - hex)
(mixed-vedette ?c - unit)
(phase-supply-check)
(supply-resolved ?s - side)
(train-formation ?t - train ?f - formation)
(train-serves ?t - train ?u - unit)
(train-supplies ?t - train ?u - unit)
(captured-by ?v - unit ?s - side)
(damaged-bridge ?h1 ?h2 - hex)
(pontoon-bridge ?h1 ?h2 - hex)
(pontoon-captured ?p - unit)
(train-captured ?v - unit)
(vehicle-captured ?v - unit)
(vehicle-destroyed ?v - unit)
(vehicle-move-blocked ?u - unit ?to - hex)
(vehicle-resolved ?v - unit)
(vehicle-terrain-blocked ?u - unit ?from - hex ?to - hex)
(blocked-entry ?h - hex)
(delayed ?u - unit)
(entry-open ?u - unit ?h - hex)
(entry-unblocked ?u - unit ?h - hex)
(phase-command-move-start)
(same-reinforcement-group ?u1 - unit ?u2 - unit)
(bridge-hex ?h - hex)
(general-retreat-bonus ?u - unit)
(general-retreat-exempt ?u - unit)
(leader-awake ?u - unit)
(map-edge ?h - hex)
(march-eligible ?u - unit)
(march-order-reached ?u - unit)
(night-move-allowed ?u - unit)
(pending-march-order ?u - unit ?h - hex)
(phase-day-start)
(phase-night-move-start)
(phase-turn-end)
(preset-order ?u - unit ?h - hex)
(retreat-target ?s - side ?h - hex)
(under-general-retreat ?u - unit ?h - hex)
(used-night-order ?s - side)
(used-start-order ?s - side)
(in-supply-normal ?u - unit ?s - side)
(card-mp-active ?s - side)
(fire-los-blocked ?h1 - hex ?h2 - hex)
(fire-bombard-forbidden ?h - hex)
(fire-charge-forbidden ?h - hex)
(fire-fortification-forbidden ?h - hex)
(fire-pontoon-forbidden ?h - hex)
(casualty-recorded ?u - unit)
(small-formation ?f - formation)
(artillery-factor-adjacent-low)
(artillery-factor-low)
(bombard-mod-1)
(bombard-mod-2)
(fire-arstar-to-melee ?h - hex)
(fire-move-plus-1 ?h - hex)
(infantry-factor-low)
(move-double)
(weather-extinguishes-fire)
(card-played ?s - side)
(combat-card-played ?s - side)
(in-deck ?c - card)
(phase-card-start)
(reward-card ?c - card)
(march-step-allowed ?u - unit ?from - hex ?to - hex)
(must-pre-retreat ?u - unit)
(phase-pre-retreat-end)
(entry-available ?h - hex)
(nearest-open-entry ?h0 - hex ?h - hex)
(march-order-target ?u - unit ?h - hex)
(march-route-step ?h - hex ?from - hex ?to - hex)
(first-round ?s - side)
(phase-card-end)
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
    (printed-av ?u - unit)
    (printed-mp ?u - unit)
(entry-prior-cost ?h - hex)
(general-retreat-turn ?s - side)
(victory-points ?s - side)
(full-strength-count ?u - unit)
(march-speed ?u - unit)
(entry-distance ?h1 - hex ?h2 - hex)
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

  ; 3.3：浮桥与辎重车不能与任何类型的单位堆叠（含其他车辆）
  (:derived (no-vehicle-stack ?h - hex)
    (not (exists (?u ?v - unit)
           (and (in ?u ?h) (in ?v ?h) (not (= ?u ?v))
                (or (pontoon ?u) (train ?u) (pontoon ?v) (train ?v))))))

  ; 3.21 / 3.22 / 3.23 / 3.24 的合取
  (:derived (stack-legal ?h - hex)
    (and
      (no-vehicle-stack ?h)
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
        (not (fortification ?h))
        (not (castle ?h)))))

  ; 敌方控制区
  (:derived (ezoc ?s - side ?h - hex)
    (exists (?s2 - side)
      (and (enemy ?s ?s2) (zoc ?s2 ?h))))

  ; 4.31：进入敌方控制区后必须停止（仅战斗单位/侦骑）
  (:derived (must-stop ?u - unit)
    (exists (?s - side ?h - hex)
      (and (at ?u ?h) (side-of ?u ?s) (ezoc ?s ?h)
           (or (exists (?c - combat-unit) (= ?c ?u))
               (exists (?v - vedette) (= ?v ?u))))))

  ; 4.32：车辆不能进入敌方控制区
  (:derived (vehicle-blocked ?u - unit ?h - hex)
    (and (exists (?v - vehicle) (= ?v ?u))
         (exists (?s - side) (and (side-of ?u ?s) (ezoc ?s ?h)))))

  ; 4.32：将领不能进入敌方控制区，除非该格有己方战斗单位
  (:derived (leader-blocked ?u - unit ?h - hex)
    (and (exists (?l - leader) (= ?l ?u))
         (exists (?s - side)
           (and (side-of ?u ?s) (ezoc ?s ?h)
                (not (exists (?c - combat-unit)
                       (and (at ?c ?h) (side-of ?c ?s))))))))

  ; 4.4：战斗阶段末，处于敌方控制区的当前玩家战斗单位必须已进攻；
  ;      位于己方控制区中的敌方战斗单位必须已被进攻（例外 10.31 / 10.2）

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
  ; ---------- 5.51：未与己方单位堆叠的将领被俘检定 ----------
  ; leader-at-risk 由 12.3/13.x 等触发条件置真（相邻敌方战斗单位且其控制区覆盖该格，
  ; 或作为炮击目标且炮击取得相应结果）；此处执行 1–5 移开 / 6 被俘。
  (:action leader-capture-check
    :parameters (?l - leader ?h ?to - hex)
    :precondition (and
      (leader-at-risk ?l)
      (at ?l ?h)
      (not (captured ?l))
    )
    :effect (probabilistic
      (/ 5 6)
      (and (not (at ?l ?h)) (at ?l ?to) (not (leader-at-risk ?l)))
      (/ 1 6)
      (and (not (at ?l ?h)) (off-map ?l) (captured ?l) (not (leader-at-risk ?l)))
    )
  )

  ; ---------- 5.42：与己方战斗单位堆叠的将领撤退检定（5/6 随堆叠撤退，1/6 被俘） ----------
  (:action leader-retreat-check
    :parameters (?l - leader ?h ?to - hex)
    :precondition (and
      (leader-retreat-pending ?l)
      (at ?l ?h)
      (not (captured ?l))
    )
    :effect (probabilistic
      (/ 5 6)
      (and (not (at ?l ?h)) (at ?l ?to) (not (leader-retreat-pending ?l)))
      (/ 1 6)
      (and (not (at ?l ?h)) (off-map ?l) (captured ?l) (not (leader-retreat-pending ?l)))
    )
  )

  ; ---------- 5.52：替代军官在两回合后的指挥阶段开始返回 ----------
  (:action leader-returns
    :parameters (?l - leader ?h - hex)
    :precondition (and
      (off-map ?l)
      (not (captured ?l))
      (not (is-commander ?l))
      (= (turn) (return-turn ?l))
      (exists (?u - combat-unit ?h2 - hex)
        (and (at ?u ?h2)
             (or (= ?h2 ?h) (adjacent ?h2 ?h))
             (or (is-commander ?l)
                 (exists (?o - officer) (and (= ?o ?l) (same-org ?u ?o))))))
    )
    :effect (and
      (not (off-map ?l))
      (at ?l ?h)
      (decrease (av ?l) 1)
    )
  )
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
  (:derived (is-commander ?l - leader)
    (or (exists (?c - commander) (= ?c ?l))
        (exists (?co - commander-officer) (= ?co ?l))))

  ; 6.2：新的己方指挥环节开始时重置上一回合的“接受指挥/脱离指挥/已检定”
  (:action begin-command-phase
    :parameters ()
    :precondition (phase-command-start)
    :effect (and
      (not (phase-command-start))
      (forall (?x - object) (not (in-command ?x)))
      (forall (?x - object) (not (out-of-command ?x)))
      (forall (?o - unit) (not (checked ?o)))
      (forall (?u - unit) (not (passed ?u)))
      (forall (?u - unit) (not (failed ?u)))
      (forall (?o - unit) (not (reorg-ooc ?o)))
    )
  )

  ; 规则 r6.1.1
  (:action assign-command-points
    :parameters (?l - leader ?o - officer ?u - command-target)
    :precondition (and
      (phase-command)
      (is-commander ?l)
      (>= (cp ?l) 1)
      (in-range4 ?l ?o)
      (in-range4 ?l ?u)
      (not (in-command ?o))
      (not (reorg-ooc ?o))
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
      (exists (?o - officer ?c - combat-unit)
        (and (officer ?o) (in-command ?o) (= ?c ?u)
             (same-org ?c ?o) (in-range3 ?o ?c)))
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
      (is-commander ?l)
      (>= (cp ?l) 1)
      (in-range4 ?l ?o)
      (in-range4 ?l ?u)
      (not (in-command ?o))
      (not (reorg-ooc ?o))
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
    :parameters (?o - officer)
    :precondition (and
      (officer ?o)
      (phase-command)
      (not (in-command ?o))
      (not (checked ?o))
      (not (reorg-ooc ?o))
      (not (low-morale-unit ?o))
    )
    :effect (probabilistic
      (/ (av ?o) 6)
      (and (in-command ?o) (checked ?o) (not (out-of-command ?o))
           (forall (?s - combat-unit)
             (when (and (same-org ?s ?o) (in-range3 ?o ?s))
               (and (in-command ?s) (not (out-of-command ?s))))))
      (- 1 (/ (av ?o) 6))
      (and (out-of-command ?o) (checked ?o))
    )
  )

  ; 21.2：低士气军官的主动性检定 AV -1
  (:action officer-check-low-morale
    :parameters (?o - officer)
    :precondition (and
      (officer ?o)
      (phase-command)
      (not (in-command ?o))
      (not (checked ?o))
      (not (reorg-ooc ?o))
      (low-morale-unit ?o)
    )
    :effect (probabilistic
      (/ (- (av ?o) 1) 6)
      (and (in-command ?o) (checked ?o) (not (out-of-command ?o))
           (forall (?s - combat-unit)
             (when (and (same-org ?s ?o) (in-range3 ?o ?s))
               (and (in-command ?s) (not (out-of-command ?s))))))
      (- 1 (/ (- (av ?o) 1) 6))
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
      (not (low-morale-unit ?u))
      (not (exists (?o - officer)
             (and (officer ?o) (checked ?o) (same-org ?u ?o) (in-range3 ?o ?u))))
    )
    :effect (probabilistic
      (/ (av ?u) 6)
      (passed ?u)
      (- 1 (/ (av ?u) 6))
      (failed ?u)
    )
  )

  ; 21.2：低士气战斗单位的主动性检定 AV -1
  (:action unit-check-low-morale
    :parameters (?u - combat-unit)
    :precondition (and
      (phase-active-move)
      (out-of-command ?u)
      (low-morale-unit ?u)
      (not (exists (?o - officer)
             (and (officer ?o) (checked ?o) (same-org ?u ?o) (in-range3 ?o ?u))))
    )
    :effect (probabilistic
      (/ (- (av ?u) 1) 6)
      (passed ?u)
      (- 1 (/ (- (av ?u) 1) 6))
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
  ; 7.2：阶段开始时移动力重置为印刷值、moved 清零（未用移动力作废）
  (:action begin-move-phase
    :parameters ()
    :precondition (phase-move-start)
    :effect (and
      (not (phase-move-start))
      (forall (?u - unit) (assign (mp ?u) (printed-mp ?u)))
      ; 24.4/24.41：卡牌移动力覆盖印刷值；将领、侦骑、乘骑侦察兵除外；
      ; 轻骑兵在卡牌骑兵移动力上再 +1；夜间由 20.41 的夜间移动力接管。
      (forall (?u - unit ?s - side)
        (when (and (card-mp-active ?s) (side-of ?u ?s) (active ?s)
                   (not (night)) (not (leader ?u)) (not (vedette ?u))
                   (infantry ?u))
          (assign (mp ?u) (side-inf-mp ?s))))
      (forall (?u - unit ?s - side)
        (when (and (card-mp-active ?s) (side-of ?u ?s) (active ?s)
                   (not (night)) (not (leader ?u)) (not (vedette ?u))
                   (cavalry ?u) (light-cavalry ?u))
          (assign (mp ?u) (+ (side-cav-mp ?s) 1))))
      (forall (?u - unit ?s - side)
        (when (and (card-mp-active ?s) (side-of ?u ?s) (active ?s)
                   (not (night)) (not (leader ?u)) (not (vedette ?u))
                   (cavalry ?u) (not (light-cavalry ?u)))
          (assign (mp ?u) (side-cav-mp ?s))))
      ; 20.22：行军命令下按最慢单位速度；问题数据给出每单位/部队的行军速度
      (forall (?u - unit)
        (when (march-order ?u)
          (assign (mp ?u) (march-speed ?u))))
      (forall (?u - unit) (not (moved ?u)))
    )
  )

  ; 规则 r7.1.1
  (:action move-one-hex
    :parameters (?u - unit ?from ?to - hex)
    :precondition (and
      (phase-move)
      (at ?u ?from)
      (not (must-stop ?u))
      (not (leader-blocked ?u ?to))
      (not (vehicle-blocked ?u ?to))
      (not (vehicle-move-blocked ?u ?to))
      (not (vehicle-terrain-blocked ?u ?from ?to))
      (adjacent ?from ?to)
      (may-move ?u)
      (night-move-allowed ?u)
      (march-step-allowed ?u ?from ?to)
      (not (enemy-occupied ?to))
      (not (road-edge ?from ?to))        ; 道路格走 move-road-*（7.52）
      (not (trail-edge ?from ?to))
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
      (not (must-stop ?u))
      (not (leader-blocked ?u ?to))
      (not (vehicle-blocked ?u ?to))
      (not (vehicle-move-blocked ?u ?to))
      (not (vehicle-terrain-blocked ?u ?from ?to))
      (adjacent ?from ?to)
      (or (road-edge ?from ?to) (trail-edge ?from ?to))
      (not (road-march ?u))
      (may-move ?u)
      (night-move-allowed ?u)
      (march-step-allowed ?u ?from ?to)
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
      (not (must-stop ?u))
      (not (leader-blocked ?u ?to))
      (not (vehicle-blocked ?u ?to))
      (not (vehicle-move-blocked ?u ?to))
      (not (vehicle-terrain-blocked ?u ?from ?to))
      (adjacent ?from ?to)
      (road-edge ?from ?to)
      (road-march ?u)
      (may-move ?u)
      (night-move-allowed ?u)
      (march-step-allowed ?u ?from ?to)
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
      (not (must-stop ?u))
      (not (leader-blocked ?u ?to))
      (not (vehicle-blocked ?u ?to))
      (not (vehicle-move-blocked ?u ?to))
      (not (vehicle-terrain-blocked ?u ?from ?to))
      (adjacent ?from ?to)
      (may-move ?u)
      (night-move-allowed ?u)
      (march-step-allowed ?u ?from ?to)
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
        (not (blocked-edge ?h1 ?h2))
        ; 23.13/23.15：天气把视线降到相邻格；着火格阻挡视线
        (not (los-adjacent))
        (not (fire-los-blocked ?h1 ?h2)))))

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

  ; 8.3：驱逐（9.0）时，仅展示相关单位
  (:event reveal-expelled
    :parameters (?u - unit)
    :precondition (and (hidden ?u) (expelled ?u) (phase-move))
    :effect (and (not (hidden ?u)) (revealed ?u))
  )

  ; 8.3：撤退或战后推进到敌方控制区时，仅展示双方的相邻单位
  (:event reveal-retreat-advance
    :parameters (?u - unit ?s - side ?h - hex)
    :precondition (and
      (hidden ?u) (at ?u ?h) (side-of ?u ?s)
      (or (retreat-pending ?u) (advance-pending ?u))
      (ezoc ?s ?h) (phase-move)
    )
    :effect (and (not (hidden ?u)) (revealed ?u))
  )

  ; 8.3：移动阶段进入敌方控制区时，先展示该格内己方轻骑兵/侦骑（侦察表部分为概率数据）
  (:event reveal-recon
    :parameters (?u - unit ?s - side ?h - hex)
    :precondition (and
      (hidden ?u) (at ?u ?h) (side-of ?u ?s)
      (phase-move) (ezoc ?s ?h)
      (or (light-cavalry ?u) (vedette ?u))
    )
    :effect (and (not (hidden ?u)) (revealed ?u))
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
      (active ?s)
      (not (side-of ?d ?s))              ; 敌方
      (not (vedette ?u))                 ; 9.14：侦骑不能尝试驱逐
      (>= (mp ?u) (move-cost ?he))       ; 9.11：先支付敌方格的消耗
      (< (expelled-count ?d) 2)          ; 9.21：同一单位最多被驱逐 2 次
    )
    :effect (and
      (decrease (mp ?u) (move-cost ?he))
      ; 9.12：双方展示相关单位
      (not (hidden ?u)) (revealed ?u)
      (not (hidden ?d)) (revealed ?d)

      ; 成功：对侦骑总是成功；否则战斗力比 >= 5:1
      (when
        (or (vedette ?d)
            (>= (/ (attack-strength ?u) (defense-strength ?h ?s)) 5))
        (and
          (not (at ?u ?h))
          (at ?u ?he)                    ; 进入空出的格
          (retreat-pending ?d)           ; 12.3 的撤退 2 格
          (assign (retreat-distance ?d) 2)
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
  ; 16.26：与敌相邻且未与己方战斗单位同格的侦骑必须战前撤退
  (:derived (must-pre-retreat ?u - unit)
    (exists (?h - hex ?s - side)
      (and
        (at ?u ?h)
        (vedette ?u)
        (side-of ?u ?s)
        (exists (?e - unit ?he - hex)
          (and (at ?e ?he) (not (side-of ?e ?s)) (adjacent ?h ?he)))
        (not (exists (?c - combat-unit)
               (and (at ?c ?h) (side-of ?c ?s) (not (= ?c ?u))))))))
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
      ; 16.26：敌方侦骑不能阻止敌方部队使用战前撤退，故用非侦骑控制区
      (ezoc-nonvedette ?s ?h)
      ; 10.21：骑兵、炮兵；16.26：与敌接触且未与己方战斗单位堆叠的侦骑
      (or (cavalry ?u) (artillery ?u) (vedette ?u))
      (not (pre-retreat-done ?u))  ; 同一回合只能一次
      (not (ezoc-nonvedette ?s ?to)) ; 撤退必须离开敌方控制区（10.21）
    )
    :effect (and
      (not (at ?u ?h))
      (at ?u ?to)
      (pre-retreat-done ?u)
    )
  )

  ; 10.21/16.26：骑兵或侦骑可一次退 1 或 2 格；这里给两格版本。
  ; 只能进入不在敌方（非侦骑）控制区中的格；中间格也不能在敌方控制区。
  (:action pre-battle-retreat-2
    :parameters (?u - unit ?h ?mid ?to - hex ?s - side)
    :precondition (and
      (phase-combat-start)
      (at ?u ?h)
      (adjacent ?h ?mid)
      (adjacent ?mid ?to)
      (side-of ?u ?s)
      (ezoc-nonvedette ?s ?h)
      (or (cavalry ?u) (vedette ?u))
      (not (pre-retreat-done ?u))
      (not (ezoc-nonvedette ?s ?mid))
      (not (ezoc-nonvedette ?s ?to))
    )
    :effect (and
      (not (at ?u ?h))
      (at ?u ?to)
      (pre-retreat-done ?u)
    )
  )

  ; 16.26 / 12.34：必须战前撤退的侦骑若没有可退入的非敌方控制区格，
  ; 立即被消灭（由 22.25 转入等待回复栏）。
  (:action pre-retreat-eliminate
    :parameters (?u - unit ?h - hex ?s - side)
    :precondition (and
      (must-pre-retreat ?u)
      (at ?u ?h)
      (side-of ?u ?s)
      (not (exists (?to - hex)
             (and (adjacent ?h ?to) (not (ezoc-nonvedette ?s ?to)))))
    )
    :effect (and
      (not (at ?u ?h))
      (eliminated ?u)
      (pre-retreat-done ?u)
    )
  )

  ; ---------- r10.3：划定战斗 ----------
  ; 10.31 的“所有接触单位都必须被进攻/炮击”是阶段末约束；
  ; 10.33 的多格战斗（最多 6 个进攻堆叠、堆叠整体进攻）在此从简为
  ; 单位对单位的 declared，堆叠合并由 12 的战斗力聚合处理。
  ; 规则 r10.3.1.1
  (:action declare-attack
    :parameters (?a - unit ?d - unit ?ha ?hd - hex)
    :precondition (and
      (phase-combat)
      (at ?a ?ha)
      (at ?d ?hd)
      (in-contact ?a ?d)
      (not (road-march ?a))
      (not (charged-unit ?a))
      ; 16.24：侦骑是非战斗单位，不能进攻或防御
      (not (vedette ?a))
      (not (vedette ?d))
      ; 18.13：车辆无战斗力，不能进攻或防御
      (not (vehicle ?a))
      (not (vehicle ?d))
      ; 10.32：无桥不能进攻未冻结河流对岸（冻结或有桥可进攻）
      (or (not (river-edge ?ha ?hd))
          (frozen-edge ?ha ?hd)
          (bridge-edge ?ha ?hd))
      (not (declared ?a ?d))
    )
    :effect (and
      (declared ?a ?d)
      (engaged ?a ?d)
      ; 10.32：有桥可进攻但不能追击
      (when (bridge-edge ?ha ?hd) (no-pursuit ?a))
    )
  )

  ; ---------- r10.4：战斗结算（掷 D6） ----------
  ; 步骤 1 的战斗力比与 11 地形修正、步骤 2 的查表属 11/12；
  ; 本动作只掷骰，结果由 12 的 apply-crt 消费 (die ?d)。
  ; 规则 r10.4.1
  (:action resolve-combat
    :parameters (?a - unit ?d - unit)
    :precondition (and
      (declared ?a ?d)
      (engaged ?a ?d)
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
  ; 16.26：战前撤退步骤结束时，必须撤退的侦骑只能处于已退妥或已消灭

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

  ; 11.3：押上近卫步兵进攻且结果 Ae/Ar/Ex -> 其编制士气永久 -4
  (:action guard-morale-penalty
    :parameters (?f - formation)
    :precondition (and
      (phase-combat)
      (guard-morale-pending ?f)
      (not (guard-morale-done ?f))
      (not (guard-morale-exempt ?f))
    )
    :effect (and
      (decrease (morale ?f) 4)
      (not (guard-morale-pending ?f))
      (guard-morale-done ?f)
    )
  )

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

  ; ---------- r12.2：近战（Sk） ----------
  ; 双方各掷一颗骰，1-2 +0、3-4 +1、5-6 +2，加到“领军”单位主动值上，
  ; 再查近战表。这里用 melee 表 + 概率效果；36 支由表生成。
  ; 规则 r12.2.1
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
      (decrease (retreat-distance ?u) 1)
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
  ; 13.1：炮击阶段开始时清除本阶段的逐单位炮击/逐格炮击标记
  (:action begin-bombard-phase
    :parameters ()
    :precondition (phase-bombard-start)
    :effect (and
      (not (phase-bombard-start))
      (forall (?u - unit) (not (bombarded-unit ?u)))
      (forall (?h - hex) (not (bombarded ?h)))
    )
  )

  ; 规则 r13.3.1.1
  (:action bombard
    :parameters (?u - unit ?h ?ht - hex ?c - column ?d - roll ?res - result)
    :precondition (and
      (phase-bombard)
      (not (bombard-forbidden))
      (not (fire-bombard-forbidden ?h))
      (not (fire-bombard-forbidden ?ht))
      (artillery ?u)
      (at ?u ?h)
      (enemy-occupied ?ht)
      ; 13.2：距离 2 或 3 格（跨无桥未冻结河流的炮击例外，未展开）
      (or (= (distance ?h ?ht) 2) (= (distance ?h ?ht) 3)
          (and (river-edge ?h ?ht) (not (frozen-edge ?h ?ht)) (not (bridge-edge ?h ?ht))))
      ; 13.34：视线
      (los ?h ?ht)
      ; 13.32：炮兵在果园/树林中不能炮击
      (not (woods ?h)) (not (orchard ?h))
      ; 13.32/13.33：果园、树林、城堡不能炮击；相邻不能炮击；3 格目标不能在城镇
      (not (woods ?ht))
      (not (orchard ?ht))
      (not (castle ?ht))
      (not (and (= (distance ?h ?ht) 3) (town ?ht)))
      (not (adjacent ?h ?ht))
      ; 13.32：道路行军不能炮击
      (not (road-march ?u))
      (not (bombarded-unit ?u))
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
      (bombarded-unit ?u)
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
      (not (bombard-forbidden))
      (not (fire-bombard-forbidden ?h))
      (not (fire-bombard-forbidden ?ht))
      (artillery ?u)
      (at ?u ?h)
      (enemy-occupied ?ht)
      (or (= (distance ?h ?ht) 2) (= (distance ?h ?ht) 3))
      (los ?h ?ht)
      (not (bombarded ?ht))
      (not (bombarded-unit ?u))
      (bomb-table ?c ?d ?res)
    )
    :effect (and
      (bombarded ?ht)
      (bombarded-unit ?u)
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
      (leader ?u)
      (not (low-morale-unit ?u))
    )
    :effect (probabilistic
      (/ (av ?u) 6)
      (and (not (bomb-result ?ht Dr)) (bomb-result ?ht R1))
      (- 1 (/ (av ?u) 6))
      (bomb-result ?ht Dr)
    )
  )

  ; 21.2：低士气领军单位的坚守阵地检定 AV -1
  (:action hold-ground-low-morale
    :parameters (?u - unit ?ht - hex)
    :precondition (and
      (bomb-result ?ht Dr)
      (at ?u ?ht)
      (leader ?u)
      (low-morale-unit ?u)
    )
    :effect (probabilistic
      (/ (- (av ?u) 1) 6)
      (and (not (bomb-result ?ht Dr)) (bomb-result ?ht R1))
      (- 1 (/ (- (av ?u) 1) 6))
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

  ; 15.22：城堡防御修正生效（城堡有效且并非全部守军士气低落）
  (:derived (castle-defense ?h - hex)
    (and (castle-active ?h)
         (exists (?u - unit) (and (at ?u ?h) (not (low-morale-unit ?u))))))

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
      ; 23.13/23.15：天气/着火格禁止构筑工事化阵地
      (not (fortification-forbidden))
      (not (fire-fortification-forbidden ?h))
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
; 16.13 从混合类型单位创建/恢复侦骑是这两条的变体，另立两个动作；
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
      (not (mixed-vedette ?c))
      (full-strength ?c)
      (not (reduced ?c))
      (at ?c ?h)
    )
    :effect (and
      ; 轻骑兵单位移出地图，放入完整战斗力放置栏
      (not (at ?c ?h))
      (in-pool ?c)
      ; 其所属侦骑从池中放到原位置（数量 = 侦骑值）
      (forall (?v - unit)
        (when (and (vedette ?v) (parent ?v ?c) (in-pool ?v))
          (and (not (in-pool ?v)) (at ?v ?h))))
    )
  )

  ; ---------- r16.12：再集结（移动环节，消耗 +1 MP） ----------
  ; 16.12：整个侦骑堆叠只消耗 +1 移动点数；母单位使用侦骑单位剩余的
  ; 移动点数继续移动；不在敌方控制区；任一侦骑接受指挥则母单位接受指挥。
  ; 规则 r16.1.2.1
  (:action reassemble
    :parameters (?c - unit ?h - hex ?v0 - vedette)
    :precondition (and
      (phase-move)
      (not (mixed-vedette ?c))
      (in-pool ?c)
      (at ?v0 ?h)
      (vedette ?v0)
      (parent ?v0 ?c)
      (>= (mp ?v0) 1)                     ; 整堆 +1 MP
      (not (ezoc__vedettes ?h))           ; 不能在敌方控制区中
      ; 同一母单位仍在地图上的侦骑必须都在这一格，才构成“整堆”
      (forall (?v - unit)
        (imply (and (vedette ?v) (parent ?v ?c) (not (in-pool ?v)))
               (at ?v ?h)))
    )
    :effect (and
      (not (in-pool ?c))
      (at ?c ?h)
      ; 母单位继承侦骑堆叠的剩余移动点数（整堆共花 1 MP）
      (assign (mp ?c) (- (mp ?v0) 1))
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

  ; ---------- r16.13：从混合类型单位建立侦骑 ----------
  ; 混合类型单位是“完整面/减损面”双面单位：完整面阶段有侦骑值；
  ; 在重组环节把完整面翻到减损面，并把相应数量侦骑放到原格。
  (:action create-mixed-vedettes
    :parameters (?c - unit ?h - hex)
    :precondition (and
      (phase-reorg)
      (mixed-vedette ?c)
      (full-strength ?c)
      (not (reduced ?c))
      (at ?c ?h)
    )
    :effect (and
      (not (full-strength ?c))
      (reduced ?c)
      (forall (?v - unit)
        (when (and (vedette ?v) (parent ?v ?c) (in-pool ?v))
          (and (not (in-pool ?v)) (at ?v ?h))))
    )
  )

  ; ---------- r16.13：混合类型单位翻回完整面并收回侦骑 ----------
  ; 移动阶段中，与相应数量侦骑堆叠在同一格且不在敌方控制区时，翻回
  ; 完整面，并把侦骑移出地图。
  (:action reassemble-mixed-vedettes
    :parameters (?c - unit ?h - hex ?v0 - vedette)
    :precondition (and
      (phase-move)
      (mixed-vedette ?c)
      (reduced ?c)
      (at ?c ?h)
      (at ?v0 ?h)
      (vedette ?v0)
      (parent ?v0 ?c)
      (not (ezoc__vedettes ?h))
      ; 仍在地图上的同母侦骑必须全部位于该格
      (forall (?v - unit)
        (imply (and (vedette ?v) (parent ?v ?c) (not (in-pool ?v)))
               (at ?v ?h)))
    )
    :effect (and
      (not (reduced ?c))
      (full-strength ?c)
      (forall (?v - unit)
        (when (and (vedette ?v) (parent ?v ?c) (at ?v ?h))
          (and (not (at ?v ?h)) (in-pool ?v))))
      (when (exists (?v - unit)
              (and (vedette ?v) (parent ?v ?c) (accepted ?v)))
            (accepted ?c))
    )
  )

; ============================================================
; 接口与边界：
;   16.13 混合类型单位：create-mixed-vedettes 翻到减损面并放置侦骑；
;     reassemble-mixed-vedettes 在移动阶段、不在 EZOC 且侦骑整堆同格时
;     翻回完整面并移除侦骑。mixed-vedette 由问题数据给出。
;   16.14 军属侦骑：parent 关系限定在同一编制内，可选。
;   16.21 移动：侦骑在道路上走 7 的 move-road-normal（每格 1），不使用
;     road-march 标记；必须 may-move（接受指挥或主动性检定）——7 的接口。
;     与道路行军单位的“互相忽略”仍由问题数据/堆叠顺序保证。
;   16.22 堆叠：3 的 stack-legal 已约束每格最多 3 个侦骑；16.12 的整堆再集结
;     可处理 4 个以上侦骑的暂时超堆叠。
;   16.23 驱逐：9 的 expel 已禁止侦骑尝试驱逐，且对侦骑一律成功。
;   16.24 战斗：10 的 declare-attack 已禁止侦骑进攻/防御；不计兵种协同
;     仍由 11 的 combined-arms 数据/前置保证。12 的 apply-result 已按同格
;     传播 Ae/Ar/De/Dr/Ex 结果给与己方战斗单位堆叠的侦骑；被消灭的侦骑
;     可经 22.25 返回。
;   16.25 控制区与撤退：侦骑有控制区但不阻挡敌方撤退；单位可退入敌方侦骑
;     控制区，必要时移开己方侦骑（12.31/12.32 的接口）。
;   16.26 战前撤退：10 的 pre-battle-retreat / pre-battle-retreat-2 已允许
;     侦骑退 1 或 2 格，且用 ezoc-nonvedette 表达“侦骑不能阻止敌方战前
;     撤退”。must-pre-retreat / pre-retreat-eliminate / phase-pre-retreat-end
;     约束已表达强制撤退与无路可退消灭；永久消灭与等待回复的边界见 NOTICE。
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
    ; 17.44：只有敌方战斗单位和侦骑阻断补给线；车辆、辎重车不阻断
    (exists (?u - zoc-unit)
      (and (at ?u ?h) (not (side-of ?u ?s)))))

  ; 路径上没有敌方战斗单位/侦骑
  (:derived (path-clear ?s - side ?p - path)
    (not (exists (?h - hex)
           (and (on-path ?p ?h) (enemy-blocked ?s ?h)))))

  ; 17.41/17.42/17.43：补给线
  ; 18.21/17.41：某辆辎重车只补给本编制全部单位，以及另一编制的一个堆叠；
  ; “另一个编制的一个堆叠”由问题数据 train-serves 指认，域内不聚合计数。
  (:derived (train-supplies ?t - train ?u - unit)
    (or
      (exists (?f - formation)
        (and (formation-of ?u ?f) (train-formation ?t ?f)))
      (train-serves ?t ?u)))

  ; 17.1 的正常补给判定：不含 auto-supply（17.3），供补给环节使用
  (:derived (in-supply-normal ?u - unit ?s - side)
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
          (and (path-to-train ?p ?tr) (train-of ?tr ?s)
               (train-supplies ?tr ?u))))))

  ; 17.3：自动补给期间，单位在补给判定之外视为有补给
  (:derived (in-supply ?u - unit ?s - side)
    (or
      (auto-supply ?u)
      (in-supply-normal ?u ?s)))

  ; ---------- 17.1：天气/回复回合的补给判定 ----------
  ; 当前玩家在补给环节逐单位判定；断补标记一直保持到下一个天气/回复回合。
  ; phase-supply-check 由控制层在天气/回复回合的补给环节置真。
  (:action resolve-supply
    :parameters (?s - side)
    :precondition (and
      (phase-supply-check)
      (active ?s)
      (not (supply-resolved ?s))
    )
    :effect (and
      (forall (?u - combat-unit)
        (when (and (side-of ?u ?s) (in-supply-normal ?u ?s))
          (not (out-of-supply ?u))))
      (forall (?u - combat-unit)
        (when (and (side-of ?u ?s) (not (in-supply-normal ?u ?s)))
          (out-of-supply ?u)))
      (supply-resolved ?s)
    )
  )

  ; ---------- 17.3：自动补给只保持到下一次补给检定 ----------
  ; 本回合先按 in-supply-normal 结算 out-of-supply，再清除 auto-supply：
  ; 自动补给的单位到下一个天气/回复回合按正常补给线判定（17.3）。
  (:action expire-auto-supply
    :parameters (?s - side)
    :precondition (supply-resolved ?s)
    :effect (and
      (forall (?u - unit)
        (when (and (auto-supply ?u) (side-of ?u ?s))
          (not (auto-supply ?u))))
      (not (supply-resolved ?s))
    )
  )

; ============================================================
; 接口与边界：
;   17.1 的补给环节：每个天气/回复回合判定每个己方战斗单位；断补标记保持到
;     下一个天气/回复回合。resolve-supply 是判定动作，expire-auto-supply 在
;     同一次补给检定中清除上一回合的自动补给（17.3）。
;   17.2 断补影响与士气低落（21.2）一致，且两者不累加：21.2 的修正函数里
;     把 out-of-supply 当作 low-morale 的同类，只在“是否已受罚”上取一次。
;   17.3 自动补给：开局在图的单位与进场增援用 auto-supply 表示；到下一个
;     天气/回复回合改为正常判定。
;   17.41 的“每个辎重车最多给一个其他编制的堆叠提供补给”：由问题数据
;     train-serves 指认；域内 train-supplies 判“这辆车是否服务这个单位”，
;     约束已保证同一辆车的其他编制对象同格同编制；“每个此类堆叠需要不同
;     辎重车”的成对分配仍需问题文件/外部求解。
;   17.42 的地形：湖泊、未冻结河流格边不能穿（冻结或有完好桥/浮桥可以）；
;     这些在预计算 path-terrain-ok 时扣除。
;   17.43 干线：通往补给源的连续道路/小径，长度不限；预计算 path-to-source。
;   17.5 补给源字母：C 反法同盟、A 奥地利/英盟军、P 普鲁士、R 俄罗斯、F 法国。
; ============================================================
  ; 17.41/18.21：每辆辎重车的“另一编制”补给对象只能是同一格、同一编制的一个堆叠；
  ; 本编制单位由 train-formation 供给，不得同时由 train-serves 重复指认。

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
  ; 18.11：车辆使用骑兵消耗；MP 4 与泥泞/雷暴/雪暴加倍由 printed-mp /
  ; terrain-cost 的数据给出（23 章天气）。18.2 的辎重车补给在 17。
  ; 18.12：辎重车不能穿过河流（即使冻结）或溪流，除非桥/浮桥；不能过损坏桥；
  ; 车辆不能进坡底（除非道路/小径）。
  (:derived (vehicle-terrain-blocked ?u - unit ?from - hex ?to - hex)
    (and (vehicle ?u)
         (or
           (and (slope-bottom ?to)
                (not (road-edge ?from ?to))
                (not (trail-edge ?from ?to)))
           (and (train ?u)
                (or (river-edge ?from ?to) (stream-edge ?from ?to))
                (not (bridge-edge ?from ?to))
                (not (pontoon-bridge ?from ?to)))
           (and (train ?u) (damaged-bridge ?from ?to)))))

  ; 18.12：车辆不能与任何单位堆叠（3.3 的阶段末约束之外，移动时也禁止进入）；
  ; 其他单位也不能进入车辆所在格。
  (:derived (vehicle-move-blocked ?u - unit ?to - hex)
    (or
      (and (vehicle ?u)
           (exists (?v - unit)
             (and (at ?v ?to) (not (= ?v ?u)))))
      (and (not (vehicle ?u))
           (exists (?v - unit)
             (and (vehicle ?v) (at ?v ?to))))))

  ; 18.14/18.31：浮桥架设后到下一个己方回合开始前不能通过
  (:derived (pontoon-bridge ?h1 - hex ?h2 - hex)
    (exists (?p - unit ?e - edge)
      (and (deployed ?p ?e) (not (blocked ?e)) (edge ?e ?h1 ?h2))))

  ; 18.2/18.34：下一个己方指挥环节开始时，浮桥不再阻塞
  (:action ready-pontoons
    :parameters ()
    :precondition (phase-command-start)
    :effect (forall (?e - edge) (not (blocked ?e)))
  )

  ; 18.14：每个移动阶段清一次车辆的“本阶段已检定”标记
  (:action begin-vehicle-phase
    :parameters ()
    :precondition (phase-move-start)
    :effect (forall (?v - unit) (not (vehicle-resolved ?v)))
  )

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
      ; 23.13/23.15：天气或着火格禁止架设浮桥
      (not (pontoon-forbidden))
      (not (fire-pontoon-forbidden ?h1))
      (not (fire-pontoon-forbidden ?h2))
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

  ; ---------- r18.14：车辆邻敌——掷骰 1-3 缴获，4-6 摧毁 ----------
  ; 18.14 的表：浮桥车 1-3 完好被缴获，辎重车 1-3 被缴获；4-6 都被摧毁。
  ; 18.23：缴获辎重车 +2 VP，缴获方及与辎重车相邻的所有单位移除断补标记。
  ; 18.35：被缴获的完好浮桥可被缴获方收为浮桥车再次使用（由 pontoon-captured
  ; 标记，后续由控制层放入缴获方可用池）。
  (:action resolve-vehicle-fate
    :parameters (?v - unit ?hv - hex ?e - combat-unit ?he - hex ?s ?es - side)
    :precondition (and
      (or (phase-move) (phase-combat))
      (vehicle ?v)
      (at ?v ?hv)
      (side-of ?v ?s)
      (at ?e ?he)
      (side-of ?e ?es)
      (enemy ?s ?es)
      (not (side-of ?e ?s))
      (adjacent ?hv ?he)
      (not (vehicle-resolved ?v))
    )
    :effect (probabilistic
      (/ 1 2)
      (and
        (not (at ?v ?hv))
        (vehicle-resolved ?v)
        (vehicle-captured ?v)
        (captured-by ?v ?es)
        (off-map ?v)
        (when (pontoon ?v) (pontoon-captured ?v))
        (when (train ?v)
          (and
            (train-captured ?v)
            (increase (victory-points ?es) 2)
            (forall (?u - combat-unit)
              (when (and (side-of ?u ?es)
                         (exists (?hu - hex)
                           (and (at ?u ?hu)
                                (or (= ?hu ?he) (adjacent ?hu ?he)))))
                (not (out-of-supply ?u)))))))
      (/ 1 2)
      (and
        (not (at ?v ?hv))
        (vehicle-resolved ?v)
        (vehicle-destroyed ?v)
        (off-map ?v)))
  )

  ; ---------- r18.14：已架设浮桥邻敌 ----------
  ; 若浮桥一端被己方单位占据，1-3 视为无影响；4-6 仍摧毁。
  (:action resolve-pontoon-fate
    :parameters (?p - unit ?e - edge ?h1 ?h2 ?he - hex ?en - combat-unit ?s ?es - side)
    :precondition (and
      (or (phase-move) (phase-combat))
      (deployed ?p ?e)
      (edge ?e ?h1 ?h2)
      (side-of ?p ?s)
      (at ?en ?he)
      (side-of ?en ?es)
      (enemy ?s ?es)
      (not (side-of ?en ?s))
      (or (adjacent ?h1 ?he) (adjacent ?h2 ?he))
      (not (vehicle-resolved ?p))
    )
    :effect (probabilistic
      (/ 1 2)
      (and
        (vehicle-resolved ?p)
        (when (not (or
                     (exists (?f - unit) (and (side-of ?f ?s) (at ?f ?h1)))
                     (exists (?f - unit) (and (side-of ?f ?s) (at ?f ?h2)))))
          (and
            (not (deployed ?p ?e))
            (not (blocked ?e))
            (vehicle-captured ?p)
            (captured-by ?p ?es)
            (pontoon-captured ?p)
            (off-map ?p))))
      (/ 1 2)
      (and
        (vehicle-resolved ?p)
        (not (deployed ?p ?e))
        (not (blocked ?e))
        (vehicle-destroyed ?p)
        (off-map ?p)))
  )

  ; ---------- r18.16：撤退时唯一的可用格是己方车辆格 ----------
  ; 车辆被摧毁（永久），撤退单位/堆叠进等待回复栏（waiting）。
  (:action displace-vehicle-retreat
    :parameters (?u - unit ?v - unit ?h ?to - hex ?s - side)
    :precondition (and
      (retreat-pending ?u)
      (at ?u ?h)
      (adjacent ?h ?to)
      (at ?v ?to)
      (vehicle ?v)
      (side-of ?u ?s)
      (side-of ?v ?s)
      (not (retreat-blocked ?u ?to))
      (forall (?h2 - hex)
        (imply (adjacent ?h ?h2)
               (or (= ?h2 ?to) (retreat-blocked ?u ?h2))))
    )
    :effect (and
      (vehicle-destroyed ?v)
      (not (at ?v ?to))
      (off-map ?v)
      (eliminated ?u)
      (not (retreat-pending ?u))
      (waiting ?u))
  )

; ============================================================
; 接口与边界：
;   18.11 车辆移动：MP 4、骑兵消耗、可道路行军；泥泞/雷暴/雪暴回合全地形
;     消耗加倍——printed-mp / terrain-cost 的数据与 23 的接口。
;   18.12 车辆移动限制：vehicle-terrain-blocked 已写坡底、河/溪、损坏桥；
;     vehicle-move-blocked 已写车辆与其他单位不能互相同格；敌方控制区由
;     4 的 vehicle-blocked 接入 7 的移动动作。7 的四个 move 动作已消费这两个
;     派生。
;   18.13：10 的 declare-attack 已禁止车辆作为进攻方或防御方。
;   18.14/18.15：resolve-vehicle-fate 与 resolve-pontoon-fate 用两个 1/2
;     分支（等价于 D6 的 1-3 / 4-6）；摧毁车辆置 off-map 且不能重组。浮桥 1-3 在己方
;     单位占据任一端时无影响。
;   18.16 不能移开车辆；唯一撤退格为车辆格由 displace-vehicle-retreat 表达：
;     车辆摧毁，撤退单位/堆叠进等待回复栏。
;   18.17 辎重车属于算子所印编制（formation/train-formation 数据）；浮桥车
;     不属于任何编制（不建立 train-formation）。
;   18.21 辎重车补给：17 的 train-formation 表示本编制、train-serves 表示
;     另一个编制的一个堆叠；无专用辎重车的单位可追溯到任意辎重车，但每个
;     堆叠需要不同辎重车的数量约束仍属问题数据。
;   18.22 丢失辎重：该编制只有一个堆叠能追溯补给到另一辆辎重车。
;   18.23 缴获辎重：缴获方 +2 VP；若断补单位缴获敌方辎重车，缴获方及与
;     辎重车相邻的所有单位移除断补标记。
;   18.32 架设限制已写；18.33 过浮桥消耗（溪流 +1、河流 +2、已有桥/浮桥 +0）
;     是 7 的代价修正；18.35 缴获完好浮桥置 pontoon-captured / captured-by，
;     可被缴获方收为浮桥车再使用；具体放入缴获方可用池由控制层/问题数据完成。
; ============================================================

  ; ============================================================
  ; 【reinforcements】
  ; ============================================================
; ============================================================
; 《拿破仑的孤注一掷》19 增援 —— PDDL 2.1（数值流）
;
; 19.1 增援进场；19.21 堆叠进场；19.22 道路行军进场；19.23 过剩堆叠等待；
; 19.3 改变增援进场：19.31 进场格被堵时改到最近可用格，19.32 主动推迟
; （同一增援部队全部推迟，后续增援经同格必须等被推迟者进场）。
;
; 进场格、进场回合由剧本给定。entry-surcharge 是道路行军进场的 +1 递进；
; entry-prior-cost 是堆叠进场时此前每个堆叠的 hex-cost 之和（19.21）。
; ============================================================
  (:derived (entry-open ?u - unit ?h - hex)
    (or (and (not (delayed ?u)) (= (turn) (arrival-turn ?u)))
        (and (delayed ?u) (>= (turn) (arrival-turn ?u)))))

  ; 19.32：同格存在被推迟的其他编制增援时，后续增援必须等它进场
  (:derived (entry-unblocked ?u - unit ?h - hex)
    (not (exists (?d - unit)
           (and (delayed ?d) (off-map ?d) (entry-hex ?d ?h)
                (not (same-reinforcement-group ?d ?u))))))

  (:derived (same-reinforcement-group ?u1 - unit ?u2 - unit)
    (or (= ?u1 ?u2)
        (exists (?f - formation)
          (and (formation-of ?u1 ?f) (formation-of ?u2 ?f)))))

  ; 19.31：进场格被敌方战斗单位/己方战斗单位/敌方控制区占据
  (:derived (blocked-entry ?h - hex)
    (or (exists (?c - combat-unit) (at ?c ?h))
        (exists (?s - side) (ezoc ?s ?h))))

  ; 19.31：无战斗单位且无敌方控制区的格；取距进场格最近的可用格
  (:derived (entry-available ?h - hex)
    (not (blocked-entry ?h)))

  (:derived (nearest-open-entry ?h0 - hex ?h - hex)
    (and (entry-available ?h)
         (forall (?h2 - hex)
           (imply (entry-available ?h2)
                  (<= (entry-distance ?h0 ?h) (entry-distance ?h0 ?h2))))))

  ; 19.1/19.22：指挥移动环节开始时，清空本回合的进场加价
  (:action begin-reinforcement-phase
    :parameters ()
    :precondition (phase-command-move-start)
    :effect (and
      (not (phase-command-move-start))
      (forall (?h - hex) (assign (entry-surcharge ?h) 0))
      (forall (?h - hex) (assign (entry-prior-cost ?h) 0))
    )
  )

  ; 规则 r19.1.1（19.22 道路行军进场）
  (:action enter-reinforcement
    :parameters (?u - unit ?h - hex)
    :precondition (and
      (phase-command-move)
      (reinforcement ?u)
      (off-map ?u)
      (entry-open ?u ?h)
      (entry-unblocked ?u ?h)
      (entry-hex ?u ?h)
      (>= (mp ?u) (+ (hex-cost ?h) (entry-surcharge ?h)))
    )
    :effect (and
      (not (off-map ?u))
      (at ?u ?h)
      (decrease (mp ?u) (+ (hex-cost ?h) (entry-surcharge ?h)))
      (increase (entry-surcharge ?h) 1)
      (not (delayed ?u))
      (accepted ?u)
      (auto-supply ?u)
      (hidden ?u)
    )
  )

  ; 19.21：非道路堆叠进场；后续堆叠支付自身 + 此前每个堆叠的进场消耗
  (:action enter-reinforcement-stack
    :parameters (?u - unit ?h - hex)
    :precondition (and
      (phase-command-move)
      (reinforcement ?u)
      (off-map ?u)
      (entry-open ?u ?h)
      (entry-unblocked ?u ?h)
      (entry-hex ?u ?h)
      (>= (mp ?u) (+ (hex-cost ?h) (entry-prior-cost ?h)))
    )
    :effect (and
      (not (off-map ?u))
      (at ?u ?h)
      (decrease (mp ?u) (+ (hex-cost ?h) (entry-prior-cost ?h)))
      (increase (entry-prior-cost ?h) (hex-cost ?h))
      (not (delayed ?u))
      (accepted ?u)
      (auto-supply ?u)
      (hidden ?u)
    )
  )

  ; 19.1：轻骑兵可作为战斗单位进场，也可拆分为侦骑进场（16.11 的变体）
  (:action enter-reinforcement-vedettes
    :parameters (?c - unit ?h - hex)
    :precondition (and
      (phase-command-move)
      (reinforcement ?c)
      (off-map ?c)
      (entry-open ?c ?h)
      (entry-unblocked ?c ?h)
      (entry-hex ?c ?h)
      (light-cavalry ?c)
      (not (delayed ?c))
      (forall (?v - unit)
        (imply (and (vedette ?v) (parent ?v ?c)) (in-pool ?v)))
      (>= (mp ?c) (+ (hex-cost ?h) (entry-surcharge ?h)))
    )
    :effect (and
      (in-pool ?c)
      (not (delayed ?c))
      (decrease (mp ?c) (+ (hex-cost ?h) (entry-surcharge ?h)))
      (increase (entry-surcharge ?h) 1)
      (forall (?v - unit)
        (when (and (vedette ?v) (parent ?v ?c))
          (and (not (in-pool ?v))
               (at ?v ?h)
               (accepted ?v)
               (auto-supply ?v)
               (hidden ?v))))
    )
  )

  ; 19.32：主动推迟一支增援部队；同一增援部队必须全部推迟或全部不推迟
  (:action delay-reinforcement-group
    :parameters (?g - formation)
    :precondition (and
      (phase-command-move)
      (exists (?u - unit)
        (and (formation-of ?u ?g) (reinforcement ?u) (off-map ?u)))
      (forall (?u - unit)
        (imply (and (formation-of ?u ?g) (reinforcement ?u))
               (off-map ?u)))
    )
    :effect (forall (?u - unit)
      (when (and (formation-of ?u ?g) (reinforcement ?u) (off-map ?u))
        (delayed ?u)))
  )

  ; 19.31：进场格被堵时，改到问题数据给出的最近可用格
  (:action reroute-reinforcement
    :parameters (?u - unit ?h0 ?h - hex ?s - side)
    :precondition (and
      (phase-command-move)
      (reinforcement ?u)
      (off-map ?u)
      (entry-hex ?u ?h0)
      (blocked-entry ?h0)
      (nearest-open-entry ?h0 ?h)
      (not (exists (?c - combat-unit) (at ?c ?h)))
      (side-of ?u ?s)
      (not (ezoc ?s ?h))
    )
    :effect (and
      (not (entry-hex ?u ?h0))
      (entry-hex ?u ?h)
    )
  )

; ============================================================
; 接口与边界：
;   19.1：增援在指挥移动环节进场；进场回合接受指挥、有补给（auto-supply），
;     直到下一次补给检定；进场隐藏；轻骑兵可拆分侦骑进场。进场回合可自由
;     移动、接触敌方、置于行军命令下（20.3）。
;   19.2 堆叠：entry-prior-cost 表达后续堆叠支付此前每个堆叠的进场消耗；
;     entry-surcharge 表达道路行军“后续每个单位/堆叠 +1”。将领与辎重车的
;     进场顺序、剧本规定的进场格/回合仍由问题数据给出。
;   19.23 过剩堆叠：mp 不足时不能进场，留在地图外；后续回合进场仍获
;     accepted。整个编制“全部进场或全部等待”的聚合约束由问题数据/求解
;     顺序保证。
;   19.3：blocked-entry 用敌方战斗单位、己方战斗单位、敌方控制区三者判定；
;     entry-distance 是问题数据的格间距离，nearest-open-entry 选出最近的
;     可用格；“最近”由数值比较派生，不再依赖预计算的 fallback 表。
;     19.32 的延迟队列按 same-reinforcement-group 排除同部队互相阻塞；不同
;     部队在同一格同时被推迟时的先后顺序应由玩家/问题数据固定。
; ============================================================

  ; ============================================================
  ; 【march-orders】
  ; ============================================================
; ============================================================
; 《拿破仑的孤注一掷》20 行军命令 —— PDDL 2.1（数值流）
;
; 20.21 目标：城镇或桥梁格边，一支部队同一时间只能一个目标；
; 20.22 移动：按最慢单位速度、最短路径（由问题数据给出路径约束）；
; 20.23 解除：到达/相邻敌军/指挥阶段接受指挥者；解除后士气低落到回合末；
; 20.24 预设命令：见 preset-order / leader-awake；
; 20.3 增援命令：进场回合可接受命令；
; 20.4 夜晚：命令下步兵 2、骑兵 3，且只有命令下部队可在夜间移动；
; 20.5 全体撤退：每局一次，全体视为接到命令，可逐单位释放，低士气重组 +1。
; ============================================================
  (:derived (under-general-retreat ?u - unit ?h - hex)
    (exists (?s - side)
      (and (general-retreat ?s ?h) (side-of ?u ?s)
           (not (general-retreat-exempt ?u)))))

  ; 20.1/6.2：行军命令（含全体撤退）下的单位视为接受指挥
  (:derived (march-order ?u - unit)
    (or (exists (?h - hex) (march-order__march_orders ?u ?h))
        (exists (?h - hex) (under-general-retreat ?u ?h))))

  (:derived (night-move-allowed ?u - unit)
    (or (not (night)) (march-order ?u)))

  (:derived (adjacent-enemy ?u - unit)
    (exists (?e - unit ?h ?he - hex ?s - side)
      (and (at ?u ?h) (side-of ?u ?s) (at ?e ?he)
           (not (side-of ?e ?s)) (adjacent ?h ?he))))

  (:derived (march-order-reached ?u - unit)
    (exists (?h - hex)
      (and (march-order__march_orders ?u ?h) (at ?u ?h))))

  ; 20.22：普通行军命令或全体撤退的目标；march-route-step 是问题数据预计算
  ; 的最短路径下一步，march-step-allowed 让 7 的移动只能沿该下一步走。
  (:derived (march-order-target ?u - unit ?h - hex)
    (or (march-order__march_orders ?u ?h)
        (under-general-retreat ?u ?h)))

  (:derived (march-step-allowed ?u - unit ?from - hex ?to - hex)
    (or
      (not (exists (?h - hex) (march-order-target ?u ?h)))
      (exists (?h - hex)
        (and (march-order-target ?u ?h)
             (march-route-step ?h ?from ?to)))))

  ; 20.51：命令下达回合，低士气部队的重组掷骰 +1
  (:derived (general-retreat-bonus ?u - unit)
    (and (low-morale-unit ?u)
         (exists (?s - side ?h - hex)
           (and (general-retreat ?s ?h) (side-of ?u ?s)
                (not (general-retreat-exempt ?u))
                (= (turn) (general-retreat-turn ?s))))))

  ; ---------- r20.21：开局选定部队的行军命令（每方每局一次） ----------
  (:action issue-march-order
    :parameters (?u - unit ?h - hex ?s - side)
    :precondition (and
      (game-start)
      (side-of ?u ?s)
      (march-eligible ?u)
      (not (used-start-order ?s))
      (or (town ?h) (bridge-hex ?h))
      (not (exists (?h2 - hex) (march-order__march_orders ?u ?h2)))
      (not (pending-march-order ?u ?h))
    )
    :effect (and
      (march-order__march_orders ?u ?h)
      (used-start-order ?s)
    )
  )

  ; ---------- r20.42：夜晚分派阶段下达/改变行军命令 ----------
  ; 次日的第一个白天回合生效；因此只设置 pending，由 activate-night-orders 生效。
  (:action issue-night-march-order
    :parameters (?u - unit ?h - hex ?s - side)
    :precondition (and
      (phase-night-distribution)
      (side-of ?u ?s)
      (march-eligible ?u)
      (not (used-night-order ?s))
      (or (town ?h) (bridge-hex ?h))
      (not (pending-march-order ?u ?h))
    )
    :effect (and
      (pending-march-order ?u ?h)
      (used-night-order ?s)
    )
  )

  ; 20.42：次日第一个白天回合开始时，夜晚命令生效，替换旧目标
  (:action activate-night-orders
    :parameters ()
    :precondition (phase-day-start)
    :effect (and
      (not (night))
      ; 每个夜晚只允许一支部队接受新命令；次日起解除该限制
      (forall (?s - side) (not (used-night-order ?s)))
      (forall (?u - unit ?h - hex)
        (when (pending-march-order ?u ?h)
          (and
            (not (pending-march-order ?u ?h))
            (forall (?h2 - hex)
              (when (march-order__march_orders ?u ?h2)
                (not (march-order__march_orders ?u ?h2))))
            (march-order__march_orders ?u ?h))))
    )
  )

  ; ---------- 20.3：增援在进场回合接受行军命令 ----------
  (:action issue-reinforcement-march-order
    :parameters (?u - unit ?h - hex)
    :precondition (and
      (phase-command-move)
      (reinforcement ?u)
      (off-map ?u)
      (march-eligible ?u)
      (= (turn) (arrival-turn ?u))
      (or (town ?h) (bridge-hex ?h))
      (not (pending-march-order ?u ?h))
    )
    :effect (march-order__march_orders ?u ?h)
  )

  ; ---------- r20.23：解除行军命令 ----------
  (:action cancel-march-order
    :parameters (?u - unit ?h - hex)
    :precondition (and
      (march-order__march_orders ?u ?h)
      (not (pending-march-order ?u ?h))
      (or (not (preset-order ?u ?h)) (leader-awake ?u))
      (or (march-order-reached ?u)
          (adjacent-enemy ?u)
          (and (phase-command) (or (in-command ?u) (passed ?u))))
    )
    :effect (and
      (not (march-order__march_orders ?u ?h))
      (canceled-order ?u)
    )
  )

  ; ---------- r20.51：下达全体撤退 ----------
  (:action issue-general-retreat
    :parameters (?s - side ?h - hex)
    :precondition (and
      (or (phase-command) (phase-night-distribution))
      (not (used-general-retreat ?s))
      (retreat-target ?s ?h)
    )
    :effect (and
      (general-retreat ?s ?h)
      (used-general-retreat ?s)
      (assign (general-retreat-turn ?s) (turn))
      (forall (?u - unit)
        (when (side-of ?u ?s) (not (general-retreat-exempt ?u))))
      (forall (?u - unit ?h2 - hex)
        (when (and (side-of ?u ?s) (march-order__march_orders ?u ?h2))
          (not (march-order__march_orders ?u ?h2))))
    )
  )

  ; 20.51：一个回合后（或已移动到与敌相邻），接受指挥的非低士气单位
  ; 可解除本部队的全体撤退命令，之后可自由移动。
  (:action release-general-retreat
    :parameters (?u - unit ?h - hex ?s - side)
    :precondition (and
      (general-retreat ?s ?h)
      (side-of ?u ?s)
      (not (low-morale-unit ?u))
      (in-command ?u)
      (not (general-retreat-exempt ?u))
      (or (adjacent-enemy ?u)
          (> (turn) (general-retreat-turn ?s)))
    )
    :effect (general-retreat-exempt ?u)
  )

  ; ---------- r20.52：到达地图边缘目标格的单位离图 ----------
  (:action exit-map
    :parameters (?u - unit ?h - hex ?s - side)
    :precondition (and
      (at ?u ?h)
      (side-of ?u ?s)
      (map-edge ?h)
      (general-retreat ?s ?h)
    )
    :effect (and
      (not (at ?u ?h))
      (off-map ?u)
    )
  )

  ; 20.52：到达目标格但选择留在地图上的单位，其全体撤退命令取消
  (:action stay-after-general-retreat
    :parameters (?u - unit ?h - hex ?s - side)
    :precondition (and
      (at ?u ?h)
      (side-of ?u ?s)
      (map-edge ?h)
      (general-retreat ?s ?h)
    )
    :effect (general-retreat-exempt ?u)
  )

  ; ---------- 20.4：夜间移动 ----------
  ; 命令下的步兵 2 MP、骑兵 3 MP；非命令下单位 MP 置 0，且 7 的移动动作
  ; 还要通过 night-move-allowed 才能执行。
  (:action begin-night-move-phase
    :parameters ()
    :precondition (phase-night-move-start)
    :effect (and
      (not (phase-night-move-start))
      (night)
      (forall (?u - unit)
        (when (and (march-order ?u) (infantry ?u)) (assign (mp ?u) 2)))
      (forall (?u - unit)
        (when (and (march-order ?u) (cavalry ?u)) (assign (mp ?u) 3)))
      (forall (?u - unit)
        (when (not (march-order ?u)) (assign (mp ?u) 0)))
    )
  )

  ; 20.23：解除行军命令造成的士气低落持续到该玩家回合结束
  (:action end-player-turn
    :parameters ()
    :precondition (phase-turn-end)
    :effect (forall (?u - unit) (not (canceled-order ?u)))
  )

; ============================================================
; 接口与边界：
;   20.1 资格：march-eligible 是问题数据（增援、夜晚选定、开局选定）；
;     行军命令（march-order）由本域派生，6 的 effectively-in-command 消费它，
;     因此命令下单位自动视为接受指挥、无视指挥范围。
;   20.21 目标： town 或 bridge-hex；同一单位只允许一个 march-order 目标。
;     目标保密、多格城镇任选一格、将领名单/单位番号属问题数据。
;   20.22 移动：march-speed 给出最慢速度，march-route-step 给出问题数据预计算
;     的最短路径下一步，march-step-allowed 作为 7 的移动前置；夜间 20.41 的
;     MP 由 20 的 begin-night-move-phase 与 7 的 night-move-allowed 共同消费。
;     并列路径、通行性与“尽可能接近”的具体口径见 NOTICE。
;   20.23：到达目标（march-order-reached）、相邻敌军（adjacent-enemy）、
;     指挥阶段接受指挥或军官检定通过（in-command / passed）可解除；解除后
;     canceled-order 由 21.2 消费，end-player-turn 清除。
;   20.24：preset-order 的部队在 leader-awake 前不得解除；具体唤醒由数据/卡牌。
;     20.3：增援在进场回合可接受命令（issue-reinforcement-march-order）。
;   20.42：夜晚新命令先进入 pending，次日第一个白天回合由
;     activate-night-orders 生效并替换旧目标；每夜只允许一支部队由
;     used-night-order 限制（本域在夜间分派动作中检查，重置由控制层）。
;   20.5：general-retreat 目标由 retreat-target 数据给出（最近补给源或剧本格）；
;     全体己方单位经 under-general-retreat 视为接到命令；release-general-retreat
;     允许一回合后/相邻敌军时逐单位解除；general-retreat-bonus 供 22 的低士气
;     重组 +1 消费；exit-map / stay-after-general-retreat 表达离图与留图。
;     全体按最慢速度、命令持续和“必须保持至少一个回合”由控制层/数据保证。
; ============================================================

  ; ============================================================
  ; 【morale】
  ; ============================================================
; ============================================================
; 《拿破仑的孤注一掷》21 士气低落 —— PDDL 2.2（派生谓词）
;
; 21 主体是士气低落状态的定义（三个触发），另有非规则动作
;   record-casualty 负责 21.1 的伤亡标记登记。
;   21 是士气低落状态的定义（三个触发），
;   21.1 是伤亡程度标记与士气低落等级，
;   21.2 是影响（主动值 -1、不能推进/冲锋、炮击 1R 可退、重组掷骰），
;   21.3 是从士气低落中重整（重组降低标记、低于等级即恢复）。
; 代码以 low-morale / low-morale-unit 的派生为主。
;
; 关键：low-morale 由“伤亡标记 >= 士气低落等级”派生，重组（22.2）降低
; 标记后自动恢复；脱离补给与解除行军命令是单位级触发，用 low-morale-unit
; 的析取项表达。
; ============================================================
  ; 21.1：伤亡标记达到或超过士气低落等级；出现在战斗中的单位少于 3 个的
  ; 编制（small-formation 数据）只会因缺补给而士气低落，不由此派生触发。
  (:derived (low-morale-formation ?f - formation)
    (and
      (>= (casualty-marker ?f) (morale-level ?f))
      (not (small-formation ?f))))

  ; 21 的三个触发：编制低士气、断补（17.2）、解除行军命令（20.23）
  (:derived (low-morale-unit ?u - unit)
    (or
      (exists (?f - formation)
        (and (formation-of ?u ?f) (low-morale-formation ?f)))
      (out-of-supply ?u)
      (canceled-order ?u)))

  ; ---------- 21.1：消灭单位登记伤亡程度标记 ----------
  ; 每个被消灭战斗单位只登记一次；其完整战斗力格数由 full-strength-count 给出。
  ; 21.3 的重组在 22 的 reorganize* 中反向扣减并清除 casualty-recorded。
  (:action record-casualty
    :parameters (?u - combat-unit)
    :precondition (and
      (eliminated ?u)
      (not (casualty-recorded ?u)))
    :effect (and
      (forall (?f - formation)
        (when (formation-of ?u ?f)
          (increase (casualty-marker ?f) (full-strength-count ?u))))
      (casualty-recorded ?u)
    )
  )

; ============================================================
; 21.2 的影响（大部分由别章消费）：
;   主动值：6 的 officer-check/unit-check 与 13 的 hold-ground 已提供低士气
;     AV -1 的动作变体；12.2 近战的领军 AV 仍需表驱动。例外：回复 22.12。
;   移动：不影响移动；将领与战斗单位可用道路行军、可接受行军命令。
;   战斗：不能战后推进；骑兵不能冲锋；城堡中的低士气单位不获得 15.22 的
;     增益；低士气单位被消灭时移除其低士气标记——12.4/14.2/15.22 的接口。
;   炮击：承受 1R 结果（13.38）时可撤退 1 格——13.38 的接口。
;   重组：重组时当前玩家必须为低士气编制的每个战斗单位掷骰（22.23-3），
;     5 或 6 则该单位永久消灭；若该编制本回合接受了全体撤退，+1 骰点；
;   21.1 说明：small-formation 数据表达“出现在战斗中的单位少于 3 个”，
;     此类编制不因伤亡标记触发 low-morale-formation。
;   21.3：record-casualty 登记被消灭单位的完整战斗力格数；22 的 reorganize*
;     重组时反向扣减同样格数；低于等级即恢复并移除标记。作为伤亡标记的
;     单位在该编制其余单位全部回复后才能重组，仍由 22 的恢复/重组前置表达。
;   21.4 断补：由 out-of-supply 进入 low-morale-unit；补给线恢复后 17 的
;     resolve-supply 清除 out-of-supply。
;   21.5 解除行军命令：canceled-order 由 20 的 end-player-turn 在玩家回合结束
;     时清除。
; ============================================================

  ; ============================================================
  ; 【recovery】
  ; ============================================================
  ; ---------- 22.12 的辅助：控制层在回复环节开始时置 phase-recovery-start ----------
  (:action begin-recovery-phase
    :parameters ()
    :precondition (and (phase-recovery) (phase-recovery-start))
    :effect (and
      (not (phase-recovery-start))
      (forall (?u - combat-unit) (not (recovery-tested ?u)))
    )
  )

  (:action begin-reorg-phase
    :parameters ()
    :precondition (and (phase-reorg) (phase-reorg-start))
    :effect (and (not (phase-reorg-start))
      (forall (?u - combat-unit) (not (reorg-checked ?u))))
  )

  ; ---------- r22.1.2.1：22.12 回复（每单位每环节一次；用所印主动值；当前玩家） ----------
  (:action recover-unit
    :parameters (?u - combat-unit ?s - side)
    :precondition (and
      (phase-recovery)
      (waiting ?u)
      (not (night))
      (not (phase-recovery-start))
      (not (recovery-tested ?u))
      (side-of ?u ?s)
      (active ?s)
    )
    :effect (probabilistic
      (/ (printed-av ?u) 6)
      (and (not (waiting ?u)) (recovered ?u) (reduced ?u) (recovery-tested ?u))
      (- 1 (/ (printed-av ?u) 6))
      (and (recovery-tested ?u))
    )
  )

  ; ---------- r22.1.3.1：22.13 夜晚自动回复（环节开始一次性） ----------
  (:action night-auto-recovery
    :parameters (?s - side)
    :precondition (and (phase-recovery) (night) (phase-recovery-start) (active ?s))
    :effect (and
      (not (phase-recovery-start))
      (forall (?u - combat-unit)
        (when (and (waiting ?u) (side-of ?u ?s))
          (and (not (waiting ?u)) (recovered ?u) (reduced ?u) (recovery-tested ?u))))
    )
  )

  ; ---------- 22.23/22.24 派生：谁能重组谁、谁不脱离指挥 ----------
  (:derived (is-commander ?l - leader)
    (or (exists (?c - commander) (= ?c ?l))
        (exists (?co - commander-officer) (= ?co ?l))))

  (:derived (can-reorganize ?l - leader ?u - combat-unit)
    (or
      (exists (?o - officer) (and (= ?o ?l) (same-org ?u ?o)))
      (and (is-commander ?l)
           (exists (?o - officer) (and (in-range4 ?l ?o) (same-org ?u ?o))))))

  (:derived (can-reorganize-vedette ?l - leader ?v - vedette)
    (or
      (exists (?o - officer) (and (= ?o ?l) (same-org-vedette ?v ?o)))
      (and (is-commander ?l)
           (exists (?o - officer) (and (in-range4 ?l ?o) (same-org-vedette ?v ?o))))))

  ; ---------- 22.22 + 22.24：重组（2 个战斗单位 + 0–3 个侦骑） ----------
  (:action reorganize
    :parameters (?l - leader ?h - hex ?u1 ?u2 - combat-unit)
    :precondition (and
      (phase-reorg) (at ?l ?h) (not (ezoc__recovery ?h))
      (recovered ?u1) (recovered ?u2) (not (= ?u1 ?u2))
      (can-reorganize ?l ?u1) (can-reorganize ?l ?u2)
    )
    :effect (and
      (not (recovered ?u1)) (at ?u1 ?h)
      (not (recovered ?u2)) (at ?u2 ?h)
      ; 21.3：重组时伤亡标记下降所带回战斗单位的完整战斗力格数
      (forall (?f - formation)
        (when (formation-of ?u1 ?f)
          (decrease (casualty-marker ?f) (full-strength-count ?u1))))
      (forall (?f - formation)
        (when (formation-of ?u2 ?f)
          (decrease (casualty-marker ?f) (full-strength-count ?u2))))
      (not (casualty-recorded ?u1))
      (not (casualty-recorded ?u2))
      (when (not (is-commander ?l)) (and (ooc ?l) (reorg-ooc ?l)))
    )
  )

  (:action reorganize-vedette1
    :parameters (?l - leader ?h - hex ?u1 ?u2 - combat-unit ?v1 - vedette)
    :precondition (and
      (phase-reorg) (at ?l ?h) (not (ezoc__recovery ?h))
      (recovered ?u1) (recovered ?u2) (not (= ?u1 ?u2))
      (can-reorganize ?l ?u1) (can-reorganize ?l ?u2)
      (recovered ?v1) (vedette ?v1) (can-reorganize-vedette ?l ?v1)
    )
    :effect (and
      (not (recovered ?u1)) (at ?u1 ?h)
      (not (recovered ?u2)) (at ?u2 ?h)
      (not (recovered ?v1)) (at ?v1 ?h)
      ; 21.3：重组时伤亡标记下降所带回战斗单位的完整战斗力格数
      (forall (?f - formation)
        (when (formation-of ?u1 ?f)
          (decrease (casualty-marker ?f) (full-strength-count ?u1))))
      (forall (?f - formation)
        (when (formation-of ?u2 ?f)
          (decrease (casualty-marker ?f) (full-strength-count ?u2))))
      (not (casualty-recorded ?u1))
      (not (casualty-recorded ?u2))
      (when (not (is-commander ?l)) (and (ooc ?l) (reorg-ooc ?l)))
    )
  )

  (:action reorganize-vedette2
    :parameters (?l - leader ?h - hex ?u1 ?u2 - combat-unit ?v1 ?v2 - vedette)
    :precondition (and
      (phase-reorg) (at ?l ?h) (not (ezoc__recovery ?h))
      (recovered ?u1) (recovered ?u2) (not (= ?u1 ?u2))
      (can-reorganize ?l ?u1) (can-reorganize ?l ?u2)
      (recovered ?v1) (recovered ?v2) (not (= ?v1 ?v2))
      (vedette ?v1) (vedette ?v2)
      (can-reorganize-vedette ?l ?v1) (can-reorganize-vedette ?l ?v2)
    )
    :effect (and
      (not (recovered ?u1)) (at ?u1 ?h)
      (not (recovered ?u2)) (at ?u2 ?h)
      (not (recovered ?v1)) (at ?v1 ?h)
      (not (recovered ?v2)) (at ?v2 ?h)
      ; 21.3：重组时伤亡标记下降所带回战斗单位的完整战斗力格数
      (forall (?f - formation)
        (when (formation-of ?u1 ?f)
          (decrease (casualty-marker ?f) (full-strength-count ?u1))))
      (forall (?f - formation)
        (when (formation-of ?u2 ?f)
          (decrease (casualty-marker ?f) (full-strength-count ?u2))))
      (not (casualty-recorded ?u1))
      (not (casualty-recorded ?u2))
      (when (not (is-commander ?l)) (and (ooc ?l) (reorg-ooc ?l)))
    )
  )

  (:action reorganize-vedette3
    :parameters (?l - leader ?h - hex ?u1 ?u2 - combat-unit ?v1 ?v2 ?v3 - vedette)
    :precondition (and
      (phase-reorg) (at ?l ?h) (not (ezoc__recovery ?h))
      (recovered ?u1) (recovered ?u2) (not (= ?u1 ?u2))
      (can-reorganize ?l ?u1) (can-reorganize ?l ?u2)
      (recovered ?v1) (recovered ?v2) (recovered ?v3)
      (not (= ?v1 ?v2)) (not (= ?v1 ?v3)) (not (= ?v2 ?v3))
      (vedette ?v1) (vedette ?v2) (vedette ?v3)
      (can-reorganize-vedette ?l ?v1) (can-reorganize-vedette ?l ?v2)
      (can-reorganize-vedette ?l ?v3)
    )
    :effect (and
      (not (recovered ?u1)) (at ?u1 ?h)
      (not (recovered ?u2)) (at ?u2 ?h)
      (not (recovered ?v1)) (at ?v1 ?h)
      (not (recovered ?v2)) (at ?v2 ?h)
      (not (recovered ?v3)) (at ?v3 ?h)
      ; 21.3：重组时伤亡标记下降所带回战斗单位的完整战斗力格数
      (forall (?f - formation)
        (when (formation-of ?u1 ?f)
          (decrease (casualty-marker ?f) (full-strength-count ?u1))))
      (forall (?f - formation)
        (when (formation-of ?u2 ?f)
          (decrease (casualty-marker ?f) (full-strength-count ?u2))))
      (not (casualty-recorded ?u1))
      (not (casualty-recorded ?u2))
      (when (not (is-commander ?l)) (and (ooc ?l) (reorg-ooc ?l)))
    )
  )

  ; ---------- 22.22 堆叠超限时可移开原格单位（非规则动作） ----------
  (:action displace-unit
    :parameters (?u - unit ?h ?to - hex)
    :precondition (and (phase-reorg) (at ?u ?h) (adjacent ?h ?to) (empty ?to))
    :effect (and (not (at ?u ?h)) (at ?u ?to))
  )

  ; ---------- 22.23 + 21.2：低士气编制重组时的消灭风险（5–6 消灭） ----------
  (:action low-morale-reorg-check
    :parameters (?u - combat-unit)
    :precondition (and (phase-reorg) (recovered ?u)
                       (low-morale-unit ?u) (not (general-retreat-bonus ?u))
                       (not (reorg-checked ?u)))
    :effect (probabilistic
      (/ 2 6)
      (and (eliminated ?u) (not (recovered ?u)) (reorg-checked ?u))
      (/ 4 6)
      (and (not (eliminated ?u)) (reorg-checked ?u))
    )
  )

  ; 20.51 + 21.2：全体撤退命令下达回合，低士气部队重组掷骰 +1。
  ; 正常 5-6 消灭（2/6）；+1 后 4-6 消灭（3/6）。
  (:action low-morale-reorg-check-general-retreat
    :parameters (?u - combat-unit)
    :precondition (and (phase-reorg) (recovered ?u)
                       (low-morale-unit ?u) (general-retreat-bonus ?u)
                       (not (reorg-checked ?u)))
    :effect (probabilistic
      (/ 3 6)
      (and (eliminated ?u) (not (recovered ?u)) (reorg-checked ?u))
      (/ 3 6)
      (and (not (eliminated ?u)) (reorg-checked ?u))
    )
  )

  ; ---------- 22.24：下一己方指挥环节开始清除脱离指挥标记 ----------
  (:action clear-reorg-ooc
    :parameters ()
    :precondition (phase-command-start)
    :effect (and
      (forall (?o - unit) (not (reorg-ooc ?o)))
      (forall (?l - leader) (not (ooc ?l)))
    )
  )

  ; ---------- 22.25：侦骑进入等待回复栏（战斗/侦察两种来源） ----------
  (:action vedette-to-waiting
    :parameters (?v - vedette)
    :precondition (and (eliminated ?v) (not (waiting ?v)) (not (recovered ?v)))
    :effect (and (waiting ?v) (not (eliminated ?v)))
  )

  (:action recon-vedette-to-waiting
    :parameters (?v - vedette)
    :precondition (recon-eliminated ?v)
    :effect (and (waiting ?v) (not (recon-eliminated ?v)))
  )

  ; ============================================================
  ; 【weather】
  ; ============================================================
; ============================================================
; 《拿破仑的孤注一掷》23 天气 —— PDDL 2.2（派生谓词 + 表）
;
; 23 主体是状态/表规则，另有非规则动作 extinguish-fire（下雨/雷暴熄火）：
;   23.11/23.12 天气掷骰与持续掷骰是随机事件（不是玩家可选动作）；
;   23.13 天气影响是一张表；
;   23.14 夜晚天气与视线、23.15 着火、23.16 雷暴是状态规则。
; 代码是“天气 -> 效果”的派生，表的内容用静态谓词
; weather-effect 表示（问题文件按 25 页的表填）。
;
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

  (:derived (move-double)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w move-double))))

  (:derived (infantry-factor-low)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w infantry-factor-low))))

  (:derived (artillery-factor-low)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w artillery-factor-low))))

  (:derived (artillery-factor-adjacent-low)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w artillery-factor-adjacent-low))))

  (:derived (bombard-mod-2)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w bombard-mod-2))))

  (:derived (bombard-mod-1)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w bombard-mod-1))))

  (:derived (weather-extinguishes-fire)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w extinguishes-fire))))

  ; 23.15：着火格逐格的禁止/修正
  (:derived (fire-bombard-forbidden ?h - hex) (fire ?h))
  (:derived (fire-pontoon-forbidden ?h - hex) (fire ?h))
  (:derived (fire-fortification-forbidden ?h - hex) (fire ?h))
  (:derived (fire-charge-forbidden ?h - hex) (fire ?h))
  (:derived (fire-arstar-to-melee ?h - hex) (fire ?h))
  (:derived (fire-move-plus-1 ?h - hex) (fire ?h))
  (:derived (fire-los-blocked ?h1 - hex ?h2 - hex)
    (exists (?h - hex)
      (and (fire ?h) (between ?h1 ?h ?h2))))

  ; 23.15：下雨/雷暴立刻熄灭火；是否熄灭由天气表的 extinguishes-fire 给出
  (:action extinguish-fire
    :parameters (?h - hex)
    :precondition (and (fire ?h) (weather-extinguishes-fire))
    :effect (not (fire ?h))
  )

; ============================================================
; 表（25 页）的填法：
;   下雪   ：los-adj bombard-forbidden pontoon-forbidden fortification-forbidden
;            charge-plus-1 river-frozen
;   雪暴   ：los-adj bombard-forbidden pontoon-forbidden fortification-forbidden
;            charge-plus-1 river-frozen arstar-to-melee；infantry-factor-low、
;            move-double
;   霜冻   ：pontoon-forbidden fortification-forbidden river-frozen
;   下雨   ：los-adj bombard-forbidden；artillery-factor-low；
;            extinguishes-fire
;   雷暴   ：los-adj bombard-forbidden charge-plus-1 arstar-to-melee；
;            artillery-factor-low、infantry-factor-low、move-double、
;            extinguishes-fire
;   泥泞   ：bombard-mod-2；fortification-forbidden；
;            artillery-factor-adjacent-low、move-double
;   雾霭   ：los-adj bombard-forbidden
;   夜晚   ：los-adj bombard-forbidden fortification-forbidden
;   炎热   ：bombard-mod-1 charge-plus-1；artillery-factor-low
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
; 24 的动作型规则：
;   r24.35/24.36 打出卡牌（play-card / play-tactical-card-combat）
;   r24.31–24.33 抓牌、卡牌环节起止（draw-card / begin-card-phase）
; 24.4 的卡牌移动力、24.5 的模式卡、24.6/24.7 的卡牌类型是动作的效果/数据。
;
; 卡牌本身是数据：类型、移动力（步/骑）、胜利点数、事件，用静态谓词/函数
; 表示；play-card 只做“打出 + 应用移动力 + 计分 + 标记”，事件效果按卡牌
; 类型另加条件效果（本域给出骨架）。
; ============================================================
  ; ---------- 24.31–24.33：卡牌环节开始，清空本回合已打出的牌与旧移动力 ----------
  (:action begin-card-phase
    :parameters (?s - side)
    :precondition (and (phase-card-start) (active ?s))
    :effect (and
      (not (phase-card-start))
      (not (card-played ?s))
      (not (card-mp-active ?s))
    )
  )

  ; 24.33：每个己方卡牌环节至多一张牌；24.34/24.36 的例外由前置处理
  ; 规则 r24.3.5.1
  (:action play-card
    :parameters (?c - card ?s - side)
    :precondition (and
      (phase-card)
      (in-hand ?c ?s)
      (not (played ?c))
      (not (card-type ?c mode))
      (not (card-played ?s))
      (or (not (night)) (reward-card ?c))
    )
    :effect (and
      (played ?c)
      (not (in-hand ?c ?s))
      (card-played ?s)
      (card-mp-active ?s)
      ; 24.37：效果持续到下一个己方卡牌环节（由 begin-card-phase 清除）
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (increase (score ?s) (vp ?c))
      ; 24.38：长期生效卡（★）放地图边缘，效果持续到结束
      (when (not (long-term ?c)) (discarded ?c))
    )
  )

  ; ---------- 24.52：打出模式卡（第一回合，按点数升序） ----------
  ; 最后一张模式卡决定第一回合移动力：每次都写入第一回合移动力，
  ; 后打的牌覆盖先打的牌。
  (:action play-mode-card
    :parameters (?c - card ?s - side)
    :precondition (and
      (phase-card)
      (in-hand ?c ?s)
      (card-type ?c mode)
      (not (played ?c))
      (not (night))
    )
    :effect (and
      (played ?c)
      (not (in-hand ?c ?s))
      (card-mp-active ?s)
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (increase (score ?s) (vp ?c))
      (when (not (long-term ?c)) (discarded ?c))
    )
  )

  ; ---------- 24.3：从牌堆顶抓牌（自动流程的非规则动作） ----------
  ; 牌堆顶由问题文件给出 in-deck；一次只把一张牌移入手牌。
  (:action draw-card
    :parameters (?c - card ?s - side)
    :precondition (and
      (phase-card)
      (in-deck ?c)
      (not (in-hand ?c ?s))
      (not (played ?c))
    )
    :effect (and
      (not (in-deck ?c))
      (in-hand ?c ?s)
    )
  )

  ; ---------- 24.36/24.81：战斗阶段打出战术卡 ----------
  ; 战斗阶段每方每阶段最多一张战术卡；此时忽略卡牌的移动力，不设置
  ; side-*-mp，只登记 played/combat-card-played 与胜利点数。
  (:action play-tactical-card-combat
    :parameters (?c - card ?s - side)
    :precondition (and
      (phase-combat)
      (in-hand ?c ?s)
      (card-type ?c tactical)
      (not (played ?c))
      (not (combat-card-played ?s))
    )
    :effect (and
      (played ?c)
      (not (in-hand ?c ?s))
      (combat-card-played ?s)
      (increase (score ?s) (vp ?c))
      (when (not (long-term ?c)) (discarded ?c))
    )
  )

  ; 24.8：每个战斗阶段清空战术卡已打出标记（由控制层在阶段开始调用）
  (:action begin-combat-card-phase
    :parameters ()
    :precondition (phase-combat-start)
    :effect (forall (?s - side) (not (combat-card-played ?s)))
  )

  ; 24.33/24.35：非第一回合，每个己方卡牌环节必须打出一张牌；
  ; phase-card-end 由控制层在该玩家准备结束卡牌环节时置真。

; ============================================================
; 接口与边界：
;   24.3 抓牌：draw-card 把 in-deck 的牌移入手牌；牌堆顺序由问题数据给出。
;     24.33 普通牌每个己方卡牌环节至多 1 张（card-played 由 begin-card-phase 清除）；
;     24.31/24.52 的第一回合模式卡可多张按序号打出，不受 card-played 限制；
;     “必须打出 1 张”由 phase-card-end 的 :constraints 表达（classical track
;     删除了全部约束，因此 classical 不强制执行）；24.36 的战术卡单独处理。
;   24.4 卡牌移动力：`inf-mp`/`cav-mp` 是卡牌顶部 4/6 的值，打出后适用于
;     己方所有单位直到下一次己方卡牌环节（card-mp-active）；轻骑兵额外 +1；
;     24.41 将领与侦骑始终用算子印刷移动力；7 已排除这两类，轻骑兵 +1 已写。
;   24.31 第一回合模式卡：双方从模式牌堆抓指定数量，先手先打、后手后打，
;     未使用的放一边移出游戏；24.52 按点数升序打出；24.53 最后一张模式卡
;     决定该方第一回合移动力。
;   24.36 战术卡：可在己方/敌方战斗阶段打出；在卡牌环节打出时用 4/6 移动力
;     并忽略事件（play-card）；战斗阶段由 play-tactical-card-combat 处理，
;     忽略卡牌移动力、只登记战斗阶段使用次数与胜利点数。
;   24.37 生效回合：效果在被打出的阶段生效，持续到下一个己方卡牌环节；
;     24.38 长期生效卡（★）持续到游戏结束/被敌方视线发现/掷骰决定。
;   24.39 侦骑与将领：除非明确提到，侦骑与将领忽略卡牌指示；将领忽略模式卡
;     （卡 2“推迟开始”除外）。7 已消费 card-mp-active，并在卡牌移动力上排除
;     将领、侦骑；逐卡例外仍需问题数据。
;   24.23 弃牌与胜利点：使用后正面朝上放弃牌堆；每天结束记录当日打出的
;     胜利点数；夜晚 AM 结算净胜利点后洗回主牌堆；候补增援进场卡永久移出。
; ============================================================
)
