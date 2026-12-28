; ============================================================
; 《拿破仑的孤注一掷》卡牌 27「侧翼受掩护」—— PDDL 2.2
;
; 卡面（战术卡牌 4/6，-1 分数，牌堆 ③）：
;   当一个己方单位或堆叠得到撤退结果时可以打出此卡牌。作为规则
;   12.31 的例外，该堆叠可以撤退进入或穿过任何刚刚在此战斗阶段
;   进行了战后推进的敌方战斗单位或堆叠的控制区。允许直接从一个
;   敌方控制区进入另一个敌方控制区。如果所选的堆叠中有将领，则
;   任何相邻的己方堆叠在本回合被迫撤退时，也可以撤退穿过敌方
;   控制区（如上文）。
;
; 规则接口：
;   12.31 撤退与敌方控制区；10.31 战后推进；9.0 控制区；24.4 卡牌
;   移动力；24.23 胜利点数（本卡 -1）。
;
; 建模约定：
;   - 打卡：-1 分、4/6；前置为该堆叠已有撤退结果（retreat-result）。
;   - flank-covered：所选堆叠获准撤退进入/穿过“刚刚战后推进的敌方
;     单位”的控制区；允许 ZOC→ZOC。
;   - 将领延伸：所选堆叠有将领时，相邻己方堆叠也获得 flank-covered
;     （本回合被迫撤退时可用）。
;   - retreat-through-ok 派生：flank-covered + 目标格在某个“刚战后
;     推进”的敌方单位的控制区内。
; ============================================================
(define (domain napoleon-card-27-flank-covered)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :existential-preconditions :conditional-effects
    :derived-predicates
  )
  (:types
    side card card-type stack hex - object
  )
  (:constants
    tactical - card-type
  )
  (:predicates
    ; ---- 卡牌与回合 ----
    (in-hand ?c - card ?s - side)
    (card-type ?c - card ?t - card-type)
    (played ?c - card)
    (phase-combat ?s - side)
    ; ---- 堆叠与撤退 ----
    (stack-side ?k - stack ?s - side)
    (enemy-side ?e - stack ?s - side)
    (retreat-result ?k - stack)
    (at ?k - stack ?h - hex)
    (has-leader ?k - stack)
    (adjacent-stack ?k1 - stack ?k2 - stack)
    ; ---- 本卡效果 ----
    (just-advanced ?e - stack)   ; 本战斗阶段刚进行战后推进的敌方单位/堆叠
    (ezoc-of ?e - stack ?h - hex)
    (flank-covered ?k - stack)
    (retreat-through-ok ?k - stack ?from - hex ?to - hex ?s - side)
  )
  (:functions
    (inf-mp ?c - card)      ; 24.4：卡牌顶部步兵移动力 4
    (cav-mp ?c - card)      ; 24.4：卡牌顶部骑兵移动力 6
    (vp ?c - card)          ; 24.23：胜利点数 -1
    (deck-count ?c - card)  ; 牌堆中的数量 3
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (score ?s - side)
  )

  ; ----------------------------------------------------------
  ; 撤退穿过敌方控制区：目标格在“刚战后推进”的敌方控制区内
  ; ----------------------------------------------------------
  (:derived (retreat-through-ok ?k - stack ?from - hex ?to - hex ?s - side)
    (and
      (flank-covered ?k)
      (stack-side ?k ?s)
      (exists (?e - stack)
        (and (enemy-side ?e ?s)
             (just-advanced ?e)
             (ezoc-of ?e ?to)))))

  ; ----------------------------------------------------------
  ; 打出卡牌 27：-1 分，4/6；所选堆叠获准穿过敌方控制区
  ; ----------------------------------------------------------
  (:action play-tactical-card-27
    :parameters (?c - card ?s - side ?k - stack)
    :precondition (and
      (phase-combat ?s)
      (in-hand ?c ?s)
      (card-type ?c tactical)
      (not (played ?c))
      (stack-side ?k ?s)
      (retreat-result ?k)
    )
    :effect (and
      (played ?c)
      (increase (score ?s) (vp ?c))
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (flank-covered ?k)
      ; 所选堆叠含将领：相邻己方堆叠也获准
      (when (has-leader ?k)
        (forall (?k2 - stack)
          (when (adjacent-stack ?k2 ?k)
            (flank-covered ?k2))))
    )
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. “得到撤退结果”：retreat-result 由 12.x 的战斗结算写入；本域只读。
; 2. “刚刚战后推进的敌方单位”：just-advanced 由 10.31 的战后推进
;    写入本战斗阶段；本域只读。
; 3. “进入或穿过控制区、允许 ZOC→ZOC”：retreat-through-ok 只要求
;    目标格在某个刚推进敌方的控制区内，不禁止 ZOC→ZOC。
; 4. “将领延伸”：所选堆叠 has-leader 时，adjacent-stack 的己方堆叠
;    也置 flank-covered；实际撤退仍由 12.31 的动作消费。
; 5. 4/6 与 -1 分：4/6 按卡面数据赋给该方移动力；-1 分由 vp 处理。
; ============================================================
