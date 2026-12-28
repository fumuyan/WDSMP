; ============================================================
; 《拿破仑的孤注一掷》按章模块：combat-mods（从基准 domain.pddl 重新输出）
; ============================================================
(define (domain napoleon-combat-mods)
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
    (artillery ?u - unit)
    (cavalry ?u - unit)
    (combined-arms ?u - unit)
    (committed ?s - side)
    (guard ?u - unit)
    (infantry ?u - unit)
    (napoleon ?u - unit)
    (napoleon-shift ?u - unit)
    (phase-combat)
    (side-of ?u - unit ?s - side)
    (stacked-with ?u - unit ?v - unit)
  )
  (:functions
    (column-shift ?s - side)
    (strength ?u - unit)
  )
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
)
