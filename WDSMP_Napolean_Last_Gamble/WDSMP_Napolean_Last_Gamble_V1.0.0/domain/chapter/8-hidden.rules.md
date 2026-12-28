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
# 8-hidden 多方言规则源

;; 【规则】8-hidden 领域声明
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
    (adjacent ?h1 ?h2 - hex)
    (at ?u - unit ?h - hex)
    (between ?h1 ?hm ?h2 - hex)
    (blocked-edge ?h1 ?h2 - hex)
    (enemy ?s1 ?s2 - side)
    (hidden ?u - unit)
    (fire-los-blocked ?h1 - hex ?h2 - hex)
    (light-cavalry ?u - unit)
    (ezoc ?s - side ?h - hex)
    (advance-pending ?u - unit)
    (retreat-pending ?u - unit)
    (expelled ?u - unit)
    (phase-move)
    (vedette ?u - unit)
    (line ?h1 ?h2 - hex)
    (los ?h1 ?h2 - hex)
    (los-adjacent)
    (obstacle-hex ?h - hex)
    (occupied ?h - hex)
    (phase-combat-end)
    (phase-combat-start)
    (revealed ?u - unit)
    (side-of ?u - unit ?s - side)
    (visible ?u - unit)
  )

;; 【规则】8-hidden 数值声明
;; 【方言】[数值] PDDL2.1
;; 【代码】
;; 规则主干：数值声明：本章无独立数值函数。
(:functions
  )

;; 【规则】8-hidden derived — 视线的几何部分（3 格直线、障碍格、障碍格边、单位阻挡）由问题文件预计算 / 成 line/between/obstacle/blocked-edge 等静态谓词，PDDL 不表达几何。
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：视线的几何部分（3 格直线、障碍格、障碍格边、单位阻挡）由问题文件预计算；成 line/between/obstacle/blocked-edge 等静态谓词，PDDL 不表达几何。
(:derived (occupied ?h - hex)
    (exists (?u - unit) (at ?u ?h)))

;; 【规则】8-hidden derived — 8.41–8.43：视线
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：8.41–8.43：视线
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

;; 【规则】8-hidden derived — 某单位在敌方视线中（山顶单向视线另见 13.34，此处按对称处理）
;; 【方言】[派生] PDDL2.2
;; 【代码】
;; 规则主干：某单位在敌方视线中（山顶单向视线另见 13.34，此处按对称处理）
(:derived (visible ?u - unit)
    (exists (?h - hex ?v - unit ?s - side ?s2 - side ?h2 - hex)
      (and
        (at ?u ?h)
        (side-of ?u ?s)
        (at ?v ?h2)
        (side-of ?v ?s2)
        (enemy ?s ?s2)
        (los ?h ?h2))))

;; 【规则】8-hidden event — 8.3：战斗阶段开始时的视线步骤，处于敌方视线中的隐藏单位展示
;; 【方言】[连续] PDDL+
;; 【代码】
;; 规则主干：8.3：战斗阶段开始时的视线步骤，处于敌方视线中的隐藏单位展示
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

;; 【规则】8-hidden event — 8.3：驱逐（9.0）时，仅展示相关单位
;; 【方言】[连续] PDDL+
;; 【代码】
;; 规则主干：8.3：驱逐（9.0）时，仅展示相关单位
(:event reveal-expelled
    :parameters (?u - unit)
    :precondition (and (hidden ?u) (expelled ?u) (phase-move))
    :effect (and (not (hidden ?u)) (revealed ?u))
  )

;; 【规则】8-hidden event — 8.3：撤退或战后推进到敌方控制区时，仅展示双方的相邻单位
;; 【方言】[连续] PDDL+
;; 【代码】
;; 规则主干：8.3：撤退或战后推进到敌方控制区时，仅展示双方的相邻单位
(:event reveal-retreat-advance
    :parameters (?u - unit ?s - side ?h - hex)
    :precondition (and
      (hidden ?u) (at ?u ?h) (side-of ?u ?s)
      (or (retreat-pending ?u) (advance-pending ?u))
      (ezoc ?s ?h) (phase-move)
    )
    :effect (and (not (hidden ?u)) (revealed ?u))
  )

;; 【规则】8-hidden event — 8.3：移动阶段进入敌方控制区时，先展示该格内己方轻骑兵/侦骑（侦察表部分为概率数据）
;; 【方言】[连续] PDDL+
;; 【代码】
;; 规则主干：8.3：移动阶段进入敌方控制区时，先展示该格内己方轻骑兵/侦骑（侦察表部分为概率数据）
(:event reveal-recon
    :parameters (?u - unit ?s - side ?h - hex)
    :precondition (and
      (hidden ?u) (at ?u ?h) (side-of ?u ?s)
      (phase-move) (ezoc ?s ?h)
      (or (light-cavalry ?u) (vedette ?u))
    )
    :effect (and (not (hidden ?u)) (revealed ?u))
  )

;; 【规则】8-hidden event — 8.5：战斗阶段结束时，不在视线中的单位重新隐藏
;; 【方言】[连续] PDDL+
;; 【代码】
;; 规则主干：8.5：战斗阶段结束时，不在视线中的单位重新隐藏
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

;; 【规则】8-hidden 认知层 — 隐藏/可见单位的观察、展示与重隐（E-PDDL 承载 8/20/24 的隐藏语义）
;; 【方言】[认知] E-PDDL
;; 【代码】
;; 规则主干：隐藏/可见单位的观察、展示与重隐（E-PDDL 承载 8/20/24 的隐藏语义）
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
;   - 隐藏信息由 [认知] 承载：hidden / revealed 是状态，visible / los 是 [派生] 公共规则；
;     完全可观察方言（经典/数值/派生/约束/PPDDL/RDDL/HDDL/多智/连续）无法表达 8.1/8.2/8.3，
;     在那里按 NOTICE §2.1 处理。§2.1 不适用于 [认知] 轨道本身。
;   - 本块: sensing-hidden-unit 让执行者私有观察“某单位是否隐藏”；
;     announce-reveal 公告展示；reveal-by-sight / rehide-by-observation 把 8.3/8.5
;     的展示与重隐写成带知识前提的 ontic 动作（时机由控制层阶段信号触发，NOTICE §5.2）。
;   - 8.2 遮盖算子的“最上面单位”需要动态堆叠身份（NOTICE §2.2 标记）。
;   - 8.3 侦察表的概率展示是隐藏随机观察（NOTICE §2.8 标记）。
; 悬置: 本章无新增自然语言歧义。
;; 【不可落域】8.2 :: 遮盖算子的“最上面单位”与堆叠身份需要动态堆叠集合，E-PDDL 固定对象模型没有一等堆叠对象 :: NOTICE 2.2
;; 【不可落域】8.3 :: 侦察表对隐藏单位的展示是隐藏随机观察（掷骰/查表）；E-PDDL 的 sensing 只处理可观察命题，没有概率效果，结果只能由控制层提供 :: NOTICE 2.8
(:action announce-reveal
  :act_type announcement
  :parameters (?i - agent ?u - unit)
  :precondition (and
    (revealed ?u)
    ([?i] (revealed ?u)))
  :effect (revealed ?u)
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action sense-hidden-unit
  :act_type sensing
  :parameters (?i - agent ?u - unit ?h - hex)
  :precondition (and
    (at ?u ?h)
    (hidden ?u)
    ([?i] (at ?u ?h)))
  :effect (hidden ?u)
  :observers (?i)
  :p_observers (forall (diff (?j - agent) (?i)) (when (looking ?j) (?j)))
)
(:action reveal-by-sight
  :act_type ontic
  :parameters (?i - agent ?u - unit ?h - hex)
  :precondition (and
    (hidden ?u)
    (at ?u ?h)
    (phase-combat-start)
    (visible ?u)
    ([?i] (phase-combat-start)))
  :effect (and
    (not (hidden ?u))
    (revealed ?u))
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
(:action rehide-by-observation
  :act_type ontic
  :parameters (?i - agent ?u - unit)
  :precondition (and
    (revealed ?u)
    (phase-combat-end)
    (not (visible ?u))
    ([?i] (phase-combat-end)))
  :effect (and
    (not (revealed ?u))
    (hidden ?u))
  :observers (and
    (?i)
    (forall (diff (?j - agent) (?i)) (?j)))
)
; ============================================================

;; 【规则】8.3/8.5 展示与重新隐藏（红蓝双方 agent 版）；8.1/8.2 隐藏信息为 NOTICE 天花板
;; 【方言】[多智] MA-PDDL
;; 【代码】
;; 规则主干：8.3/8.5 展示与重新隐藏（红蓝双方 agent 版）；8.1/8.2 隐藏信息为 NOTICE 天花板
; MA-PDDL 确定性档。隐藏信息语义属 NOTICE §2.1 天花板（完全可观察）；
; [连续] 的 PDDL+ 事件自动触发不在 MA-PDDL 档位，下面给出由控制层在相应阶段调用的确定性 agent 动作。
(:agents red blue)

(:action reveal-in-los-red
  :agent red
  :parameters (?u - unit ?s - side ?h - hex)
  :precondition (and
    (hidden ?u)
    (side-of ?u ?s)
    (at ?u ?h)
    (phase-combat-start)
    (or (visible ?u) (ezoc ?s ?h))
  )
  :effect (and (not (hidden ?u)) (revealed ?u))
)

(:action reveal-in-los-blue
  :agent blue
  :parameters (?u - unit ?s - side ?h - hex)
  :precondition (and
    (hidden ?u)
    (side-of ?u ?s)
    (at ?u ?h)
    (phase-combat-start)
    (or (visible ?u) (ezoc ?s ?h))
  )
  :effect (and (not (hidden ?u)) (revealed ?u))
)

(:action rehide-red
  :agent red
  :parameters (?u - unit)
  :precondition (and
    (revealed ?u)
    (phase-combat-end)
    (not (visible ?u))
  )
  :effect (and (not (revealed ?u)) (hidden ?u))
)

(:action rehide-blue
  :agent blue
  :parameters (?u - unit)
  :precondition (and
    (revealed ?u)
    (phase-combat-end)
    (not (visible ?u))
  )
  :effect (and (not (revealed ?u)) (hidden ?u))
)

;; 【不可落域】8.1 :: MA-PDDL 是完全可观察的规划语义，隐藏信息只能以 hidden 谓词近似，不能阻止规划器/对手使用这些事实 :: NOTICE 2.1
;; 【不可落域】8.2 :: 遮盖算子的“最上面单位”与隐藏展示需要堆叠顺序/动态堆叠身份 :: NOTICE 2.2
;; 【不可落域】8.3 :: 展示时点（战斗阶段开始/驱逐/撤退推进/进入控制区）依赖自动触发，MA-PDDL 无事件引擎，只能由控制层调用本块动作 :: NOTICE 2.7
;; 【不可落域】8.5 :: 战斗阶段结束时的重新隐藏同为自动触发，需控制层调用 :: NOTICE 2.7

;; 【规则】8.1/8.3 隐藏与展示互斥；隐藏单位必须在地图上；被驱逐单位的展示由 8.3 控制层/事件步骤负责（此处只保证互斥与位置）。
;; 【方言】[约束] PDDL3
;; 【代码】
;; 规则主干：8.1/8.3 隐藏与展示互斥；隐藏单位必须在地图上；被驱逐单位的展示由 8.3 控制层/事件步骤负责（此处只保证互斥与位置）。
(:constraints
  (and
    (always (forall (?u - unit)
      (not (and (hidden ?u) (revealed ?u)))))
    (always (forall (?u - unit)
      (imply (hidden ?u) (exists (?h - hex) (at ?u ?h)))))))

;; 【规则】8.3 侦察表部分为概率数据：PPDDL 用 D6 骰面枚举控制层为隐藏单位展示所掷的骰点（结果查表由控制层完成，NOTICE §2.8/§5.3）；隐藏语义本身由 [认知] 承载，见 NOTICE §2.1。
;; 【方言】[随机] PPDDL
;; 【代码】
;; 规则主干：8.3 侦察表部分为概率数据：PPDDL 用 D6 骰面枚举控制层为隐藏单位展示所掷的骰点（结果查表由控制层完成，NOTICE §2.8/§5.3）；隐藏语义本身由 [认知] 承载，见 NOTICE §2.1。
(:action roll-hidden-die
    :parameters ()
    :precondition (and (phase-move) (exists (?u - unit) (hidden ?u)))
    :effect (probabilistic
      (/ 1 6) (roll-face r1 d1)
      (/ 1 6) (roll-face r2 d2)
      (/ 1 6) (roll-face r3 d3)
      (/ 1 6) (roll-face r4 d4)
      (/ 1 6) (roll-face r5 d5)
      (/ 1 6) (roll-face r6 d6)
    )
  )


;; 【规则】8-hidden 行动层 HTN（HDDL 1.0）：战斗开始展示、驱逐展示、撤退/推进展示、侦察展示、重新隐藏
;; 【方言】[HDDL] 层次任务
;; 【代码】
;; 规则主干：8-hidden 行动层 HTN（HDDL 1.0）：战斗开始展示、驱逐展示、撤退/推进展示、侦察展示、重新隐藏
; ------------------------------------------------------------
; 8-hidden — HDDL 1.0（:typing :hierarchy :negative-preconditions）
; 完全可观察方言只编码公开转移：hidden/revealed 是状态谓词，不阻止规划器使用真实状态。
; 输入谓词（问题数据/控制层预计算）：visible、ezoc、los；8.41–8.43 的视线几何由问题数据给出。
; 8.3 的展示时刻由控制层阶段信号 phase-combat-start / phase-move / phase-combat-end 驱动。
; ------------------------------------------------------------
(define (domain napoleon-hidden-hddl)
  (:requirements :typing :hierarchy :negative-preconditions)
  (:types
    hex side - object
    unit - object
    vedette light-cavalry - unit
  )
  (:predicates
    (at ?u - unit ?h - hex)
    (side-of ?u - unit ?s - side)
    (hidden ?u - unit)
    (revealed ?u - unit)
    (visible ?u - unit)
    (ezoc ?s - side ?h - hex)
    (expelled ?u - unit)
    (retreat-pending ?u - unit)
    (advance-pending ?u - unit)
    (light-cavalry ?u - unit)
    (vedette ?u - unit)
    (phase-combat-start)
    (phase-move)
    (phase-combat-end)
    (recon-unit ?u - unit)
  )
  ;; 【不可落域】8.1 :: HDDL 完全可观察，隐藏部队与遮盖算子不能表达对手不可知 :: NOTICE 2.1
  ;; 【不可落域】8.2 :: HDDL 完全可观察且无一等堆叠对象，遮盖算子的最上面单位与隐藏身份不能表达 :: NOTICE 2.1
  ;; 【不可落域】8.3 :: 展示时刻的自动触发依赖控制层阶段时序，HDDL 无事件引擎 :: NOTICE 2.7
  ;; 【不可落域】8.5 :: 重新隐藏的自动触发依赖控制层阶段时序，HDDL 无事件引擎 :: NOTICE 2.7
  (:tasks
    (combat-start-reveal ?u - unit ?h - hex)
    (expulsion-reveal ?u - unit)
    (retreat-reveal ?u - unit ?h - hex ?s - side)
    (advance-reveal ?u - unit ?h - hex ?s - side)
    (recon-reveal ?u - unit ?h - hex ?s - side)
    (combat-end-rehide ?u - unit)
    (hidden-phase ?u - unit ?h - hex)
  )
  (:action reveal-in-los-visible
    :parameters (?u - unit ?h - hex)
    :precondition (and
      (hidden ?u)
      (at ?u ?h)
      (phase-combat-start)
      (visible ?u)
    )
    :effect (and (not (hidden ?u)) (revealed ?u))
  )
  (:action reveal-in-los-ezoc
    :parameters (?u - unit ?h - hex ?s - side)
    :precondition (and
      (hidden ?u)
      (side-of ?u ?s)
      (at ?u ?h)
      (phase-combat-start)
      (ezoc ?s ?h)
    )
    :effect (and (not (hidden ?u)) (revealed ?u))
  )
  (:action reveal-expelled
    :parameters (?u - unit)
    :precondition (and (hidden ?u) (expelled ?u) (phase-move))
    :effect (and (not (hidden ?u)) (revealed ?u))
  )
  (:action reveal-retreat
    :parameters (?u - unit ?h - hex ?s - side)
    :precondition (and
      (hidden ?u)
      (at ?u ?h)
      (side-of ?u ?s)
      (retreat-pending ?u)
      (ezoc ?s ?h)
      (phase-move)
    )
    :effect (and (not (hidden ?u)) (revealed ?u))
  )
  (:action reveal-advance
    :parameters (?u - unit ?h - hex ?s - side)
    :precondition (and
      (hidden ?u)
      (at ?u ?h)
      (side-of ?u ?s)
      (advance-pending ?u)
      (ezoc ?s ?h)
      (phase-move)
    )
    :effect (and (not (hidden ?u)) (revealed ?u))
  )
  (:action reveal-recon
    :parameters (?u - unit ?h - hex ?s - side)
    :precondition (and
      (hidden ?u)
      (at ?u ?h)
      (side-of ?u ?s)
      (phase-move)
      (ezoc ?s ?h)
      (recon-unit ?u)
    )
    :effect (and (not (hidden ?u)) (revealed ?u))
  )
  (:action rehide
    :parameters (?u - unit)
    :precondition (and
      (revealed ?u)
      (phase-combat-end)
      (not (visible ?u))
    )
    :effect (and (not (revealed ?u)) (hidden ?u))
  )
  (:method m-reveal-in-los-visible
    :parameters (?u - unit ?h - hex)
    :task (combat-start-reveal ?u ?h)
    :precondition (and (hidden ?u) (at ?u ?h) (phase-combat-start) (visible ?u))
    :ordered-subtasks (and (t1 (reveal-in-los-visible ?u ?h)))
  )
  (:method m-reveal-in-los-ezoc
    :parameters (?u - unit ?h - hex ?s - side)
    :task (combat-start-reveal ?u ?h)
    :precondition (and
      (hidden ?u)
      (at ?u ?h)
      (side-of ?u ?s)
      (phase-combat-start)
      (ezoc ?s ?h)
    )
    :ordered-subtasks (and (t1 (reveal-in-los-ezoc ?u ?h ?s)))
  )
  (:method m-reveal-expelled
    :parameters (?u - unit)
    :task (expulsion-reveal ?u)
    :precondition (and (hidden ?u) (expelled ?u) (phase-move))
    :ordered-subtasks (and (t1 (reveal-expelled ?u)))
  )
  (:method m-reveal-retreat
    :parameters (?u - unit ?h - hex ?s - side)
    :task (retreat-reveal ?u ?h ?s)
    :precondition (and
      (hidden ?u)
      (at ?u ?h)
      (side-of ?u ?s)
      (retreat-pending ?u)
      (ezoc ?s ?h)
      (phase-move)
    )
    :ordered-subtasks (and (t1 (reveal-retreat ?u ?h ?s)))
  )
  (:method m-reveal-advance
    :parameters (?u - unit ?h - hex ?s - side)
    :task (advance-reveal ?u ?h ?s)
    :precondition (and
      (hidden ?u)
      (at ?u ?h)
      (side-of ?u ?s)
      (advance-pending ?u)
      (ezoc ?s ?h)
      (phase-move)
    )
    :ordered-subtasks (and (t1 (reveal-advance ?u ?h ?s)))
  )
  (:method m-recon-reveal
    :parameters (?u - unit ?h - hex ?s - side)
    :task (recon-reveal ?u ?h ?s)
    :precondition (and
      (hidden ?u)
      (at ?u ?h)
      (side-of ?u ?s)
      (phase-move)
      (ezoc ?s ?h)
      (recon-unit ?u)
    )
    :ordered-subtasks (and (t1 (reveal-recon ?u ?h ?s)))
  )
  (:method m-combat-end-rehide
    :parameters (?u - unit)
    :task (combat-end-rehide ?u)
    :precondition (and (revealed ?u) (phase-combat-end) (not (visible ?u)))
    :ordered-subtasks (and (t1 (rehide ?u)))
  )
  (:method m-hidden-phase
    :parameters (?u - unit ?h - hex ?s - side)
    :task (hidden-phase ?u ?h)
    :precondition (and
      (hidden ?u)
      (at ?u ?h)
      (side-of ?u ?s)
      (phase-combat-start)
      (ezoc ?s ?h)
      (not (visible ?u))
    )
    :subtasks (and
      (t1 (combat-start-reveal ?u ?h))
      (t2 (combat-end-rehide ?u))
    )
    :ordering (and (< t1 t2))
  )
)

;; 【规则】8-hidden — RDDL 2.0（IPPC 2011）自包含模型：隐藏/展示/重隐与视线（8.1-8.5；NOTICE 2.1/2.2）
;; 【方言】[随机] RDDL
;; 【代码】
// 规则主干：RDDL 2.0（IPPC 2011）自包含模型：隐藏/展示/重隐与视线（8.1-8.5；NOTICE 2.1/2.2）
// 8-hidden — RDDL 2.0 (IPPC 2011) self-contained model
// source: domain/chapter/8-hidden.rules.md
// The chapter is the hidden-information interface of the game.  RDDL is fully
// observable, so ONLY the public hidden/revealed state transitions are encoded:
//   * reveal-visible: at combat start a hidden unit in an enemy LOS is revealed
//     (8.3 LOS step);
//   * reveal-on-ezoc: during movement, a hidden light-cavalry/vedette entering
//     an EZOC is revealed (8.3 recon step; the reconnaissance table lookup is
//     control-layer data, NOTICE §2.8/§5.3);
//   * rehide-unseen: at combat end, a revealed unit outside every enemy LOS is
//     hidden again (8.5).
// LOS geometry (line/between/obstacle/blocked-edge/fire-los-blocked) is the
// precomputed non-fluent los(hex, hex) (NOTICE §5.1: data/control layer).
// NOTICE §1.x: no natural-language issue is decided by this block.
// 【不可落域】8.1 :: RDDL 完全可观察，隐藏部队/遮盖算子的秘密语义由 [认知] 承载，本模型只编码公开的 hidden/revealed 状态转移 :: NOTICE 2.1
// 【不可落域】8.2 :: 遮盖算子的最上面单位与动态堆叠属于堆叠对象模型，RDDL 只能按公开隐藏标记近似 :: NOTICE 2.2
domain hidden-8 {
	requirements = { reward-deterministic };

	types {
		unit : object;
		hex : object;
		die-face : { @d1, @d2, @d3, @d4, @d5, @d6 };
	};

	pvariables {
		same-side(unit, unit) : { non-fluent, bool, default = false };
		los(hex, hex) : { non-fluent, bool, default = false };
		ezoc(hex) : { non-fluent, bool, default = false };
		vedette(unit) : { non-fluent, bool, default = false };
		light-cavalry(unit) : { non-fluent, bool, default = false };

		at(unit, hex) : { state-fluent, bool, default = false };
		hidden(unit) : { state-fluent, bool, default = false };
		revealed(unit) : { state-fluent, bool, default = false };
		phase-move : { state-fluent, bool, default = false };
		phase-combat-start : { state-fluent, bool, default = false };
		phase-combat-end : { state-fluent, bool, default = false };
		die-roll : { state-fluent, die-face, default = @d1 };

		control-begin-move : { action-fluent, bool, default = false };
		control-begin-combat : { action-fluent, bool, default = false };
		control-end-combat : { action-fluent, bool, default = false };
		reveal-visible(unit) : { action-fluent, bool, default = false };
		reveal-on-ezoc(unit) : { action-fluent, bool, default = false };
		rehide-unseen(unit) : { action-fluent, bool, default = false };
		roll-hidden-die : { action-fluent, bool, default = false };
	};

	cpfs {
		at'(?u, ?h) = KronDelta(at(?u, ?h));

		hidden'(?u) =
			if ( reveal-visible(?u) | reveal-on-ezoc(?u) ) then KronDelta(false)
			else if ( rehide-unseen(?u) ) then KronDelta(true)
			else KronDelta(hidden(?u));

		revealed'(?u) =
			if ( reveal-visible(?u) | reveal-on-ezoc(?u) ) then KronDelta(true)
			else if ( rehide-unseen(?u) ) then KronDelta(false)
			else KronDelta(revealed(?u));

		phase-move' = if ( control-begin-move ) then KronDelta(true)
		              else if ( control-begin-combat | control-end-combat ) then KronDelta(false)
		              else KronDelta(phase-move);
		phase-combat-start' = if ( control-begin-combat ) then KronDelta(true)
		                      else if ( control-end-combat ) then KronDelta(false)
		                      else KronDelta(phase-combat-start);
		phase-combat-end' = if ( control-end-combat ) then KronDelta(true)
		                   else if ( control-begin-combat | control-begin-move ) then KronDelta(false)
		                   else KronDelta(phase-combat-end);

		die-roll' =
			if ( roll-hidden-die )
			then Discrete(die-face, @d1 : 1/6, @d2 : 1/6, @d3 : 1/6,
			                        @d4 : 1/6, @d5 : 1/6, @d6 : 1/6)
			else KronDelta(die-roll);
	};

	state-action-constraints {
		// 8.3 LOS reveal at combat start
		forall_{?u : unit} [
			reveal-visible(?u) =>
				phase-combat-start ^ hidden(?u) ^
				( exists_{?v : unit, ?h : hex, ?h2 : hex} [
					at(?u, ?h) ^ at(?v, ?h2) ^ ~same-side(?u, ?v) ^ los(?h, ?h2)
				] )
		];

		// 8.3 recon reveal when a hidden light-cavalry/vedette enters an EZOC
		forall_{?u : unit} [
			reveal-on-ezoc(?u) =>
				phase-move ^ hidden(?u) ^ ( light-cavalry(?u) | vedette(?u) ) ^
				( exists_{?h : hex} [ at(?u, ?h) ^ ezoc(?h) ] )
		];

		// 8.5 re-hide at combat end when no enemy LOS reaches the unit
		forall_{?u : unit} [
			rehide-unseen(?u) =>
				phase-combat-end ^ revealed(?u) ^ ~hidden(?u) ^
				( exists_{?h : hex} [ at(?u, ?h) ] ) ^
				~( exists_{?v : unit, ?h : hex, ?h2 : hex} [
					at(?u, ?h) ^ at(?v, ?h2) ^ ~same-side(?u, ?v) ^ los(?h, ?h2)
				] )
		];

		roll-hidden-die => phase-move ^ ( exists_{?u : unit} [ hidden(?u) ] );

		control-begin-move => ~phase-move;
		control-begin-combat => ~phase-combat-start;
		control-end-combat => phase-combat-start;

		// invariants: hidden and revealed are mutually exclusive; hidden units are on-map
		forall_{?u : unit} [ ~( hidden(?u) ^ revealed(?u) ) ];
		forall_{?u : unit} [ hidden(?u) => ( exists_{?h : hex} [ at(?u, ?h) ] ) ];
		forall_{?u : unit} [ revealed(?u) => ( exists_{?h : hex} [ at(?u, ?h) ] ) ];
	};

	reward = ( if ( ( exists_{?u : unit} [ reveal-visible(?u) | reveal-on-ezoc(?u) | rehide-unseen(?u) ] ) ) then 1 else 0 );
}

non-fluents hidden-8-nf {
	domain = hidden-8;
	objects {
		unit : { red-inf, red-lc, red-ved, blue-inf1, blue-inf2 };
		hex : { h1, h2, h3, h4 };
	};
	non-fluents {
		same-side(red-inf, red-lc);
		same-side(red-inf, red-ved);
		same-side(red-lc, red-inf);
		same-side(red-lc, red-ved);
		same-side(red-ved, red-inf);
		same-side(red-ved, red-lc);
		same-side(blue-inf1, blue-inf2);
		same-side(blue-inf2, blue-inf1);
		same-side(red-inf, red-inf);
		same-side(red-lc, red-lc);
		same-side(red-ved, red-ved);
		same-side(blue-inf1, blue-inf1);
		same-side(blue-inf2, blue-inf2);
		los(h1, h1);
		los(h2, h2);
		los(h3, h3);
		los(h4, h4);
		los(h1, h2);
		los(h2, h1);
		los(h3, h4);
		los(h4, h3);
		light-cavalry(red-lc);
		vedette(red-ved);
		ezoc(h3);
	};
}

instance hidden-8-pilot {
	domain = hidden-8;
	non-fluents = hidden-8-nf;
	init-state {
		at(red-inf, h1);
		at(blue-inf1, h2);
		at(red-lc, h3);
		at(red-ved, h3);
		at(blue-inf2, h4);
		hidden(red-inf) = true;
		hidden(red-lc) = true;
		hidden(red-ved) = true;
		hidden(blue-inf1) = true;
		hidden(blue-inf2) = true;
		phase-move = false;
		phase-combat-start = false;
		phase-combat-end = false;
		die-roll = @d1;
	};
	max-nondef-actions = 1;
	horizon = 6;
	discount = 1.0;
}
