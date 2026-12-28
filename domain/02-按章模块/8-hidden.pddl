; ============================================================
; 《拿破仑的孤注一掷》按章模块：hidden（从基准 domain.pddl 重新输出）
; ============================================================
(define (domain napoleon-hidden)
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
    (at ?u - unit ?h - hex)
    (between ?h1 ?hm ?h2 - hex)
    (blocked-edge ?h1 ?h2 - hex)
    (enemy ?s1 ?s2 - side)
    (hidden ?u - unit)
    (line ?h1 ?h2 - hex)
    (los ?h1 ?h2 - hex)
    (obstacle-hex ?h - hex)
    (occupied ?h - hex)
    (phase-combat-end)
    (phase-combat-start)
    (revealed ?u - unit)
    (side-of ?u - unit ?s - side)
    (visible ?u - unit)
  )
  (:functions
  )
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
)
