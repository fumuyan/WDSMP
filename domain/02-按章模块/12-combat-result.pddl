; ============================================================
; 《拿破仑的孤注一掷》按章模块：combat-result（从基准 domain.pddl 重新输出）
; ============================================================
(define (domain napoleon-combat-result)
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
    (advance-pending ?a - unit)
    (at ?u - unit ?h - hex)
    (blocked-by-units ?u - unit)
    (blocked-edge ?h1 ?h2 - hex)
    (castle ?h - hex)
    (crt ?c - column ?r - roll ?res - result)
    (eliminated ?u - unit)
    (empty ?h - hex)
    (enemy ?s1 ?s2 - side)
    (enemy-occupied ?h - hex)
    (engaged ?a - unit ?d - unit)
    (ezoc-nonvedette ?s - side ?h - hex)
    (fortified ?h - hex)
    (frozen-edge ?h1 ?h2 - hex)
    (melee ?ra - roll ?rd - roll ?res - result)
    (melee-done ?a - unit ?d - unit)
    (melee-pending ?a - unit ?d - unit)
    (reduced ?u - unit)
    (retreat-blocked ?u - unit ?to - hex)
    (retreat-pending ?d - unit)
    (river-edge ?h1 ?h2 - hex)
    (side-of ?u - unit ?s - side)
    (surrounded ?u - unit)
    (vedette ?u - unit)
    (waiting ?u - unit)
  )
  (:functions
    (retreat-distance ?u - unit)
  )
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
)
