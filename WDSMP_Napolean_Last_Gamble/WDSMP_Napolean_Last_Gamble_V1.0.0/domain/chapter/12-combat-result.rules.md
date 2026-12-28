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
# 12-combat-result 多方言规则源

;; 【规则】12-combat-result 领域声明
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
    (artillery ?u - unit)
    (formation-of ?u - unit ?f - formation)
    (guard-infantry ?u - unit)
    (guard-morale-exempt ?f - formation)
    (guard-morale-pending ?f - formation)
    (low-morale-unit ?u - unit)
    (can-advance ?u - unit)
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
    (resolved ?a - unit ?d - unit)
    (retreat-blocked ?u - unit ?to - hex)
    (retreat-pending ?d - unit)
    (river-edge ?h1 ?h2 - hex)
    (side-of ?u - unit ?s - side)
    (surrounded ?u - unit)
    (vedette ?u - unit)
    (waiting ?u - unit)
  )

;; 【规则】12-combat-result 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：数值声明：本章使用的数值函数。
(:functions
    (retreat-distance ?u - unit)
  )

;; 【规则】12-combat-result action — 结构与接口，不手写 36 支。 / 规则 r12.1.1
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：结构与接口，不手写 36 支。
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

;; 【规则】12-combat-result action — 再查近战表。这里用 melee 表 + 概率效果；36 支由表生成。 / 规则 r12.2.1
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 规则主干：再查近战表。这里用 melee 表 + 概率效果；36 支由表生成。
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

;; 【规则】12-combat-result derived — 故派生只排除“非侦骑”的敌方控制区（ezoc-nonvedette）。 / 12.34：一个相邻格都进不去 = 包围（surrounded），按掷骰处置，见 retreat-no-path。
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：故派生只排除“非侦骑”的敌方控制区（ezoc-nonvedette）。12.34：一个相邻格都进不去 = 包围（surrounded），按掷骰处置，见 retreat-no-path。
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

;; 【规则】12-combat-result derived
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：12-combat-result derived
(:derived (retreat-blocked ?u - unit ?to - hex)
    (exists (?h - hex ?s - side)
      (and
        (at ?u ?h)
        (side-of ?u ?s)
        (or (enemy-occupied ?to)
            (ezoc-nonvedette ?s ?to)
            (blocked-edge ?h ?to)))))

;; 【规则】12-combat-result derived — 包围（术语表 p28）：所有相邻格 = 敌方单位、敌方控制区或禁入格边
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：包围（术语表 p28）：所有相邻格 = 敌方单位、敌方控制区或禁入格边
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

;; 【规则】12-combat-result derived — 12.34：只被“敌方单位/禁入格边”封死（区分于“只被控制区/地图边缘挡住”）
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：12.34：只被“敌方单位/禁入格边”封死（区分于“只被控制区/地图边缘挡住”）
(:derived (blocked-by-units ?u - unit)
    (exists (?h - hex)
      (and
        (at ?u ?h)
        (forall (?h2 - hex)
          (imply (adjacent ?h ?h2)
                 (or (enemy-occupied ?h2) (blocked-edge ?h ?h2)))))))

;; 【规则】12-combat-result action — 12.34：无路可退按掷骰处置，见 retreat-no-path；12.35/12.36 为接口。 / 规则 r12.3.1.1
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：12.34：无路可退按掷骰处置，见 retreat-no-path；12.35/12.36 为接口。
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

;; 【规则】12-combat-result action — “部分路径被挡”的 12.34 判定需要路径搜索，仍按接口外置。 / 规则 r12.3.4.1
;; 【方言】[随机] PPDDL
;; 【代码】
;; 规则主干：“部分路径被挡”的 12.34 判定需要路径搜索，仍按接口外置。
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

;; 【规则】12-combat-result action — 士气低落、脱离指挥不能推进；不能超过堆叠；骑兵突破后推进等。 / 规则 r12.4.1
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
;; 规则主干：士气低落、脱离指挥不能推进；不能超过堆叠；骑兵突破后推进等。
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

;; 【规则】12-combat-result 认知层 — 战斗结果/撤退/推进的观察与公开
;; 【方言】[认知] E-PDDL
;; 【代码】
;; 规则主干：战斗结果/撤退/推进的观察与公开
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
;   - engaged / resolved / retreat-pending / advance-pending / waiting 是状态事实；
;     本块用 sensing 观察战斗是否已结算、announcement 公告撤退与推进待结算。
;   - 12.1 Ex“至少一半”与结果表取整需要 floor/ceil（NOTICE §2.3 标记）。
;   - 12.2 近战 2D6 36 支随机结果与 12.3.4 无路可退的 50/50 掷骰是随机结果
;     （NOTICE §2.8 标记）。
;   - 12.4 战后推进的堆叠限制需要动态堆叠集合（NOTICE §2.2 标记）。
;   - 12.34 部分撤退路径被挡/包围需要路径搜索与最短路（NOTICE §2.5 标记）；
;     12.3 结果处理/撤退/推进的自动顺序由控制层阶段信号驱动（NOTICE §2.7 标记）。
; 悬置（NOTICE §1，保守解释，不写 [不可落域]）:
;   - §1.10 12.1/12.2：Ex 的失血分配与 Ar*/Dr* 转近战的优先级未定；
;     保守解释：apply-result 把 Ex 简化成双方结算，Ar*/Dr* 按表结果直接执行。
;   - §1.12 12.32/12.33：侦骑移开与过桥掷骰的主语/阈值未完全展开；
;     保守解释：按 12.31 的 retreat-blocked 判定，过桥沿用数值动作。
;; 【不可落域】12.1 :: Ex“至少一半”及结果表取整需要 floor/ceil 与派生数值函数，E-PDDL 数值语言无法精确表达 :: NOTICE 2.3
;; 【不可落域】12.2 :: 近战表 2D6 的 36 支随机结果需要概率效果，E-PDDL 没有概率，结果只能由控制层提供 :: NOTICE 2.8
;; 【不可落域】12.3 :: 战斗结果、撤退与推进的自动处理顺序由控制层阶段信号驱动，E-PDDL 没有自动事件引擎 :: NOTICE 2.7
;; 【不可落域】12.3.4 :: 无路可退的 50/50 消灭/等待回复掷骰是随机结果，E-PDDL 没有概率效果 :: NOTICE 2.8
;; 【不可落域】12.4 :: 战后推进不能超过堆叠、受堆叠限制需要动态堆叠集合与基数，E-PDDL 无法表达 :: NOTICE 2.2
;; 【不可落域】12.34 :: 部分撤退路径被挡/包围的判定需要图搜索与最短路，派生谓词不能递归且没有内建路径搜索 :: NOTICE 2.5
(:action announce-retreat-pending
  :act_type announcement
  :parameters (?i - agent ?u - unit)
  :precondition (and
    (retreat-pending ?u)
    ([?i] (retreat-pending ?u)))
  :effect (retreat-pending ?u)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action observe-combat-result
  :act_type sensing
  :parameters (?i - agent ?a ?d - unit ?ha ?hd - hex)
  :precondition (and
    (engaged ?a ?d)
    (at ?a ?ha)
    (at ?d ?hd)
    ([?i] (engaged ?a ?d)))
  :effect (resolved ?a ?d)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action announce-advance-pending
  :act_type announcement
  :parameters (?i - agent ?a - unit)
  :precondition (and
    (advance-pending ?a)
    ([?i] (advance-pending ?a)))
  :effect (advance-pending ?a)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
; ============================================================

;; 【规则】r12.3.1.1 撤退与 r12.4.1 战后推进（红蓝双方 agent 版）；概率/取整项见 NOTICE 天花板
;; 【方言】[多智] MA-PDDL
;; 【代码】
;; 规则主干：r12.3.1.1 撤退与 r12.4.1 战后推进（红蓝双方 agent 版）；概率/取整项见 NOTICE 天花板
; MA-PDDL 确定性档（含 :numeric-fluents）。[数值] apply-result 与 [数值] retreat / [经典] advance
; 为 agent-neutral 共享动作（查表/移动由问题数据驱动）；下面给出红/蓝双方 agent 版。
; NOTICE §1.10 悬置：12.1/12.2 Ex 与 Ar*/Dr* 的精确处理沿用保守解释（apply-result 的 Ex 双方结算）。
; NOTICE §1.12 悬置：12.32/12.33 侦骑移开与过桥掷骰口径未定（沿用 [数值] retreat 的保守解释）。
(:agents red blue)

(:action retreat-red
  :agent red
  :parameters (?u - unit ?h ?to - hex)
  :precondition (and
    (retreat-pending ?u)
    (at ?u ?h)
    (adjacent ?h ?to)
    (not (retreat-blocked ?u ?to))
  )
  :effect (and
    (not (at ?u ?h))
    (at ?u ?to)
    (decrease (retreat-distance ?u) 1)
    (when (= (retreat-distance ?u) 1) (and (not (retreat-pending ?u))))
  )
)

(:action retreat-blue
  :agent blue
  :parameters (?u - unit ?h ?to - hex)
  :precondition (and
    (retreat-pending ?u)
    (at ?u ?h)
    (adjacent ?h ?to)
    (not (retreat-blocked ?u ?to))
  )
  :effect (and
    (not (at ?u ?h))
    (at ?u ?to)
    (decrease (retreat-distance ?u) 1)
    (when (= (retreat-distance ?u) 1) (and (not (retreat-pending ?u))))
  )
)

(:action advance-red
  :agent red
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

(:action advance-blue
  :agent blue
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

;; 【不可落域】12.1 :: Ex“至少一半”与结果表取整需要 floor/ceil 及派生数值，MA-PDDL 数值语言无取整（用 retreat-distance/问题数据近似） :: NOTICE 2.3
;; 【不可落域】12.34 :: 部分路径被挡的判定需要路径搜索，MA-PDDL 派生谓词不递归且无最短路 :: NOTICE 2.5
;; 【不可落域】r12.3.4.1 :: 无路可退按 1/2 掷骰处置（waiting/eliminated）为概率效果，MA-PDDL 确定性档不能表达 :: NOTICE 2.8
;; 【不可落域】12.3 :: 撤退/推进的完整顺序由控制层阶段驱动，MA-PDDL 无事件引擎 :: NOTICE 2.7
;; 【不可落域】12.4 :: 战后推进的堆叠上限需要动态堆叠身份，MA-PDDL 无一等堆叠对象 :: NOTICE 2.2

;; 【规则】12.3/12.4：士气低落或不可推进的单位不得处于待推进；近战待结算与已结算互斥；待撤退最终必须被处理掉；消灭者不得待推进。
;; 【方言】[约束] PDDL3
;; 【代码】
;; 规则主干：12.3/12.4：士气低落或不可推进的单位不得处于待推进；近战待结算与已结算互斥；待撤退最终必须被处理掉；消灭者不得待推进。
(:constraints
  (and
    (always (forall (?a - unit)
      (imply (low-morale-unit ?a) (not (advance-pending ?a)))))
    (always (forall (?a - unit)
      (imply (advance-pending ?a) (can-advance ?a))))
    (always (forall (?a ?d - unit)
      (imply (melee-pending ?a ?d) (not (melee-done ?a ?d)))))
    (always (forall (?u - unit)
      (imply (eliminated ?u) (not (advance-pending ?u)))))
    (forall (?u - unit)
      (sometime-after (retreat-pending ?u) (not (retreat-pending ?u))))))


;; 【规则】12.4 士气低落或不可推进的单位取消待推进：PDDL+ 事件消费 advance-pending；合法推进仍由 classic 的 advance 动作执行。
;; 【方言】[连续] PDDL+
;; 【代码】
;; 规则主干：12.4 士气低落或不可推进的单位取消待推进：PDDL+ 事件消费 advance-pending；合法推进仍由 classic 的 advance 动作执行。
(:event cancel-advance
    :parameters (?a - unit)
    :precondition (and
      (advance-pending ?a)
      (or (not (can-advance ?a)) (low-morale-unit ?a)))
    :effect (not (advance-pending ?a))
  )


;; 【规则】12-combat-result 行动层 HTN（HDDL 1.0）：结果执行、近战、撤退、无路可退、战后推进
;; 【方言】[HDDL] 层次任务
;; 【代码】
;; 规则主干：12-combat-result 行动层 HTN（HDDL 1.0）：结果执行、近战、撤退、无路可退、战后推进
; ------------------------------------------------------------
; 12-combat-result — HDDL 1.0（:typing :hierarchy :negative-preconditions）
; 输入谓词（问题数据/控制层预计算）：outcome 系列（CRT 查表结果分支）、melee-outcome、
;   retreat-blocked、surrounded、nopath 输入数据、can-advance、retreat-distance-n、retreat-last-step。
; NOTICE §1.10 悬置：12.1/12.2 Ex 与 ArStar/DrStar 的精确处理未定义，本域按 outcome 系列 输入谓词
;   保守消费控制层查表结果；12.34 的路径搜索由控制层预计算成 surrounded 输入谓词。
; ------------------------------------------------------------
(define (domain napoleon-combat-result-hddl)
  (:requirements :typing :hierarchy :negative-preconditions)
  (:types
    hex formation - object
    unit - object
  )
  (:predicates
    (phase-combat)
    (at ?u - unit ?h - hex)
    (adjacent ?h1 ?h2 - hex)
    (engaged ?a - unit ?d - unit)
    (resolved ?a - unit ?d - unit)
    (result-applied ?a - unit ?d - unit)
    (outcome-ae ?a - unit ?d - unit)
    (outcome-attacker-retreat ?a - unit ?d - unit)
    (outcome-defender-retreat ?a - unit ?d - unit)
    (outcome-de ?a - unit ?d - unit)
    (outcome-ex ?a - unit ?d - unit)
    (outcome-sk ?a - unit ?d - unit)
    (eliminated ?u - unit)
    (retreat-pending ?u - unit)
    (retreat-distance-n ?u - unit)
    (retreat-last-step ?u - unit)
    (retreat-completed ?u - unit)
    (melee-pending ?a - unit ?d - unit)
    (melee-done ?a - unit ?d - unit)
    (melee-outcome ?a - unit ?d - unit)
    (can-advance ?u - unit)
    (advance-pending ?u - unit)
    (low-morale-unit ?u - unit)
    (artillery ?u - unit)
    (empty ?h - hex)
    (retreat-blocked ?u - unit ?to - hex)
    (surrounded ?u - unit)
    (nopath-waiting ?u - unit)
    (nopath-eliminating ?u - unit)
    (waiting ?u - unit)
    (guard-morale-pending ?f - formation)
    (guard-morale-trigger ?f - formation)
    (vedette ?v - unit)
    (at-eliminated-hex ?v - unit)
    (at-retreat-hex ?v - unit)
    (vedette-eliminated ?v - unit)
  )
  ;; 【不可落域】12.1 :: HDDL 无概率效果，CRT 查表与骰点结果由控制层随机源判定后以 outcome 系列 输入 :: NOTICE 2.8
  ;; 【不可落域】12.2 :: HDDL 无概率效果，36 支近战骰点表由控制层查表后以 melee-outcome 输入 :: NOTICE 2.8
  ;; 【不可落域】12.4 :: 无一等堆叠对象与动态集合聚合，战后推进的堆叠限制由问题数据给定 :: NOTICE 2.2
  (:tasks
    (combat-result-apply ?a - unit ?d - unit)
    (melee-resolution ?a - unit ?d - unit)
    (retreat-move ?u - unit ?h ?to - hex)
    (retreat-no-path-task ?u - unit ?h - hex)
    (advance-after-combat ?a - unit ?h ?to - hex)
    (vedette-propagation ?v - unit)
    (guard-morale-trigger-task ?f - formation)
    (combat-result-phase ?a - unit ?d - unit)
  )
  (:action apply-result-ae
    :parameters (?a - unit ?d - unit)
    :precondition (and (engaged ?a ?d) (resolved ?a ?d) (outcome-ae ?a ?d))
    :effect (and (eliminated ?a) (not (engaged ?a ?d)) (result-applied ?a ?d))
  )
  (:action apply-result-attacker-retreat
    :parameters (?a - unit ?d - unit)
    :precondition (and
      (engaged ?a ?d)
      (resolved ?a ?d)
      (outcome-attacker-retreat ?a ?d)
    )
    :effect (and
      (retreat-pending ?a)
      (retreat-distance-n ?a)
      (not (engaged ?a ?d))
      (result-applied ?a ?d)
    )
  )
  (:action apply-result-defender-retreat
    :parameters (?a - unit ?d - unit)
    :precondition (and
      (engaged ?a ?d)
      (resolved ?a ?d)
      (outcome-defender-retreat ?a ?d)
    )
    :effect (and
      (retreat-pending ?d)
      (retreat-distance-n ?d)
      (not (engaged ?a ?d))
      (result-applied ?a ?d)
    )
  )
  (:action apply-result-de
    :parameters (?a - unit ?d - unit)
    :precondition (and (engaged ?a ?d) (resolved ?a ?d) (outcome-de ?a ?d))
    :effect (and (eliminated ?d) (not (engaged ?a ?d)) (result-applied ?a ?d))
  )
  (:action apply-result-ex
    :parameters (?a - unit ?d - unit)
    :precondition (and (engaged ?a ?d) (resolved ?a ?d) (outcome-ex ?a ?d))
    :effect (and
      (eliminated ?a)
      (eliminated ?d)
      (not (engaged ?a ?d))
      (result-applied ?a ?d)
    )
  )
  (:action apply-result-sk
    :parameters (?a - unit ?d - unit)
    :precondition (and (engaged ?a ?d) (resolved ?a ?d) (outcome-sk ?a ?d))
    :effect (and (melee-pending ?a ?d) (result-applied ?a ?d))
  )
  (:action mark-guard-morale-pending
    :parameters (?f - formation)
    :precondition (and (guard-morale-trigger ?f))
    :effect (guard-morale-pending ?f)
  )
  (:action propagate-vedette-elimination
    :parameters (?v - unit)
    :precondition (and (vedette ?v) (at-eliminated-hex ?v))
    :effect (vedette-eliminated ?v)
  )
  (:action propagate-vedette-retreat
    :parameters (?v - unit)
    :precondition (and (vedette ?v) (at-retreat-hex ?v))
    :effect (retreat-pending ?v)
  )
  (:action resolve-melee
    :parameters (?a - unit ?d - unit)
    :precondition (and
      (melee-pending ?a ?d)
      (not (melee-done ?a ?d))
      (melee-outcome ?a ?d)
    )
    :effect (and (not (melee-pending ?a ?d)) (melee-done ?a ?d))
  )
  (:action retreat-step
    :parameters (?u - unit ?h ?to - hex)
    :precondition (and
      (retreat-pending ?u)
      (at ?u ?h)
      (adjacent ?h ?to)
      (not (retreat-blocked ?u ?to))
      (not (retreat-last-step ?u))
    )
    :effect (and (not (at ?u ?h)) (at ?u ?to))
  )
  (:action retreat-last
    :parameters (?u - unit ?h ?to - hex)
    :precondition (and
      (retreat-pending ?u)
      (at ?u ?h)
      (adjacent ?h ?to)
      (not (retreat-blocked ?u ?to))
      (retreat-last-step ?u)
    )
    :effect (and
      (not (at ?u ?h))
      (at ?u ?to)
      (not (retreat-pending ?u))
      (retreat-completed ?u)
    )
  )
  (:action retreat-no-path-wait
    :parameters (?u - unit ?h - hex)
    :precondition (and
      (retreat-pending ?u)
      (at ?u ?h)
      (surrounded ?u)
      (nopath-waiting ?u)
    )
    :effect (and (not (retreat-pending ?u)) (waiting ?u))
  )
  (:action retreat-no-path-eliminate
    :parameters (?u - unit ?h - hex)
    :precondition (and
      (retreat-pending ?u)
      (at ?u ?h)
      (surrounded ?u)
      (nopath-eliminating ?u)
    )
    :effect (and (not (retreat-pending ?u)) (eliminated ?u))
  )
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
    :effect (and (not (at ?a ?h)) (at ?a ?to) (not (advance-pending ?a)))
  )
  (:method m-result-ae
    :parameters (?a - unit ?d - unit)
    :task (combat-result-apply ?a ?d)
    :precondition (and (engaged ?a ?d) (resolved ?a ?d) (outcome-ae ?a ?d))
    :ordered-subtasks (and (t1 (apply-result-ae ?a ?d)))
  )
  (:method m-result-attacker-retreat
    :parameters (?a - unit ?d - unit)
    :task (combat-result-apply ?a ?d)
    :precondition (and
      (engaged ?a ?d)
      (resolved ?a ?d)
      (outcome-attacker-retreat ?a ?d)
    )
    :ordered-subtasks (and (t1 (apply-result-attacker-retreat ?a ?d)))
  )
  (:method m-result-defender-retreat
    :parameters (?a - unit ?d - unit)
    :task (combat-result-apply ?a ?d)
    :precondition (and
      (engaged ?a ?d)
      (resolved ?a ?d)
      (outcome-defender-retreat ?a ?d)
    )
    :ordered-subtasks (and (t1 (apply-result-defender-retreat ?a ?d)))
  )
  (:method m-result-de
    :parameters (?a - unit ?d - unit)
    :task (combat-result-apply ?a ?d)
    :precondition (and (engaged ?a ?d) (resolved ?a ?d) (outcome-de ?a ?d))
    :ordered-subtasks (and (t1 (apply-result-de ?a ?d)))
  )
  (:method m-result-ex
    :parameters (?a - unit ?d - unit)
    :task (combat-result-apply ?a ?d)
    :precondition (and (engaged ?a ?d) (resolved ?a ?d) (outcome-ex ?a ?d))
    :ordered-subtasks (and (t1 (apply-result-ex ?a ?d)))
  )
  (:method m-result-sk
    :parameters (?a - unit ?d - unit)
    :task (combat-result-apply ?a ?d)
    :precondition (and (engaged ?a ?d) (resolved ?a ?d) (outcome-sk ?a ?d))
    :ordered-subtasks (and (t1 (apply-result-sk ?a ?d)))
  )
  (:method m-melee-resolution
    :parameters (?a - unit ?d - unit)
    :task (melee-resolution ?a ?d)
    :precondition (and
      (melee-pending ?a ?d)
      (not (melee-done ?a ?d))
      (melee-outcome ?a ?d)
    )
    :ordered-subtasks (and (t1 (resolve-melee ?a ?d)))
  )
  (:method m-retreat-step
    :parameters (?u - unit ?h ?to - hex)
    :task (retreat-move ?u ?h ?to)
    :precondition (and
      (retreat-pending ?u)
      (at ?u ?h)
      (adjacent ?h ?to)
      (not (retreat-blocked ?u ?to))
      (not (retreat-last-step ?u))
    )
    :ordered-subtasks (and (t1 (retreat-step ?u ?h ?to)))
  )
  (:method m-retreat-last
    :parameters (?u - unit ?h ?to - hex)
    :task (retreat-move ?u ?h ?to)
    :precondition (and
      (retreat-pending ?u)
      (at ?u ?h)
      (adjacent ?h ?to)
      (not (retreat-blocked ?u ?to))
      (retreat-last-step ?u)
    )
    :ordered-subtasks (and (t1 (retreat-last ?u ?h ?to)))
  )
  (:method m-retreat-no-path-wait
    :parameters (?u - unit ?h - hex)
    :task (retreat-no-path-task ?u ?h)
    :precondition (and
      (retreat-pending ?u)
      (at ?u ?h)
      (surrounded ?u)
      (nopath-waiting ?u)
    )
    :ordered-subtasks (and (t1 (retreat-no-path-wait ?u ?h)))
  )
  (:method m-retreat-no-path-eliminate
    :parameters (?u - unit ?h - hex)
    :task (retreat-no-path-task ?u ?h)
    :precondition (and
      (retreat-pending ?u)
      (at ?u ?h)
      (surrounded ?u)
      (nopath-eliminating ?u)
    )
    :ordered-subtasks (and (t1 (retreat-no-path-eliminate ?u ?h)))
  )
  (:method m-advance
    :parameters (?a - unit ?h ?to - hex)
    :task (advance-after-combat ?a ?h ?to)
    :precondition (and
      (advance-pending ?a)
      (can-advance ?a)
      (not (low-morale-unit ?a))
      (not (artillery ?a))
      (at ?a ?h)
      (adjacent ?h ?to)
      (empty ?to)
    )
    :ordered-subtasks (and (t1 (advance ?a ?h ?to)))
  )
  (:method m-vedette-propagation
    :parameters (?v - unit)
    :task (vedette-propagation ?v)
    :precondition (and (vedette ?v))
    :ordered-subtasks (and
      (t1 (propagate-vedette-elimination ?v))
      (t2 (propagate-vedette-retreat ?v))
    )
  )
  (:method m-guard-morale-trigger
    :parameters (?f - formation)
    :task (guard-morale-trigger-task ?f)
    :precondition (and (guard-morale-trigger ?f))
    :ordered-subtasks (and (t1 (mark-guard-morale-pending ?f)))
  )
  (:method m-combat-result-phase
    :parameters (?a - unit ?d - unit)
    :task (combat-result-phase ?a ?d)
    :precondition (and (engaged ?a ?d) (resolved ?a ?d))
    :subtasks (and
      (t1 (combat-result-apply ?a ?d))
      (t2 (melee-resolution ?a ?d))
    )
    :ordering (and (< t1 t2))
  )
)

;; 【规则】12-combat-result — RDDL 2.0（IPPC 2011）自包含模型：CRT/近战/撤退/无路可退/战后推进/近卫惩罚（12.1-12.4）
;; 【方言】[随机] RDDL
;; 【代码】
// 规则主干：RDDL 2.0（IPPC 2011）自包含模型：CRT/近战/撤退/无路可退/战后推进/近卫惩罚（12.1-12.4）
// 12-combat-result — RDDL 2.0 (IPPC 2011) self-contained model
// source: domain/chapter/12-combat-result.rules.md
// r12.1.1 apply-result: after the engagement is resolved, the CRT result is
// applied: Ae (attacker eliminated), Ar/Ar2/Ar3 (attacker retreats 1/2/3),
// Dr..Dr4 (defender retreats 1..4), De (defender eliminated), Sk (melee
// pending), Ex (both eliminated; the Exchange rounding details are NOTICE §1.10
// suspended).  The CRT is non-fluent data crt(column, roll, result); result is
// an enum type equal to the _shared result constants.
// 11.3: a guard-infantry attacker with result Ae/Ar/Ex sets the formation's
// guard-morale-pending (the 11 block consumes it with a -4 penalty).
// 12.3 retreat: retreat-pending units retreat one hex per step through the
// adjacent/retreat-blocked rules (12.31; 12.32/12.33 exceptions are NOTICE
// §1.12 suspended; EZOC-nonvedette is inlined below).  12.34 retreat-no-path:
// surrounded units are eliminated if reduced, otherwise wait in the waiting box
// (or, when blocked-by-units, a fair 1/2 wait vs eliminate coin flip).
// 12.4 advance: advance-pending units that can-advance, are not low-morale and
// are not artillery advance into an empty adjacent hex.
// 12.2 resolve-melee: the 36-cell melee table is problem data; the action
// clears melee-pending and sets melee-done (lookup by the control layer).
// NOTICE §5.1: crt/melee tables, terrain/edge data are problem data.
// NOTICE §1.10 悬置：Ex 的精确损失/取整未定；本模型按双方 eliminated 的保守
// 解释（与 12 规则源的 from-simple Ex 一致）。NOTICE §1.12 悬置：12.32/12.33
// 的移侦骑/过桥掷骰未展开。
domain combat-result-12 {
	requirements = { reward-deterministic };

	types {
		unit : object;
		hex : object;
		formation : object;
		side : object;
		column : { @c1, @c2, @c3, @c4, @c5 };
		roll : { @r1, @r2, @r3, @r4, @r5, @r6 };
		result : { @Ae, @Ar, @Ar2, @Ar3, @Dr, @Dr2, @Dr3, @Dr4, @De, @Ex, @Sk, @R1, @S, @R2, @Pr, @Pr1, @Pr2, @OR };
		die-face : { @d1, @d2, @d3, @d4, @d5, @d6 };
	};

	pvariables {
		crt(column, roll, result) : { non-fluent, bool, default = false };
		side-of(unit, side) : { non-fluent, bool, default = false };
		enemy(side, side) : { non-fluent, bool, default = false };
		zoc-unit(unit) : { non-fluent, bool, default = false };
		vedette(unit) : { non-fluent, bool, default = false };
		artillery(unit) : { non-fluent, bool, default = false };
		low-morale(unit) : { non-fluent, bool, default = false };
		can-advance(unit) : { non-fluent, bool, default = false };
		guard-infantry(unit) : { non-fluent, bool, default = false };
		formation-of(unit, formation) : { non-fluent, bool, default = false };
		guard-morale-exempt(formation) : { non-fluent, bool, default = false };
		adjacent(hex, hex) : { non-fluent, bool, default = false };
		enemy-occupied(hex) : { non-fluent, bool, default = false };
		blocked-edge(hex, hex) : { non-fluent, bool, default = false };
		river-edge(hex, hex) : { non-fluent, bool, default = false };
		frozen-edge(hex, hex) : { non-fluent, bool, default = false };
		fortified(hex) : { non-fluent, bool, default = false };
		castle(hex) : { non-fluent, bool, default = false };
		surrounded(unit) : { non-fluent, bool, default = false };
		blocked-by-units(unit) : { non-fluent, bool, default = false };
		reduced(unit) : { non-fluent, bool, default = false };

		at(unit, hex) : { state-fluent, bool, default = false };
		engaged(unit, unit) : { state-fluent, bool, default = false };
		resolved(unit, unit) : { state-fluent, bool, default = false };
		applied(unit, unit) : { state-fluent, bool, default = false };
		eliminated(unit) : { state-fluent, bool, default = false };
		retreat-pending(unit) : { state-fluent, bool, default = false };
		retreat-distance(unit) : { state-fluent, int, default = 0 };
		advance-pending(unit) : { state-fluent, bool, default = false };
		waiting(unit) : { state-fluent, bool, default = false };
		melee-pending(unit, unit) : { state-fluent, bool, default = false };
		melee-done(unit, unit) : { state-fluent, bool, default = false };
		guard-morale-pending(formation) : { state-fluent, bool, default = false };
		die-roll : { state-fluent, die-face, default = @d1 };

		retreat-survives(unit) : { interm-fluent, bool, level = 1 };

		apply-result(unit, unit, result) : { action-fluent, bool, default = false };
		resolve-melee(unit, unit) : { action-fluent, bool, default = false };
		retreat(unit, hex) : { action-fluent, bool, default = false };
		retreat-no-path(unit) : { action-fluent, bool, default = false };
		advance(unit, hex) : { action-fluent, bool, default = false };
		control-mark-advance(unit) : { action-fluent, bool, default = false };
		control-roll-d6 : { action-fluent, bool, default = false };
	};

	cpfs {
		// 12.34: when blocked by units, 1/2 wait vs 1/2 eliminated
		retreat-survives(?u) = Bernoulli(1/2);

		at'(?u, ?h) =
			if ( retreat(?u, ?h) | advance(?u, ?h) )
			then KronDelta(true)
			else if ( at(?u, ?h) ^ ( exists_{?to : hex} [ retreat(?u, ?to) | advance(?u, ?to) ] ) )
			then KronDelta(false)
			else KronDelta(at(?u, ?h));

		applied'(?a, ?d) =
			if ( ( exists_{?res : result} [ apply-result(?a, ?d, ?res) ] ) ) then KronDelta(true)
			else KronDelta(applied(?a, ?d));

		engaged'(?a, ?d) =
			if ( ( exists_{?res : result} [
			        apply-result(?a, ?d, ?res) ^
			        ( ( ?res == @Ae ) | ( ?res == @De ) | ( ?res == @Ex ) )
			      ] ) )
			then KronDelta(false)
			else KronDelta(engaged(?a, ?d));

		// results do not clear resolved (a later apply-result is guarded by applied)
		resolved'(?a, ?d) = KronDelta(resolved(?a, ?d));

		eliminated'(?u) =
			if (
				( exists_{?d : unit, ?res : result} [
					apply-result(?u, ?d, ?res) ^ ( ( ?res == @Ae ) | ( ?res == @Ex ) )
				] ) |
				( exists_{?a : unit, ?res : result} [
					apply-result(?a, ?u, ?res) ^ ( ( ?res == @De ) | ( ?res == @Ex ) )
				] ) |
				( retreat-no-path(?u) ^
				  ( reduced(?u) | ( blocked-by-units(?u) ^ ~retreat-survives(?u) ) ) )
			)
			then KronDelta(true)
			else KronDelta(eliminated(?u));

		retreat-pending'(?u) =
			if (
				( exists_{?d : unit, ?res : result} [
					apply-result(?u, ?d, ?res) ^ ( ( ?res == @Ar ) | ( ?res == @Ar2 ) | ( ?res == @Ar3 ) )
				] ) |
				( exists_{?a : unit, ?res : result} [
					apply-result(?a, ?u, ?res) ^ ( ( ?res == @Dr ) | ( ?res == @Dr2 ) | ( ?res == @Dr3 ) | ( ?res == @Dr4 ) )
				] )
			)
			then KronDelta(true)
			else if ( ( ( exists_{?to : hex} [ retreat(?u, ?to) ] ) ^ ( retreat-distance(?u) == 1 ) ) | retreat-no-path(?u) )
			then KronDelta(false)
			else KronDelta(retreat-pending(?u));

		retreat-distance'(?u) =
			if ( ( exists_{?d : unit} [ apply-result(?u, ?d, @Ar) ] ) ) then KronDelta(1)
			else if ( ( exists_{?d : unit} [ apply-result(?u, ?d, @Ar2) ] ) ) then KronDelta(2)
			else if ( ( exists_{?d : unit} [ apply-result(?u, ?d, @Ar3) ] ) ) then KronDelta(3)
			else if ( ( exists_{?a : unit} [ apply-result(?a, ?u, @Dr) ] ) ) then KronDelta(1)
			else if ( ( exists_{?a : unit} [ apply-result(?a, ?u, @Dr2) ] ) ) then KronDelta(2)
			else if ( ( exists_{?a : unit} [ apply-result(?a, ?u, @Dr3) ] ) ) then KronDelta(3)
			else if ( ( exists_{?a : unit} [ apply-result(?a, ?u, @Dr4) ] ) ) then KronDelta(4)
			else if ( ( exists_{?to : hex} [ retreat(?u, ?to) ] ) ) then KronDelta(retreat-distance(?u) - 1)
			else KronDelta(retreat-distance(?u));

		advance-pending'(?u) =
			if ( ( exists_{?to : hex} [ advance(?u, ?to) ] ) ) then KronDelta(false)
			else if ( control-mark-advance(?u) ) then KronDelta(true)
			else KronDelta(advance-pending(?u));

		waiting'(?u) =
			if ( retreat-no-path(?u) ^ ~reduced(?u) ^ ( ~blocked-by-units(?u) | retreat-survives(?u) ) )
			then KronDelta(true)
			else KronDelta(waiting(?u));

		melee-pending'(?a, ?d) =
			if ( apply-result(?a, ?d, @Sk) ) then KronDelta(true)
			else if ( resolve-melee(?a, ?d) ) then KronDelta(false)
			else KronDelta(melee-pending(?a, ?d));

		melee-done'(?a, ?d) =
			if ( resolve-melee(?a, ?d) ) then KronDelta(true)
			else KronDelta(melee-done(?a, ?d));

		// 11.3: guard-infantry attacker + Ae/Ar/Ex -> formation morale penalty pending
		guard-morale-pending'(?f) =
			if ( ( exists_{?a : unit, ?d : unit, ?res : result} [
			        apply-result(?a, ?d, ?res) ^ formation-of(?a, ?f) ^
			        guard-infantry(?a) ^
			        ( ( ?res == @Ae ) | ( ?res == @Ar ) | ( ?res == @Ex ) ) ^
			        ~guard-morale-exempt(?f)
			      ] ) )
			then KronDelta(true)
			else KronDelta(guard-morale-pending(?f));

		die-roll' =
			if ( control-roll-d6 )
			then Discrete(die-face, @d1 : 1/6, @d2 : 1/6, @d3 : 1/6,
			                        @d4 : 1/6, @d5 : 1/6, @d6 : 1/6)
			else KronDelta(die-roll);
	};

	state-action-constraints {
		// r12.1.1 apply-result
		forall_{?a : unit, ?d : unit, ?res : result} [
			apply-result(?a, ?d, ?res) =>
				engaged(?a, ?d) ^ resolved(?a, ?d) ^ ~applied(?a, ?d) ^
				( exists_{?c : column, ?r : roll} [ crt(?c, ?r, ?res) ] )
		];

		// 12.2 resolve-melee (melee 36-cell table is data; NOTICE §5.1)
		forall_{?a : unit, ?d : unit} [
			resolve-melee(?a, ?d) => melee-pending(?a, ?d) ^ ~melee-done(?a, ?d)
		];

		// 12.3.1.1 retreat: adjacent, not retreat-blocked, pending, distance > 0
		forall_{?u : unit, ?to : hex} [
			retreat(?u, ?to) =>
				retreat-pending(?u) ^
				( exists_{?h : hex} [
					at(?u, ?h) ^ adjacent(?h, ?to) ^
					~enemy-occupied(?to) ^
					~blocked-edge(?h, ?to) ^
					~( exists_{?s : side} [
						side-of(?u, ?s) ^
						( exists_{?v : unit, ?s2 : side, ?h1 : hex} [
							enemy(?s, ?s2) ^ side-of(?v, ?s2) ^ zoc-unit(?v) ^ ~vedette(?v) ^
							at(?v, ?h1) ^ adjacent(?h1, ?to) ^
							~( river-edge(?h1, ?to) ^ ~frozen-edge(?h1, ?to) ) ^
							~fortified(?to) ^ ~castle(?to)
						] )
					] )
				] )
		];

		// 12.34 retreat-no-path: surrounded units lose retreat-pending
		forall_{?u : unit} [
			retreat-no-path(?u) =>
				retreat-pending(?u) ^ ( exists_{?h : hex} [ at(?u, ?h) ] ) ^ surrounded(?u)
		];

		// 12.4.1 advance: adjacent empty hex, not low-morale, not artillery, can-advance
		forall_{?a : unit, ?to : hex} [
			advance(?a, ?to) =>
				advance-pending(?a) ^ can-advance(?a) ^ ~low-morale(?a) ^ ~artillery(?a) ^
				( exists_{?h : hex} [ at(?a, ?h) ^ adjacent(?h, ?to) ] ) ^
				~( exists_{?u : unit} [ at(?u, ?to) ] )
		];

		forall_{?u : unit} [ control-mark-advance(?u) => ~advance-pending(?u) ];
	};

	reward =
		  ( sum_{?a : unit, ?d : unit, ?res : result} [ if ( apply-result(?a, ?d, ?res) ) then 1 else 0 ] )
		+ ( sum_{?a : unit, ?d : unit} [ if ( resolve-melee(?a, ?d) ) then 1 else 0 ] )
		+ ( sum_{?u : unit, ?to : hex} [ if ( retreat(?u, ?to) ) then 1 else 0 ] )
		+ ( sum_{?a : unit, ?to : hex} [ if ( advance(?a, ?to) ) then 1 else 0 ] );
}

non-fluents combat-result-12-nf {
	domain = combat-result-12;
	objects {
		unit : { red-inf, blue-inf, red-inf-trap, red-art };
		hex : { h1, h2, h3, h4 };
		formation : { fr1 };
		side : { red, blue };
	};
	non-fluents {
		// CRT entries used by the pilot (column c1, D6 roll r1..r6)
		crt(@c1, @r1, @Ar);
		crt(@c1, @r2, @Dr);
		crt(@c1, @r3, @Ae);
		crt(@c1, @r4, @De);
		crt(@c1, @r5, @Sk);
		crt(@c1, @r6, @Ex);
		side-of(red-inf, red);
		side-of(red-inf-trap, red);
		side-of(red-art, red);
		side-of(blue-inf, blue);
		enemy(red, blue);
		enemy(blue, red);
		zoc-unit(red-inf);
		zoc-unit(blue-inf);
		zoc-unit(red-art);
		artillery(red-art);
		can-advance(red-inf);
		guard-infantry(red-inf);
		formation-of(red-inf, fr1);
		formation-of(red-art, fr1);
		adjacent(h1, h2);
		adjacent(h2, h1);
		adjacent(h1, h3);
		adjacent(h3, h1);
		enemy-occupied(h2);
		surrounded(red-inf-trap);
		blocked-by-units(red-inf-trap);
		reduced(red-inf-trap) = false;
	};
}

instance combat-result-12-pilot {
	domain = combat-result-12;
	non-fluents = combat-result-12-nf;
	init-state {
		at(red-inf, h1);
		at(blue-inf, h2);
		at(red-inf-trap, h4);
		engaged(red-inf, blue-inf) = true;
		resolved(red-inf, blue-inf) = true;
		retreat-pending(red-inf-trap) = true;
		retreat-distance(red-inf-trap) = 2;
		advance-pending(red-inf) = true;
		die-roll = @d1;
	};
	max-nondef-actions = 1;
	horizon = 5;
	discount = 1.0;
}
