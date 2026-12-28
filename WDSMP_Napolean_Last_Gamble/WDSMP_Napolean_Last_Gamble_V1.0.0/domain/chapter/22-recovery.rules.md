<!--
每段规则：
  【规则】<规则原文 / 章节号>
  【方言】<所用方言>
  【代码】<PDDL 代码>
方言标签：
  [经典] PDDL1.2/ADL        [数值] PDDL2.1/3.1        [派生] PDDL2.2
  [约束] PDDL3              [HDDL] 层次任务            [随机] PPDDL/RDDL
  [多智] MA-PDDL            [认知] EPDDL              [连续] PDDL+
-->
# 22-recovery 多方言规则源

;; 【规则】22-recovery 领域声明
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 规则主干：域声明：本章类型、常量与谓词。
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
    (casualty-recorded ?u - unit)
    (can-reorganize ?l - leader ?u - combat-unit)
    (can-reorganize-vedette ?l - leader ?v - vedette)
    (eliminated ?u - unit)
    (empty ?h - hex)
    (ezoc__recovery ?h - hex)
    (formation-of ?u - unit ?f - formation)
    (general-retreat-bonus ?u - unit)
    (in-range4 ?l - leader ?x - object)
    (is-commander ?l - leader)
    (low-morale-unit ?u - unit)
    (night)
    (ooc ?l - leader)
    (phase-command-start)
    (phase-recovery)
    (phase-recovery-start)
    (phase-reorg)
    (phase-reorg-start)
    (recon-eliminated ?v - vedette)
    (recovered ?u - unit)
    (recovery-tested ?u - unit)
    (reduced ?u - unit)
    (reorg-checked ?u - unit)
    (reorg-ooc ?o - unit)
    (same-org ?u - combat-unit ?o - officer)
    (same-org-vedette ?v - vedette ?o - officer)
    (side-of ?u - unit ?s - side)
    (vedette ?u - unit)
    (waiting ?u - unit)
  )

;; 【规则】22-recovery 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：数值声明：本章使用的数值函数。
(:functions
    (av ?u - unit)
    (casualty-marker ?f - formation)
    (full-strength-count ?u - unit)
    (printed-av ?u - unit)
  )

;; 【规则】22-recovery action — ---------- 22.12 的辅助：控制层在回复环节开始时置 phase-recovery-start ----------
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 规则主干：22.12 的辅助：控制层在回复环节开始时置 phase-recovery-start
(:action begin-recovery-phase
    :parameters ()
    :precondition (and (phase-recovery) (phase-recovery-start))
    :effect (and
      (not (phase-recovery-start))
      (forall (?u - combat-unit) (not (recovery-tested ?u)))
    )
  )

;; 【规则】22-recovery action
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 规则主干：22-recovery action
(:action begin-reorg-phase
    :parameters ()
    :precondition (and (phase-reorg) (phase-reorg-start))
    :effect (and (not (phase-reorg-start))
      (forall (?u - combat-unit) (not (reorg-checked ?u))))
  )

;; 【规则】22-recovery action — ---------- r22.1.2.1：22.12 回复（每单位每环节一次；用所印主动值；当前玩家） ----------
;; 【方言】[随机] PPDDL；[数值] PDDL2.1
;; 【代码】
;; 规则主干：r22.1.2.1：22.12 回复（每单位每环节一次；用所印主动值；当前玩家）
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

;; 【规则】22-recovery action — ---------- r22.1.3.1：22.13 夜晚自动回复（环节开始一次性） ----------
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 规则主干：r22.1.3.1：22.13 夜晚自动回复（环节开始一次性）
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

;; 【规则】22-recovery derived — ---------- 22.23/22.24 派生：谁能重组谁、谁不脱离指挥 ----------
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：22.23/22.24 派生：谁能重组谁、谁不脱离指挥
(:derived (is-commander ?l - leader)
    (or (exists (?c - commander) (= ?c ?l))
        (exists (?co - commander-officer) (= ?co ?l))))

;; 【规则】22-recovery derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：22-recovery derived
(:derived (can-reorganize ?l - leader ?u - combat-unit)
    (or
      (exists (?o - officer) (and (= ?o ?l) (same-org ?u ?o)))
      (and (is-commander ?l)
           (exists (?o - officer) (and (in-range4 ?l ?o) (same-org ?u ?o))))))

;; 【规则】22-recovery derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：22-recovery derived
(:derived (can-reorganize-vedette ?l - leader ?v - vedette)
    (or
      (exists (?o - officer) (and (= ?o ?l) (same-org-vedette ?v ?o)))
      (and (is-commander ?l)
           (exists (?o - officer) (and (in-range4 ?l ?o) (same-org-vedette ?v ?o))))))

;; 【规则】22-recovery action — ---------- 22.22 + 22.24：重组（2 个战斗单位 + 0–3 个侦骑） ----------
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：22.22 + 22.24：重组（2 个战斗单位 + 0–3 个侦骑）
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

;; 【规则】22-recovery action
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：22-recovery action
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

;; 【规则】22-recovery action
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：22-recovery action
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

;; 【规则】22-recovery action
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：22-recovery action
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

;; 【规则】22-recovery action — ---------- 22.22 堆叠超限时可移开原格单位（非规则动作） ----------
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 规则主干：22.22 堆叠超限时可移开原格单位（非规则动作）
(:action displace-unit
    :parameters (?u - unit ?h ?to - hex)
    :precondition (and (phase-reorg) (at ?u ?h) (adjacent ?h ?to) (empty ?to))
    :effect (and (not (at ?u ?h)) (at ?u ?to))
  )

;; 【规则】22-recovery action — ---------- 22.23 + 21.2：低士气编制重组时的消灭风险（5–6 消灭） ----------
;; 【方言】[随机] PPDDL
;; 【代码】
;; 规则主干：22.23 + 21.2：低士气编制重组时的消灭风险（5–6 消灭）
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

;; 【规则】22-recovery action — 20.51 + 21.2：全体撤退命令下达回合，低士气部队重组掷骰 +1。 / 正常 5-6 消灭（2/6）；+1 后 4-6 消灭（3/6）。
;; 【方言】[随机] PPDDL
;; 【代码】
;; 规则主干：20.51 + 21.2：全体撤退命令下达回合，低士气部队重组掷骰 +1。正常 5-6 消灭（2/6）；+1 后 4-6 消灭（3/6）。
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

;; 【规则】22-recovery action — ---------- 22.24：下一己方指挥环节开始清除脱离指挥标记 ----------
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 规则主干：22.24：下一己方指挥环节开始清除脱离指挥标记
(:action clear-reorg-ooc
    :parameters ()
    :precondition (phase-command-start)
    :effect (and
      (forall (?o - unit) (not (reorg-ooc ?o)))
      (forall (?l - leader) (not (ooc ?l)))
    )
  )

;; 【规则】22-recovery action — ---------- 22.25：侦骑进入等待回复栏（战斗/侦察两种来源） ----------
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 规则主干：22.25：侦骑进入等待回复栏（战斗/侦察两种来源）
(:action vedette-to-waiting
    :parameters (?v - vedette)
    :precondition (and (eliminated ?v) (not (waiting ?v)) (not (recovered ?v)))
    :effect (and (waiting ?v) (not (eliminated ?v)))
  )

;; 【规则】22-recovery action
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 规则主干：22-recovery action
(:action recon-vedette-to-waiting
    :parameters (?v - vedette)
    :precondition (recon-eliminated ?v)
    :effect (and (waiting ?v) (not (recon-eliminated ?v)))
  )

;; 【规则】22-recovery 认知层 — 回复/重组检定与结果的观察与公告
;; 【方言】[认知] E-PDDL
;; 【代码】
;; 规则主干：回复/重组检定与结果的观察与公告
; ============================================================
; E-PDDL 认知层（Fabiano et al. 2021, arXiv:2107.08739；本工程 profile）
; requirements: :strips :negative-preconditions :typing :conditional-effects :mep
;   （requirements 由 epddl 轨道合成；本块不写 :requirements/:types/:predicates 声明）
; Agent: agent 为 E-PDDL 内建对象类型；agent 常量 red/blue 由问题实例 (:agent red blue) 给出。
; 模态: [?i]φ = agent ?i 知道 φ（只冻结个体知识算子；共同知识本轮不作必需项）。
; 观察层语义:
;   - [经典]/[数值]/[派生] 块中未写 :act_type 的动作在 epddl 轨道默认 ontic + public；
;   - sensing: 仅执行者 fully observant（私有地获得 effect 中的结果）；正在观察的
;     他人 (looking ?j) 为 partial observer（知道动作发生、不知道结果）；
;   - announcement: 执行者把已知命题公开，观察者据此更新知识；
;   - (looking ?i - agent) 是 E-PDDL 注意力谓词，按契约 §3 D09 的观察者公式使用。
; 本章内容:
;   - recovery-tested / recovered / reorg-checked / waiting 是状态事实；
;     本块用 sensing 观察回复/重组检定，用 announcement 公告回复结果。
;   - 22.2 一次带回 2 个战斗单位 + 0–3 个侦骑需要动态堆叠集合与基数（NOTICE §2.2 标记）。
;   - 22.12 回复与 22.23 低士气重组风险的掷骰是随机结果（NOTICE §2.8 标记）。
;   - 22.24 重组失败的自动触发/时序由控制层阶段信号驱动（NOTICE §2.7 标记）。
; 悬置（NOTICE §1，保守解释，不写 [不可落域]）:
;   - §1.6 22.24 重组侦骑时的脱离指挥例外未说明范围；保守解释：reorganize-vedette1/2/3
;     仍按普通重组处理；另“重组失败也放 OOC 标记”目前只在成功动作中设置。
;; 【不可落域】22.2 :: 一次带回 2 个战斗单位 + 0–3 个侦骑需要动态堆叠集合与基数，E-PDDL 固定对象模型没有一等堆叠对象 :: NOTICE 2.2
;; 【不可落域】22.12 :: 回复检定（用所印主动值掷骰）是随机结果，E-PDDL 没有概率效果，只能由控制层提供 :: NOTICE 2.8
;; 【不可落域】22.23 :: 低士气编制重组时的消灭风险（5–6 消灭）是随机掷骰，E-PDDL 没有概率效果 :: NOTICE 2.8
;; 【不可落域】22.24 :: 重组失败的自动触发/后续时序由控制层阶段信号驱动，E-PDDL 没有自动事件引擎 :: NOTICE 2.7
(:action announce-recovered
  :act_type announcement
  :parameters (?i - agent ?u - unit)
  :precondition (and
    (recovered ?u)
    ([?i] (recovered ?u)))
  :effect (recovered ?u)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action sense-recovery-result
  :act_type sensing
  :parameters (?i - agent ?u - unit)
  :precondition (and
    (phase-recovery)
    ([?i] (phase-recovery)))
  :effect (recovery-tested ?u)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action sense-reorg-check
  :act_type sensing
  :parameters (?i - agent ?u - unit)
  :precondition (and
    (phase-reorg)
    ([?i] (phase-reorg)))
  :effect (reorg-checked ?u)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
; ============================================================

;; 【规则】22.22/22.24 重组与 22.24 清除脱离指挥（红蓝双方 agent 版）；概率检定见 NOTICE 天花板
;; 【方言】[多智] MA-PDDL
;; 【代码】
;; 规则主干：22.22/22.24 重组与 22.24 清除脱离指挥（红蓝双方 agent 版）；概率检定见 NOTICE 天花板
; MA-PDDL 确定性档（含 :numeric-fluents）。
; NOTICE §1.6 悬置：22.24 重组侦骑的 OOC 例外口径未定（沿用普通重组处理）。
(:agents red blue)

(:action reorganize-red
  :agent red
  :parameters (?l - leader ?h - hex ?u1 ?u2 - combat-unit)
  :precondition (and
    (phase-reorg) (at ?l ?h) (not (ezoc__recovery ?h))
    (recovered ?u1) (recovered ?u2) (not (= ?u1 ?u2))
    (can-reorganize ?l ?u1) (can-reorganize ?l ?u2)
  )
  :effect (and
    (not (recovered ?u1)) (at ?u1 ?h)
    (not (recovered ?u2)) (at ?u2 ?h)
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

(:action reorganize-blue
  :agent blue
  :parameters (?l - leader ?h - hex ?u1 ?u2 - combat-unit)
  :precondition (and
    (phase-reorg) (at ?l ?h) (not (ezoc__recovery ?h))
    (recovered ?u1) (recovered ?u2) (not (= ?u1 ?u2))
    (can-reorganize ?l ?u1) (can-reorganize ?l ?u2)
  )
  :effect (and
    (not (recovered ?u1)) (at ?u1 ?h)
    (not (recovered ?u2)) (at ?u2 ?h)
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

(:action clear-reorg-ooc-red
  :agent red
  :parameters ()
  :precondition (phase-command-start)
  :effect (and
    (forall (?o - unit) (not (reorg-ooc ?o)))
    (forall (?l - leader) (not (ooc ?l)))
  )
)

(:action clear-reorg-ooc-blue
  :agent blue
  :parameters ()
  :precondition (phase-command-start)
  :effect (and
    (forall (?o - unit) (not (reorg-ooc ?o)))
    (forall (?l - leader) (not (ooc ?l)))
  )
)

;; 【不可落域】r22.1.2.1 :: 回复检定 (printed-av ?u)/6 为概率效果，MA-PDDL 确定性档不能表达（由 PPDDL/控制层承载） :: NOTICE 2.8
;; 【不可落域】22.23 :: 低士气编制重组时的消灭风险（5–6 消灭）为概率效果，MA-PDDL 确定性档不能表达 :: NOTICE 2.8
;; 【不可落域】22.2 :: 一次带回 2 个战斗单位 + 0–3 个侦骑需要动态堆叠身份与集合计数，MA-PDDL 无一等堆叠对象 :: NOTICE 2.2
;; 【不可落域】22.24 :: 重组失败的时点与后续处理需控制层阶段驱动，MA-PDDL 无事件引擎 :: NOTICE 2.7

;; 【规则】22.12/22.22/22.24：等待回复与已回复互斥；被消灭的单位不处于已回复；重编 OOC 的将领同时是 OOC。
;; 【方言】[约束] PDDL3
;; 【代码】
;; 规则主干：22.12/22.22/22.24：等待回复与已回复互斥；被消灭的单位不处于已回复；重编 OOC 的将领同时是 OOC。
(:constraints
  (and
    (always (forall (?u - unit)
      (not (and (waiting ?u) (recovered ?u)))))
    (always (forall (?u - combat-unit)
      (imply (eliminated ?u) (not (recovered ?u)))))
    (always (forall (?l - leader)
      (imply (reorg-ooc ?l) (ooc ?l))))))


;; 【规则】22.13 夜晚自动回复：PDDL+ 事件在夜晚回复环节对当前方等待回复单位一次性复原（phase-recovery-start 被消费，随后清空等待标记）。
;; 【方言】[连续] PDDL+
;; 【代码】
;; 规则主干：22.13 夜晚自动回复：PDDL+ 事件在夜晚回复环节对当前方等待回复单位一次性复原（phase-recovery-start 被消费，随后清空等待标记）。
(:event auto-recover-at-night
    :parameters (?s - side)
    :precondition (and (night) (phase-recovery-start) (active ?s))
    :effect (and
      (not (phase-recovery-start))
      (forall (?u - combat-unit)
        (when (and (waiting ?u) (side-of ?u ?s))
          (and (not (waiting ?u)) (recovered ?u) (reduced ?u) (recovery-tested ?u)))))
  )

;; 【规则】22-recovery 行动层 HTN（HDDL 1.0）：回复、夜间自动回复、重组、重组 OOC、低士气重组风险、等待回复栏
;; 【方言】[HDDL] 层次任务
;; 【代码】
;; 规则主干：22-recovery 行动层 HTN（HDDL 1.0）：回复、夜间自动回复、重组、重组 OOC、低士气重组风险、等待回复栏
; ------------------------------------------------------------
; 22-recovery — HDDL 1.0（:typing :hierarchy :negative-preconditions）
; 输入谓词（问题数据/控制层预计算）：recovery-succeeds（回复检定结果）、can-reorganize、
;   can-reorganize-vedettes、is-commander、ezoc__recovery、reorg-risk-eliminate（重组检定结果）。
; 阶段谓词 phase-recovery / phase-recovery-start / phase-reorg / phase-reorg-start /
;   phase-command-start 由控制层在 22 回复与重组环节置真。
; NOTICE §1.6 悬置：22.24 重组侦骑时的脱离指挥例外未定义，本域按普通重组后统一放置 OOC 保守表示。
; ------------------------------------------------------------
(define (domain napoleon-recovery-hddl)
  (:requirements :typing :hierarchy :negative-preconditions)
  (:types
    hex side - object
    unit - object
    combat-unit - unit
    vedette - unit
  )
  (:predicates
    (phase-recovery)
    (phase-recovery-start)
    (phase-reorg)
    (phase-reorg-start)
    (phase-command-start)
    (night)
    (active ?s - side)
    (side-of ?u - unit ?s - side)
    (at ?u - unit ?h - hex)
    (adjacent ?h1 ?h2 - hex)
    (empty ?h - hex)
    (waiting ?u - unit)
    (recovered ?u - unit)
    (reduced ?u - unit)
    (recovery-tested ?u - unit)
    (recovery-succeeds ?u - unit)
    (can-reorganize ?l - unit ?u - combat-unit)
    (can-reorganize-vedettes ?l - unit)
    (vedettes-reattached ?l - unit)
    (ezoc__recovery ?h - hex)
    (is-commander ?l - unit)
    (reorg-performed ?l - unit)
    (reorg-checked ?u - unit)
    (low-morale-unit ?u - unit)
    (general-retreat-bonus ?u - unit)
    (reorg-risk-eliminate ?u - unit)
    (eliminated ?u - unit)
    (ooc ?l - unit)
    (reorg-ooc ?l - unit)
    (casualty-recorded ?u - unit)
    (vedette ?v - unit)
    (recon-eliminated ?v - vedette)
  )
  ;; 【不可落域】r22.1.2.1 :: HDDL 无概率效果，回复检定的随机结果由控制层随机源判定后以 recovery-succeeds 提供 :: NOTICE 2.8
  ;; 【不可落域】22.23 :: HDDL 无概率效果，低士气重组检定由控制层随机源判定后以 reorg-risk-eliminate 提供 :: NOTICE 2.8
  ;; 【不可落域】22.2 :: 无一等堆叠对象与动态集合聚合，一次带回 2 个战斗单位与 0–3 个侦骑由问题数据给定 :: NOTICE 2.2
  ;; 【不可落域】22.24 :: 重组失败与 OOC 的时机依赖控制层阶段时序，HDDL 无事件引擎 :: NOTICE 2.7
  (:tasks
    (recovery-phase-begin)
    (unit-recovery ?u - combat-unit ?s - side)
    (night-recovery ?u - combat-unit ?s - side)
    (reorg-phase-begin)
    (reorganize-task ?l - unit ?h - hex ?u1 ?u2 - combat-unit)
    (reorganize-vedettes-task ?l - unit ?h - hex ?u1 ?u2 - combat-unit)
    (reorg-ooc-task ?l - unit)
    (displace-unit-task ?u - unit ?h ?to - hex)
    (vedette-reorg-risk ?u - combat-unit)
    (vedette-reorg-risk-general ?u - combat-unit)
    (clear-ooc-task ?l - unit)
    (vedette-waiting-task ?v - vedette)
    (recon-vedette-waiting-task ?v - vedette)
    (recovery-phase ?u - combat-unit ?s - side ?l - unit ?h - hex)
  )
  (:action begin-recovery-phase
    :parameters ()
    :precondition (and (phase-recovery) (phase-recovery-start))
    :effect (and (not (phase-recovery-start)))
  )
  (:action begin-reorg-phase
    :parameters ()
    :precondition (and (phase-reorg) (phase-reorg-start))
    :effect (and (not (phase-reorg-start)))
  )
  (:action recover-success
    :parameters (?u - combat-unit ?s - side)
    :precondition (and
      (phase-recovery)
      (waiting ?u)
      (not (night))
      (not (phase-recovery-start))
      (not (recovery-tested ?u))
      (side-of ?u ?s)
      (active ?s)
      (recovery-succeeds ?u)
    )
    :effect (and
      (not (waiting ?u))
      (recovered ?u)
      (reduced ?u)
      (recovery-tested ?u)
    )
  )
  (:action recover-fail
    :parameters (?u - combat-unit ?s - side)
    :precondition (and
      (phase-recovery)
      (waiting ?u)
      (not (night))
      (not (phase-recovery-start))
      (not (recovery-tested ?u))
      (side-of ?u ?s)
      (active ?s)
      (not (recovery-succeeds ?u))
    )
    :effect (recovery-tested ?u)
  )
  (:action night-auto-recover
    :parameters (?u - combat-unit ?s - side)
    :precondition (and
      (phase-recovery)
      (night)
      (phase-recovery-start)
      (active ?s)
      (waiting ?u)
      (side-of ?u ?s)
    )
    :effect (and
      (not (waiting ?u))
      (recovered ?u)
      (reduced ?u)
      (recovery-tested ?u)
    )
  )
  (:action reorganize
    :parameters (?l - unit ?h - hex ?u1 ?u2 - combat-unit)
    :precondition (and
      (phase-reorg)
      (at ?l ?h)
      (not (ezoc__recovery ?h))
      (recovered ?u1)
      (recovered ?u2)
      (can-reorganize ?l ?u1)
      (can-reorganize ?l ?u2)
    )
    :effect (and
      (not (recovered ?u1))
      (at ?u1 ?h)
      (not (recovered ?u2))
      (at ?u2 ?h)
      (not (casualty-recorded ?u1))
      (not (casualty-recorded ?u2))
      (reorg-performed ?l)
    )
  )
  (:action reorganize-vedettes
    :parameters (?l - unit ?h - hex ?u1 ?u2 - combat-unit)
    :precondition (and
      (phase-reorg)
      (at ?l ?h)
      (not (ezoc__recovery ?h))
      (recovered ?u1)
      (recovered ?u2)
      (can-reorganize ?l ?u1)
      (can-reorganize ?l ?u2)
      (can-reorganize-vedettes ?l)
    )
    :effect (and
      (not (recovered ?u1))
      (at ?u1 ?h)
      (not (recovered ?u2))
      (at ?u2 ?h)
      (not (casualty-recorded ?u1))
      (not (casualty-recorded ?u2))
      (vedettes-reattached ?l)
      (reorg-performed ?l)
    )
  )
  (:action apply-reorg-ooc
    :parameters (?l - unit)
    :precondition (and (reorg-performed ?l) (not (is-commander ?l)))
    :effect (and (ooc ?l) (reorg-ooc ?l))
  )
  (:action displace-unit
    :parameters (?u - unit ?h ?to - hex)
    :precondition (and
      (phase-reorg)
      (at ?u ?h)
      (adjacent ?h ?to)
      (empty ?to)
    )
    :effect (and (not (at ?u ?h)) (at ?u ?to))
  )
  (:action low-morale-reorg-eliminate
    :parameters (?u - combat-unit)
    :precondition (and
      (phase-reorg)
      (recovered ?u)
      (low-morale-unit ?u)
      (not (general-retreat-bonus ?u))
      (not (reorg-checked ?u))
      (reorg-risk-eliminate ?u)
    )
    :effect (and (eliminated ?u) (not (recovered ?u)) (reorg-checked ?u))
  )
  (:action low-morale-reorg-survive
    :parameters (?u - combat-unit)
    :precondition (and
      (phase-reorg)
      (recovered ?u)
      (low-morale-unit ?u)
      (not (general-retreat-bonus ?u))
      (not (reorg-checked ?u))
      (not (reorg-risk-eliminate ?u))
    )
    :effect (and (not (eliminated ?u)) (reorg-checked ?u))
  )
  (:action low-morale-reorg-general-eliminate
    :parameters (?u - combat-unit)
    :precondition (and
      (phase-reorg)
      (recovered ?u)
      (low-morale-unit ?u)
      (general-retreat-bonus ?u)
      (not (reorg-checked ?u))
      (reorg-risk-eliminate ?u)
    )
    :effect (and (eliminated ?u) (not (recovered ?u)) (reorg-checked ?u))
  )
  (:action low-morale-reorg-general-survive
    :parameters (?u - combat-unit)
    :precondition (and
      (phase-reorg)
      (recovered ?u)
      (low-morale-unit ?u)
      (general-retreat-bonus ?u)
      (not (reorg-checked ?u))
      (not (reorg-risk-eliminate ?u))
    )
    :effect (and (not (eliminated ?u)) (reorg-checked ?u))
  )
  (:action clear-ooc-leader
    :parameters (?l - unit)
    :precondition (and (phase-command-start) (ooc ?l))
    :effect (not (ooc ?l))
  )
  (:action clear-reorg-ooc-unit
    :parameters (?o - unit)
    :precondition (and (phase-command-start) (reorg-ooc ?o))
    :effect (not (reorg-ooc ?o))
  )
  (:action vedette-to-waiting
    :parameters (?v - vedette)
    :precondition (and
      (eliminated ?v)
      (not (waiting ?v))
      (not (recovered ?v))
    )
    :effect (and (waiting ?v) (not (eliminated ?v)))
  )
  (:action recon-vedette-to-waiting
    :parameters (?v - vedette)
    :precondition (and (recon-eliminated ?v))
    :effect (and (waiting ?v) (not (recon-eliminated ?v)))
  )
  (:method m-recovery-phase-begin
    :parameters ()
    :task (recovery-phase-begin)
    :precondition (and (phase-recovery) (phase-recovery-start))
    :ordered-subtasks (and (t1 (begin-recovery-phase)))
  )
  (:method m-night-recovery
    :parameters (?u - combat-unit ?s - side)
    :task (night-recovery ?u ?s)
    :precondition (and
      (phase-recovery)
      (night)
      (phase-recovery-start)
      (active ?s)
      (waiting ?u)
      (side-of ?u ?s)
    )
    :ordered-subtasks (and (t1 (night-auto-recover ?u ?s)))
  )
  (:method m-recover-success
    :parameters (?u - combat-unit ?s - side)
    :task (unit-recovery ?u ?s)
    :precondition (and
      (phase-recovery)
      (waiting ?u)
      (not (night))
      (not (phase-recovery-start))
      (not (recovery-tested ?u))
      (side-of ?u ?s)
      (active ?s)
      (recovery-succeeds ?u)
    )
    :ordered-subtasks (and (t1 (recover-success ?u ?s)))
  )
  (:method m-recover-fail
    :parameters (?u - combat-unit ?s - side)
    :task (unit-recovery ?u ?s)
    :precondition (and
      (phase-recovery)
      (waiting ?u)
      (not (night))
      (not (phase-recovery-start))
      (not (recovery-tested ?u))
      (side-of ?u ?s)
      (active ?s)
      (not (recovery-succeeds ?u))
    )
    :ordered-subtasks (and (t1 (recover-fail ?u ?s)))
  )
  (:method m-reorg-phase-begin
    :parameters ()
    :task (reorg-phase-begin)
    :precondition (and (phase-reorg) (phase-reorg-start))
    :ordered-subtasks (and (t1 (begin-reorg-phase)))
  )
  (:method m-reorganize
    :parameters (?l - unit ?h - hex ?u1 ?u2 - combat-unit)
    :task (reorganize-task ?l ?h ?u1 ?u2)
    :precondition (and
      (phase-reorg)
      (at ?l ?h)
      (not (ezoc__recovery ?h))
      (recovered ?u1)
      (recovered ?u2)
      (can-reorganize ?l ?u1)
      (can-reorganize ?l ?u2)
    )
    :ordered-subtasks (and (t1 (reorganize ?l ?h ?u1 ?u2)))
  )
  (:method m-reorganize-vedettes
    :parameters (?l - unit ?h - hex ?u1 ?u2 - combat-unit)
    :task (reorganize-vedettes-task ?l ?h ?u1 ?u2)
    :precondition (and
      (phase-reorg)
      (at ?l ?h)
      (not (ezoc__recovery ?h))
      (recovered ?u1)
      (recovered ?u2)
      (can-reorganize ?l ?u1)
      (can-reorganize ?l ?u2)
      (can-reorganize-vedettes ?l)
    )
    :ordered-subtasks (and (t1 (reorganize-vedettes ?l ?h ?u1 ?u2)))
  )
  (:method m-reorg-ooc
    :parameters (?l - unit)
    :task (reorg-ooc-task ?l)
    :precondition (and (reorg-performed ?l) (not (is-commander ?l)))
    :ordered-subtasks (and (t1 (apply-reorg-ooc ?l)))
  )
  (:method m-displace-unit
    :parameters (?u - unit ?h ?to - hex)
    :task (displace-unit-task ?u ?h ?to)
    :precondition (and (phase-reorg) (at ?u ?h) (adjacent ?h ?to) (empty ?to))
    :ordered-subtasks (and (t1 (displace-unit ?u ?h ?to)))
  )
  (:method m-vedette-reorg-risk-eliminate
    :parameters (?u - combat-unit)
    :task (vedette-reorg-risk ?u)
    :precondition (and
      (phase-reorg)
      (recovered ?u)
      (low-morale-unit ?u)
      (not (general-retreat-bonus ?u))
      (not (reorg-checked ?u))
      (reorg-risk-eliminate ?u)
    )
    :ordered-subtasks (and (t1 (low-morale-reorg-eliminate ?u)))
  )
  (:method m-vedette-reorg-risk-survive
    :parameters (?u - combat-unit)
    :task (vedette-reorg-risk ?u)
    :precondition (and
      (phase-reorg)
      (recovered ?u)
      (low-morale-unit ?u)
      (not (general-retreat-bonus ?u))
      (not (reorg-checked ?u))
      (not (reorg-risk-eliminate ?u))
    )
    :ordered-subtasks (and (t1 (low-morale-reorg-survive ?u)))
  )
  (:method m-vedette-reorg-risk-general-eliminate
    :parameters (?u - combat-unit)
    :task (vedette-reorg-risk-general ?u)
    :precondition (and
      (phase-reorg)
      (recovered ?u)
      (low-morale-unit ?u)
      (general-retreat-bonus ?u)
      (not (reorg-checked ?u))
      (reorg-risk-eliminate ?u)
    )
    :ordered-subtasks (and (t1 (low-morale-reorg-general-eliminate ?u)))
  )
  (:method m-vedette-reorg-risk-general-survive
    :parameters (?u - combat-unit)
    :task (vedette-reorg-risk-general ?u)
    :precondition (and
      (phase-reorg)
      (recovered ?u)
      (low-morale-unit ?u)
      (general-retreat-bonus ?u)
      (not (reorg-checked ?u))
      (not (reorg-risk-eliminate ?u))
    )
    :ordered-subtasks (and (t1 (low-morale-reorg-general-survive ?u)))
  )
  (:method m-clear-ooc
    :parameters (?l - unit)
    :task (clear-ooc-task ?l)
    :precondition (and (phase-command-start))
    :ordered-subtasks (and
      (t1 (clear-ooc-leader ?l))
      (t2 (clear-reorg-ooc-unit ?l))
    )
  )
  (:method m-vedette-to-waiting
    :parameters (?v - vedette)
    :task (vedette-waiting-task ?v)
    :precondition (and (eliminated ?v) (not (waiting ?v)) (not (recovered ?v)))
    :ordered-subtasks (and (t1 (vedette-to-waiting ?v)))
  )
  (:method m-recon-vedette-to-waiting
    :parameters (?v - vedette)
    :task (recon-vedette-waiting-task ?v)
    :precondition (and (recon-eliminated ?v))
    :ordered-subtasks (and (t1 (recon-vedette-to-waiting ?v)))
  )
  (:method m-recovery-phase
    :parameters (?u - combat-unit ?s - side ?l - unit ?h - hex)
    :task (recovery-phase ?u ?s ?l ?h)
    :precondition (and (phase-recovery) (phase-recovery-start) (active ?s) (side-of ?u ?s))
    :subtasks (and
      (t1 (recovery-phase-begin))
      (t2 (unit-recovery ?u ?s))
    )
    :ordering (and (< t1 t2))
  )
)

;; 【规则】22-recovery — RDDL 2.0（IPPC 2011）自包含模型：回复/夜间自动回复/重组/低士气风险/等待回复（22.1-22.25）
;; 【方言】[随机] RDDL
;; 【代码】
// 规则主干：RDDL 2.0（IPPC 2011）自包含模型：回复/夜间自动回复/重组/低士气风险/等待回复（22.1-22.25）
// 22-recovery — RDDL 2.0 (IPPC 2011) self-contained model
// source: domain/chapter/22-recovery.rules.md
// 22.12 begin-recovery-phase clears recovery-tested; recover-unit: in the
// recovery phase a waiting unit of the active side (not at night, not the
// start flag) is tested once with printed-av/6 (Bernoulli intermediate); on
// success it leaves waiting, becomes recovered/reduced and is marked tested.
// 22.13 night-auto-recovery: with night + phase-recovery-start the active side
// automatically recovers all its waiting units.
// 22.22/22.24 reorganize: in the reorganization phase a leader (at its hex,
// not in EZOC) returns two recovered combat units (can-reorganize data,
// distinctness by an aggregate count >= 2) to its hex; casualty markers drop
// by their full-strength counts, casualty-recorded clears, and a non-commander
// leader becomes ooc + reorg-ooc.  clear-reorg-ooc at the next command start
// clears those marks.
// 22.23/21.2 low-morale-reorg-check: a recovered low-morale combat unit is
// eliminated with probability 2/6 (3/6 with the general-retreat bonus), tested
// once per phase (Bernoulli intermediates).  reorg-checked records the test.
// 22.25 vedette-to-waiting: an eliminated vedette moves to the waiting box.
// The fixed-arity reorganize-vedette1/2/3 expansions (0-3 vedettes) are the
// same transition with 1/2/3 extra recovered vedettes; the base reorganize
// above carries the combat-unit part and the comments record the vedette part.
// NOTICE §5.1: active/printed-av/can-reorganize/EZOC/formation data are problem
// data. NOTICE §1.6 悬置：22.24 重组侦骑的 OOC 例外与失败时序未定；本块按普通
// 重组的逐单位 OOC 规则保守处理。
domain recovery-22 {
	requirements = { reward-deterministic };

	types {
		unit : object;
		hex : object;
		side : object;
		formation : object;
	};

	pvariables {
		side-of(unit, side) : { non-fluent, bool, default = false };
		active(side) : { non-fluent, bool, default = false };
		is-commander(unit) : { non-fluent, bool, default = false };
		low-morale(unit) : { non-fluent, bool, default = false };
		general-retreat-bonus(unit) : { non-fluent, bool, default = false };
		printed-av(unit) : { non-fluent, int, default = 1 };
		formation-of(unit, formation) : { non-fluent, bool, default = false };
		full-strength-count(unit) : { non-fluent, int, default = 1 };
		can-reorganize(unit, unit) : { non-fluent, bool, default = false };
		vedette(unit) : { non-fluent, bool, default = false };
		ezoc__recovery(hex) : { non-fluent, bool, default = false };

		at(unit, hex) : { state-fluent, bool, default = false };
		waiting(unit) : { state-fluent, bool, default = false };
		recovered(unit) : { state-fluent, bool, default = false };
		reduced(unit) : { state-fluent, bool, default = false };
		recovery-tested(unit) : { state-fluent, bool, default = false };
		reorg-checked(unit) : { state-fluent, bool, default = false };
		ooc(unit) : { state-fluent, bool, default = false };
		reorg-ooc(unit) : { state-fluent, bool, default = false };
		eliminated(unit) : { state-fluent, bool, default = false };
		casualty-recorded(unit) : { state-fluent, bool, default = false };
		casualty-marker(formation) : { state-fluent, int, default = 0 };
		phase-recovery : { state-fluent, bool, default = false };
		phase-recovery-start : { state-fluent, bool, default = false };
		phase-reorg : { state-fluent, bool, default = false };
		phase-reorg-start : { state-fluent, bool, default = false };
		phase-command-start : { state-fluent, bool, default = false };
		night : { state-fluent, bool, default = false };

		recover-success(unit) : { interm-fluent, bool, level = 1 };
		reorg-kill-normal(unit) : { interm-fluent, bool, level = 1 };
		reorg-kill-bonus(unit) : { interm-fluent, bool, level = 1 };

		begin-recovery-phase : { action-fluent, bool, default = false };
		begin-reorg-phase : { action-fluent, bool, default = false };
		recover-unit(unit) : { action-fluent, bool, default = false };
		night-auto-recovery(side) : { action-fluent, bool, default = false };
		reorganize(unit, unit, unit) : { action-fluent, bool, default = false };
		low-morale-reorg-check(unit) : { action-fluent, bool, default = false };
		low-morale-reorg-check-general-retreat(unit) : { action-fluent, bool, default = false };
		clear-reorg-ooc : { action-fluent, bool, default = false };
		vedette-to-waiting(unit) : { action-fluent, bool, default = false };
		control-begin-recovery : { action-fluent, bool, default = false };
		control-begin-reorg : { action-fluent, bool, default = false };
		control-begin-command : { action-fluent, bool, default = false };
		control-set-night : { action-fluent, bool, default = false };
		control-clear-night : { action-fluent, bool, default = false };
	};

	cpfs {
		// 22.12: printed AV / 6; 22.23: 2/6 normal, 3/6 with general-retreat bonus
		recover-success(?u) = Bernoulli( printed-av(?u) / 6.0 );
		reorg-kill-normal(?u) = Bernoulli( 2/6 );
		reorg-kill-bonus(?u) = Bernoulli( 3/6 );

		at'(?u, ?h) =
			if ( ( exists_{?l : unit, ?u2 : unit} [ reorganize(?l, ?u, ?u2) ^ at(?l, ?h) ] ) |
			     ( exists_{?l : unit, ?u1 : unit} [ reorganize(?l, ?u1, ?u) ^ at(?l, ?h) ] ) )
			then KronDelta(true)
			else KronDelta(at(?u, ?h));

		waiting'(?u) =
			if ( vedette-to-waiting(?u) ) then KronDelta(true)
			else if ( ( ( exists_{?s : side} [ night-auto-recovery(?s) ^ side-of(?u, ?s) ] ) ^ waiting(?u) ) |
			          ( recover-unit(?u) ^ recover-success(?u) ) )
			then KronDelta(false)
			else KronDelta(waiting(?u));

		recovered'(?u) =
			if ( ( recover-unit(?u) ^ recover-success(?u) ) ) then KronDelta(true)
			else if ( ( exists_{?s : side} [ night-auto-recovery(?s) ^ side-of(?u, ?s) ] ) ^ waiting(?u) ) then KronDelta(true)
			else if ( ( exists_{?l : unit, ?u2 : unit} [ reorganize(?l, ?u, ?u2) ] ) |
			          ( exists_{?l : unit, ?u1 : unit} [ reorganize(?l, ?u1, ?u) ] ) )
			then KronDelta(false)
			else if ( ( low-morale-reorg-check(?u) ^ reorg-kill-normal(?u) ) |
			          ( low-morale-reorg-check-general-retreat(?u) ^ reorg-kill-bonus(?u) ) )
			then KronDelta(false)
			else KronDelta(recovered(?u));

		reduced'(?u) =
			if ( ( recover-unit(?u) ^ recover-success(?u) ) |
			     ( ( exists_{?s : side} [ night-auto-recovery(?s) ^ side-of(?u, ?s) ] ) ^ waiting(?u) ) )
			then KronDelta(true)
			else KronDelta(reduced(?u));

		recovery-tested'(?u) =
			if ( begin-recovery-phase ) then KronDelta(false)
			else if ( recover-unit(?u) | ( exists_{?s : side} [ night-auto-recovery(?s) ^ side-of(?u, ?s) ] ) )
			then KronDelta(true)
			else KronDelta(recovery-tested(?u));

		reorg-checked'(?u) =
			if ( begin-reorg-phase ) then KronDelta(false)
			else if ( low-morale-reorg-check(?u) | low-morale-reorg-check-general-retreat(?u) )
			then KronDelta(true)
			else KronDelta(reorg-checked(?u));

		eliminated'(?u) =
			if ( ( low-morale-reorg-check(?u) ^ reorg-kill-normal(?u) ) |
			     ( low-morale-reorg-check-general-retreat(?u) ^ reorg-kill-bonus(?u) ) )
			then KronDelta(true)
			else if ( vedette-to-waiting(?u) ) then KronDelta(false)
			else KronDelta(eliminated(?u));

		ooc'(?u) =
			if ( clear-reorg-ooc ) then KronDelta(false)
			else if ( ( exists_{?u1 : unit, ?u2 : unit} [ reorganize(?u, ?u1, ?u2) ^ ~is-commander(?u) ] ) )
			then KronDelta(true)
			else KronDelta(ooc(?u));

		reorg-ooc'(?u) =
			if ( clear-reorg-ooc ) then KronDelta(false)
			else if ( ( exists_{?u1 : unit, ?u2 : unit} [ reorganize(?u, ?u1, ?u2) ^ ~is-commander(?u) ] ) )
			then KronDelta(true)
			else KronDelta(reorg-ooc(?u));

		// 21.3: reorganize removes the returned combat units' full-strength counts
		casualty-marker'(?f) =
			KronDelta( casualty-marker(?f) - (
				( sum_{?l : unit, ?u1 : unit, ?u2 : unit} [
					if ( reorganize(?l, ?u1, ?u2) ^ formation-of(?u1, ?f) )
					then full-strength-count(?u1) else 0
				] ) +
				( sum_{?l : unit, ?u1 : unit, ?u2 : unit} [
					if ( reorganize(?l, ?u1, ?u2) ^ formation-of(?u2, ?f) )
					then full-strength-count(?u2) else 0
				] )
			) );

		casualty-recorded'(?u) =
			if ( ( exists_{?l : unit, ?u2 : unit} [ reorganize(?l, ?u, ?u2) ] ) |
			     ( exists_{?l : unit, ?u1 : unit} [ reorganize(?l, ?u1, ?u) ] ) )
			then KronDelta(false)
			else KronDelta(casualty-recorded(?u));

		phase-recovery' =
			if ( control-begin-recovery ) then KronDelta(true)
			else if ( control-begin-reorg | control-begin-command ) then KronDelta(false)
			else KronDelta(phase-recovery);
		phase-recovery-start' =
			if ( control-begin-recovery ) then KronDelta(true)
			else if ( begin-recovery-phase ) then KronDelta(false)
			else KronDelta(phase-recovery-start);
		phase-reorg' =
			if ( control-begin-reorg ) then KronDelta(true)
			else if ( control-begin-recovery | control-begin-command ) then KronDelta(false)
			else KronDelta(phase-reorg);
		phase-reorg-start' =
			if ( control-begin-reorg ) then KronDelta(true)
			else if ( begin-reorg-phase ) then KronDelta(false)
			else KronDelta(phase-reorg-start);
		phase-command-start' =
			if ( control-begin-command ) then KronDelta(true)
			else if ( control-begin-recovery | control-begin-reorg ) then KronDelta(false)
			else KronDelta(phase-command-start);

		night' =
			if ( control-set-night ) then KronDelta(true)
			else if ( control-clear-night ) then KronDelta(false)
			else KronDelta(night);
	};

	state-action-constraints {
		begin-recovery-phase => phase-recovery ^ phase-recovery-start;
		begin-reorg-phase => phase-reorg ^ phase-reorg-start;

		// 22.12 recover-unit
		forall_{?u : unit} [
			recover-unit(?u) =>
				phase-recovery ^ waiting(?u) ^ ~night ^ ~phase-recovery-start ^
				~recovery-tested(?u) ^
				( exists_{?s : side} [ side-of(?u, ?s) ^ active(?s) ] )
		];

		// 22.13 night auto recovery
		forall_{?s : side} [
			night-auto-recovery(?s) => phase-recovery ^ night ^ phase-recovery-start ^ active(?s)
		];

		// 22.22/22.24 reorganize (two distinct recovered combat units at the leader hex)
		forall_{?l : unit, ?u1 : unit, ?u2 : unit} [
			reorganize(?l, ?u1, ?u2) =>
				phase-reorg ^
				( exists_{?h : hex} [ at(?l, ?h) ^ ~ezoc__recovery(?h) ] ) ^
				recovered(?u1) ^ recovered(?u2) ^
				can-reorganize(?l, ?u1) ^ can-reorganize(?l, ?u2) ^
				( ( sum_{?u : unit} [
					if ( recovered(?u) ^ can-reorganize(?l, ?u) ) then 1 else 0
				] ) >= 2 )
		];

		// 22.23 low-morale reorganization checks
		forall_{?u : unit} [
			low-morale-reorg-check(?u) =>
				phase-reorg ^ recovered(?u) ^ low-morale(?u) ^
				~general-retreat-bonus(?u) ^ ~reorg-checked(?u)
		];
		forall_{?u : unit} [
			low-morale-reorg-check-general-retreat(?u) =>
				phase-reorg ^ recovered(?u) ^ low-morale(?u) ^
				general-retreat-bonus(?u) ^ ~reorg-checked(?u)
		];

		// 22.24 clear OOC at the next command start
		clear-reorg-ooc => phase-command-start;

		// 22.25 vedette to waiting
		forall_{?v : unit} [
			vedette-to-waiting(?v) => vedette(?v) ^ eliminated(?v) ^ ~waiting(?v) ^ ~recovered(?v)
		];

		control-begin-recovery => ~phase-recovery;
		control-begin-reorg => ~phase-reorg;
		control-begin-command => ~phase-command-start;
		control-set-night => ~night;
		control-clear-night => night;

		// invariants (22.12/22.22/22.24)
		forall_{?u : unit} [ waiting(?u) => ~recovered(?u) ^ ~eliminated(?u) ];
		forall_{?u : unit} [ recovered(?u) => ~waiting(?u) ];
		forall_{?u : unit} [ reorg-ooc(?u) => ooc(?u) ];
	};

	reward =
		  ( if ( ( exists_{?u : unit} [ recover-unit(?u) ] ) ) then 1 else 0 )
		+ ( if ( ( exists_{?s : side} [ night-auto-recovery(?s) ] ) ) then 1 else 0 )
		+ ( if ( ( exists_{?l : unit, ?u1 : unit, ?u2 : unit} [ reorganize(?l, ?u1, ?u2) ] ) ) then 1 else 0 )
		+ ( if ( ( exists_{?u : unit} [ low-morale-reorg-check(?u) | low-morale-reorg-check-general-retreat(?u) ] ) ) then 1 else 0 )
		+ ( if ( ( exists_{?v : unit} [ vedette-to-waiting(?v) ] ) ) then 1 else 0 );
}

non-fluents recovery-22-nf {
	domain = recovery-22;
	objects {
		unit : {
			red-leader, red-inf1, red-inf2, red-inf3, red-inf4, red-low, red-ved1
		};
		hex : { h1, h2, h3 };
		side : { red, blue };
		formation : { fr1, fr2, fr3 };
	};
	non-fluents {
		side-of(red-leader, red);
		side-of(red-inf1, red);
		side-of(red-inf2, red);
		side-of(red-inf3, red);
		side-of(red-inf4, red);
		side-of(red-low, red);
		side-of(red-ved1, red);
		active(red);
		low-morale(red-inf2);
		low-morale(red-low);
		general-retreat-bonus(red-inf2) = false;
		printed-av(red-leader) = 3;
		printed-av(red-inf1) = 4;
		printed-av(red-inf2) = 3;
		printed-av(red-inf3) = 2;
		printed-av(red-inf4) = 2;
		printed-av(red-low) = 2;
		printed-av(red-ved1) = 1;
		formation-of(red-inf1, fr1);
		formation-of(red-inf2, fr2);
		formation-of(red-inf3, fr1);
		formation-of(red-inf4, fr2);
		formation-of(red-low, fr3);
		full-strength-count(red-inf1) = 3;
		full-strength-count(red-inf2) = 3;
		full-strength-count(red-inf3) = 2;
		full-strength-count(red-inf4) = 2;
		full-strength-count(red-low) = 2;
		can-reorganize(red-leader, red-inf3);
		can-reorganize(red-leader, red-inf4);
		vedette(red-ved1);
	};
}

instance recovery-22-pilot {
	domain = recovery-22;
	non-fluents = recovery-22-nf;
	init-state {
		at(red-leader, h1);
		at(red-inf1, h1);
		at(red-inf2, h1);
		at(red-inf3, h2);
		at(red-inf4, h3);
		at(red-low, h2);
		at(red-ved1, h1);
		waiting(red-inf1) = true;
		waiting(red-inf2) = true;
		recovered(red-inf3) = true;
		recovered(red-inf4) = true;
		recovered(red-low) = true;
		eliminated(red-ved1) = true;
		reduced(red-inf1) = false;
		casualty-marker(fr1) = 2;
		casualty-marker(fr2) = 2;
		casualty-marker(fr3) = 1;
		casualty-recorded(red-inf3) = true;
		casualty-recorded(red-inf4) = true;
		phase-recovery = true;
		phase-recovery-start = true;
		phase-reorg = false;
		phase-reorg-start = false;
		phase-command-start = false;
		night = false;
	};
	max-nondef-actions = 1;
	horizon = 6;
	discount = 1.0;
}
