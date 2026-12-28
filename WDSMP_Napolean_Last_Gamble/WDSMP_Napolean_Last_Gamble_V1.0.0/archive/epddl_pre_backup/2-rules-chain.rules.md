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
# 2-rules-chain 多方言规则源

;; 【规则】2.0 规则链 / 2.2 夜晚回合（HDDL 任务与方法）
;; 【方言】[HDDL] 层次任务
;; 【代码】
; ============================================================
; 规则链 𝓡（《拿破仑的孤注一掷》原 2.0 游戏流程）—— HDDL
;
; 不再造方言：HDDL 就是 PDDL + HTN，method 的 :subtasks 与 :ordering
; 正好表达“链”。链上的每个节点是一条规则 r=(a,ω)，它散落在规则集里；
; 本域只负责排序，规则体（a、ω）仍留在各自的规则体系。
;
; 节点（r-*）与出处：
;   A1 天气 23.12 / A2 卡牌 24.0
;   B1 补给 17.1 / B2 回复 22.1 / B3 重组 22.2
;   B4 指挥 6.1：a 清标记(2.1-D-4a) b 分配指挥点(6.1) c 军官检定(6.31)
;                  d 放标记(6.1) e 浮桥还原(18.34)
;   C1 指挥移动 2.1-C-1/7.0 / C2 主动移动 6.32
;   D1 视线 8.3 / D2 骑兵撤退 10.2 / D2A 炮兵反应 13.0/13.5
;   D2B 进攻宣告 10.3 / D3 炮击 13.0 / D4 冲锋 14.0
;   D5 战斗 10.0 / D6 第二次视线 8.5 / 回合标记 2.1-D
;
;   2.2 夜晚回合：n-A1 脱离接触与视线 / n-A2 回复 / n-A3 卡牌
;                 n-B 行军命令分派 / n-C 夜晚行军 / n-D 回合标记
;   夜晚没有战斗阶段，且后手玩家先行动。
;
; apply-rule 是“执行该规则”的原始动作；它的前置与效果应分别取该规则的
; b,c 与 d,e（此处从简，只记 done，语义在各规则体系里）。
; ============================================================
(define (domain napoleon-chain-hddl)
  (:requirements :typing :hierarchy)
  (:types
    side round rule - object
  )
  (:constants
    r-weather r-cards
    r-supply r-recovery r-reorg
    r-cmd-clear r-cmd-assign r-cmd-check r-cmd-mark r-cmd-pontoon
    r-cmove r-amove
    r-los r-cav-retreat r-arty-reaction r-attack-decl
    r-artillery r-charge r-combat r-los2
    r-disengage r-march-order r-march
    r-marker
    - rule
  )
  (:predicates
    (day ?r - round)
    (night ?r - round)
    (first ?s - side)
    (second ?s - side)
    (done ?r - rule)
  )
  (:tasks
    (game-round ?r - round)
    (player-turn ?s - side ?r - round)
    (start-phase ?s - side ?r - round)
    (command-phase ?s - side ?r - round)
    (command-step ?s - side ?r - round)
    (movement-phase ?s - side ?r - round)
    (combat-phase ?s - side ?r - round)
    (night-turn ?s - side ?r - round)
    (night-start ?s - side ?r - round)
    (night-march-order ?s - side ?r - round)
    (night-march ?s - side ?r - round)
  )

  ; 执行一条规则（规则体的 b,c / d,e 在各自体系里）
  (:action apply-rule
    :parameters (?r - rule)
    :precondition (and)
    :effect (done ?r)
  )

  ; ---------- 回合：先手回合 -> 后手回合 -> 回合标记 ----------
  (:method m-day-round
    :parameters (?r - round ?f ?s - side)
    :task (game-round ?r)
    :precondition (and (day ?r) (first ?f) (second ?s))
    :subtasks (and
      (t1 (player-turn ?f ?r))
      (t2 (player-turn ?s ?r))
      (t3 (apply-rule r-marker)))
    :ordering (and (< t1 t2) (< t2 t3))
  )

  ; ---------- 玩家回合：A 开始 -> B 指挥 -> C 移动 -> D 战斗 ----------
  (:method m-player-turn
    :parameters (?s - side ?r - round)
    :task (player-turn ?s ?r)
    :subtasks (and
      (t1 (start-phase ?s ?r))
      (t2 (command-phase ?s ?r))
      (t3 (movement-phase ?s ?r))
      (t4 (combat-phase ?s ?r)))
    :ordering (and (< t1 t2) (< t2 t3) (< t3 t4))
  )

  ; ---------- A 开始阶段：A1 天气 -> A2 卡牌 ----------
  (:method m-start
    :parameters (?s - side ?r - round)
    :task (start-phase ?s ?r)
    :subtasks (and
      (t1 (apply-rule r-weather))
      (t2 (apply-rule r-cards)))
    :ordering (and (< t1 t2))
  )

  ; ---------- B 指挥阶段：B1 补给 -> B2 回复 -> B3 重组 -> B4 指挥 ----------
  (:method m-command
    :parameters (?s - side ?r - round)
    :task (command-phase ?s ?r)
    :subtasks (and
      (t1 (apply-rule r-supply))
      (t2 (apply-rule r-recovery))
      (t3 (apply-rule r-reorg))
      (t4 (command-step ?s ?r)))
    :ordering (and (< t1 t2) (< t2 t3) (< t3 t4))
  )

  ; ---------- B4 指挥环节：a 清标记 -> b 分配指挥点 -> c 军官检定
  ;            -> d 放标记 -> e 浮桥还原 ----------
  (:method m-command-step
    :parameters (?s - side ?r - round)
    :task (command-step ?s ?r)
    :subtasks (and
      (t1 (apply-rule r-cmd-clear))
      (t2 (apply-rule r-cmd-assign))
      (t3 (apply-rule r-cmd-check))
      (t4 (apply-rule r-cmd-mark))
      (t5 (apply-rule r-cmd-pontoon)))
    :ordering (and (< t1 t2) (< t2 t3) (< t3 t4) (< t4 t5))
  )

  ; ---------- C 移动阶段：C1 指挥移动 -> C2 主动移动 ----------
  (:method m-movement
    :parameters (?s - side ?r - round)
    :task (movement-phase ?s ?r)
    :subtasks (and
      (t1 (apply-rule r-cmove))
      (t2 (apply-rule r-amove)))
    :ordering (and (< t1 t2))
  )

  ; ---------- D 战斗阶段：D1 视线 -> D2 骑兵撤退 -> D2A 炮兵反应
  ;            -> D2B 进攻宣告 -> D3 炮击 -> D4 冲锋 -> D5 战斗 -> D6 第二次视线 ----------
  (:method m-combat
    :parameters (?s - side ?r - round)
    :task (combat-phase ?s ?r)
    :subtasks (and
      (t1 (apply-rule r-los))
      (t2 (apply-rule r-cav-retreat))
      (t3 (apply-rule r-arty-reaction))
      (t4 (apply-rule r-attack-decl))
      (t5 (apply-rule r-artillery))
      (t6 (apply-rule r-charge))
      (t7 (apply-rule r-combat))
      (t8 (apply-rule r-los2)))
    :ordering (and
      (< t1 t2) (< t2 t3) (< t3 t4) (< t4 t5)
      (< t5 t6) (< t6 t7) (< t7 t8))
  )

  ; ============================================================
  ; 2.2 夜晚回合：后手先 -> 先手 -> 回合标记；无战斗阶段
  ; ============================================================
  (:method m-night-round
    :parameters (?r - round ?f ?s - side)
    :task (game-round ?r)
    :precondition (and (night ?r) (first ?f) (second ?s))
    :subtasks (and
      (t1 (night-turn ?s ?r))
      (t2 (night-turn ?f ?r))
      (t3 (apply-rule r-marker)))
    :ordering (and (< t1 t2) (< t2 t3))
  )

  ; 夜晚玩家回合：A 开始 -> B 行军命令 -> C 夜晚行军
  (:method m-night-turn
    :parameters (?s - side ?r - round)
    :task (night-turn ?s ?r)
    :subtasks (and
      (t1 (night-start ?s ?r))
      (t2 (night-march-order ?s ?r))
      (t3 (night-march ?s ?r)))
    :ordering (and (< t1 t2) (< t2 t3))
  )

  ; A：脱离接触与视线 -> 回复 -> 卡牌
  (:method m-night-start
    :parameters (?s - side ?r - round)
    :task (night-start ?s ?r)
    :subtasks (and
      (t1 (apply-rule r-disengage))
      (t2 (apply-rule r-recovery))
      (t3 (apply-rule r-cards)))
    :ordering (and (< t1 t2) (< t2 t3))
  )

  ; B：行军命令分派
  (:method m-night-march-order
    :parameters (?s - side ?r - round)
    :task (night-march-order ?s ?r)
    :subtasks (and (t1 (apply-rule r-march-order)))
  )

  ; C：夜晚行军
  (:method m-night-march
    :parameters (?s - side ?r - round)
    :task (night-march ?s ?r)
    :subtasks (and (t1 (apply-rule r-march)))
  )
)

;; 【规则】2-rules-chain PDDL 领域声明
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
(:types
    phase - object
  )
(:constants
    d1-weather d1-cards d1-supply d1-recovery d1-reorg d1-command d1-move-cmd d1-move-active d1-los d1-cav-retreat d1-art-reaction d1-attack-declare d1-bombard d1-charge d1-combat d1-second-los d2-supply d2-recovery d2-reorg d2-command d2-move-cmd d2-move-active d2-los d2-cav-retreat d2-art-reaction d2-attack-declare d2-bombard d2-charge d2-combat d2-second-los n1-disengage n1-recovery n1-cards n1-order n1-move n1-end n2-disengage n2-recovery n2-cards n2-order n2-move n2-end - phase
  )
(:predicates
    (phase ?p - phase)
    (next ?p ?q - phase)
  )

;; 【规则】2-rules-chain PDDL derived — 链条内容写在本域里：next 由下面的派生谓词给出（不再是问题文件里的表）
;; 【方言】[派生] PDDL2.2
;; 【代码】
(:derived (next ?p ?q - phase)
    (or
      (and (= ?p d1-weather) (= ?q d1-cards))
      (and (= ?p d1-cards) (= ?q d1-supply))
      (and (= ?p d1-supply) (= ?q d1-recovery))
      (and (= ?p d1-recovery) (= ?q d1-reorg))
      (and (= ?p d1-reorg) (= ?q d1-command))
      (and (= ?p d1-command) (= ?q d1-move-cmd))
      (and (= ?p d1-move-cmd) (= ?q d1-move-active))
      (and (= ?p d1-move-active) (= ?q d1-los))
      (and (= ?p d1-los) (= ?q d1-cav-retreat))
      (and (= ?p d1-cav-retreat) (= ?q d1-art-reaction))
      (and (= ?p d1-art-reaction) (= ?q d1-attack-declare))
      (and (= ?p d1-attack-declare) (= ?q d1-bombard))
      (and (= ?p d1-bombard) (= ?q d1-charge))
      (and (= ?p d1-charge) (= ?q d1-combat))
      (and (= ?p d1-combat) (= ?q d1-second-los))
      (and (= ?p d1-second-los) (= ?q d2-supply))
      (and (= ?p d2-supply) (= ?q d2-recovery))
      (and (= ?p d2-recovery) (= ?q d2-reorg))
      (and (= ?p d2-reorg) (= ?q d2-command))
      (and (= ?p d2-command) (= ?q d2-move-cmd))
      (and (= ?p d2-move-cmd) (= ?q d2-move-active))
      (and (= ?p d2-move-active) (= ?q d2-los))
      (and (= ?p d2-los) (= ?q d2-cav-retreat))
      (and (= ?p d2-cav-retreat) (= ?q d2-art-reaction))
      (and (= ?p d2-art-reaction) (= ?q d2-attack-declare))
      (and (= ?p d2-attack-declare) (= ?q d2-bombard))
      (and (= ?p d2-bombard) (= ?q d2-charge))
      (and (= ?p d2-charge) (= ?q d2-combat))
      (and (= ?p d2-combat) (= ?q d2-second-los))
      (and (= ?p d2-second-los) (= ?q d1-weather))
      (and (= ?p n1-disengage) (= ?q n1-recovery))
      (and (= ?p n1-recovery) (= ?q n1-cards))
      (and (= ?p n1-cards) (= ?q n1-order))
      (and (= ?p n1-order) (= ?q n1-move))
      (and (= ?p n1-move) (= ?q n1-end))
      (and (= ?p n1-end) (= ?q n2-disengage))
      (and (= ?p n2-disengage) (= ?q n2-recovery))
      (and (= ?p n2-recovery) (= ?q n2-cards))
      (and (= ?p n2-cards) (= ?q n2-order))
      (and (= ?p n2-order) (= ?q n2-move))
      (and (= ?p n2-move) (= ?q n2-end))
      (and (= ?p n2-end) (= ?q n1-disengage))
    ))

;; 【规则】2-rules-chain PDDL action — 规则链的推进（控制词汇，不是规则体系里的原子动作）
;; 【方言】[经典] PDDL1.2/ADL
;; 【代码】
  (:action advance-phase
    :parameters (?p ?q - phase)
    :precondition (and
      (phase ?p)
      (next ?p ?q)
    )
    :effect (and
      (not (phase ?p))
      (phase ?q)
    )
  )

;; 【规则】2.0 阶段顺序——任一状态至多一个当前阶段
;; 【方言】[约束] PDDL3
;; 【代码】
(:constraints
  (and
    (always
      (forall (?p ?q - phase)
        (imply (and (phase ?p) (phase ?q)) (= ?p ?q))))))
