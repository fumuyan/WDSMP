; ============================================================
; 《拿破仑的孤注一掷》按章模块：zoc（从基准 domain.pddl 重新输出）
; ============================================================
(define (domain napoleon-zoc)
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
    (active ?s - side)
    (adjacent ?h1 ?h2 - hex)
    (at ?u - unit ?h - hex)
    (attacked ?u - combat-unit)
    (castle ?h - hex)
    (combat-done)
    (enemy ?s1 ?s2 - side)
    (ezoc ?s - side ?h - hex)
    (fortified ?h - hex)
    (frozen-edge ?h1 ?h2 - hex)
    (river-edge ?h1 ?h2 - hex)
    (side-of ?u - unit ?s - side)
    (zoc ?s - side ?h - hex)
  )
  (:functions
  )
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
)
