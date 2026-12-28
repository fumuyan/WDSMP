; ============================================================
; 《拿破仑的孤注一掷》卡牌 22「虎口余生」—— PDDL 2.2
;
; 卡面（战术卡牌 4/6，0 分数，牌堆 ②）：
;   败兵杀出血路
;   任一撤退中的包含骑兵的堆叠可以进入敌方控制区，但不能从一个
;   敌方控制区进入另一个敌方控制区（忽略撤退堆叠开始时所在的敌方
;   控制区）。
;   该堆叠可以在结束撤退时仍与敌军“保持接触”（而不会被消灭）。
;
; 规则接口：
;   12.x 撤退；9.0 敌方控制区；14.0 骑兵；24.4 卡牌移动力；
;   24.23 胜利点数（本卡 0）。
;
; 建模约定：
;   - 打卡：0 分、4/6，选取一个撤退中的含骑兵堆叠，置
;     tiger-escape-turn + escape-contact。
;   - escape-move-ok 派生：撤退中的含骑兵堆叠可进入敌方控制区；
;     但若起点在敌方控制区且不是撤退起始格，则终点也不能在敌方
;     控制区；撤退起始格所在的敌方控制区被忽略。
;   - escape-contact 允许该堆叠在结束撤退时保持接触而不被消灭；
;     由 12.x 的撤退结束结算消费。
; ============================================================
(define (domain napoleon-card-22-tiger-escape)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :disjunctive-preconditions :existential-preconditions
    :equality :derived-predicates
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
    (retreating ?k - stack)
    (stack-has-cavalry ?k - stack)
    (retreat-start ?k - stack ?h - hex)
    (ezoc-hex ?h - hex)
    (tiger-escape-turn ?s - side)
    (escape-contact ?k - stack)
    (escape-move-ok ?k - stack ?from - hex ?to - hex ?s - side)
  )
  (:functions
    (inf-mp ?c - card)      ; 24.4：卡牌顶部步兵移动力 4
    (cav-mp ?c - card)      ; 24.4：卡牌顶部骑兵移动力 6
    (vp ?c - card)          ; 24.23：胜利点数 0
    (deck-count ?c - card)  ; 牌堆中的数量 2
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (score ?s - side)
  )

  ; ----------------------------------------------------------
  ; 撤退中的含骑兵堆叠的 ZOC 通行规则
  ; ----------------------------------------------------------
  (:derived (escape-move-ok ?k - stack ?from - hex ?to - hex ?s - side)
    (and
      (tiger-escape-turn ?s)
      (stack-side ?k ?s)
      (retreating ?k)
      (stack-has-cavalry ?k)
      (exists (?start - hex)
        (and (retreat-start ?k ?start)
             (or (not (ezoc-hex ?from))
                 (= ?from ?start)
                 (not (ezoc-hex ?to)))))))

  ; ----------------------------------------------------------
  ; 打出卡牌 22：0 分，4/6，选取撤退中的含骑兵堆叠
  ; ----------------------------------------------------------
  (:action play-tactical-card-22
    :parameters (?c - card ?s - side ?k - stack)
    :precondition (and
      (phase-combat ?s)
      (in-hand ?c ?s)
      (card-type ?c tactical)
      (not (played ?c))
      (stack-side ?k ?s)
      (retreating ?k)
      (stack-has-cavalry ?k)
    )
    :effect (and
      (played ?c)
      (increase (score ?s) (vp ?c))
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (tiger-escape-turn ?s)
      (escape-contact ?k)
    )
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. “撤退中的含骑兵堆叠”：retreating + stack-has-cavalry 由 12.x 的
;    撤退流程写入；本域只读。
; 2. “ZOC→ZOC 禁止、起始 ZOC 忽略”：escape-move-ok 派生；起点在
;    敌方控制区且非起始格时，终点不得在敌方控制区；起始格忽略。
; 3. “保持接触而不被消灭”：escape-contact 由 12.x 的撤退结束结算
;    消费；本域只置标志。
; 4. 4/6 与 0 分：4/6 按卡面数据赋给该方移动力；0 分不减分。
; ============================================================
