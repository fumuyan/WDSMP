; ============================================================
; 《拿破仑的孤注一掷》卡牌 31「德蒙蒂翁 ★」—— PDDL 2.2
;
; 卡面（游戏卡牌 5/7，-2 分数，牌堆 ①，★）：
;   通过打出这张卡牌，拿破仑任命苏尔特元帅的副官弗朗索瓦-热代翁·
;   巴伊·德蒙蒂翁担负与各军的军长们联络的重任。德蒙蒂翁采用了军长们
;   更熟悉的老方法进行联络，并且每次派出不止一个信使前往收信人处。
;   命令将会更为清晰、迅速、简练而不致引起误解。
;
;   在此卡牌打出的回合：
;   - 本回合和接下来的 3 个回合中，拿破仑的指挥值额外加 1。
;   - 在下次补给检定时，所有（不在敌方控制区内的）己方单位有补给。
;
; 规则接口：
;   6.1 指挥值；17.0 补给检定；9.0 敌方控制区；24.4 卡牌移动力；
;   24.23 胜利点数（本卡 -2）。
;
; 建模约定：
;   - 打卡：-2 分、5/7；置 napoleon-cp-bonus + bonus-turns = 4
;     （本回合 + 接下来 3 回合）；置 supply-all。
;   - 指挥值：6.1 的分配读取 napoleon-cp-bonus；
;     advance-desmontion-turn 每回合结束减 1，归零清除。
;   - 补给：supplied 派生——supply-all + 该单位不在敌方控制区；
;     17.0 的补给检定读取。
; ============================================================
(define (domain napoleon-card-31-desmontion)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :existential-preconditions :derived-predicates
  )
  (:types
    side card card-type unit hex - object
  )
  (:constants
    game - card-type
  )
  (:predicates
    ; ---- 卡牌与回合 ----
    (in-hand ?c - card ?s - side)
    (card-type ?c - card ?t - card-type)
    (played ?c - card)
    (phase-command ?s - side)
    (turn-end ?s - side)
    ; ---- 将领、部队与地图 ----
    (unit-side ?u - unit ?s - side)
    (leader ?u - unit)
    (napoleon ?u - unit)
    (at ?u - unit ?h - hex)
    (in-ezoc ?h - hex)
    ; ---- 本卡效果 ----
    (napoleon-cp-bonus ?s - side)
    (supply-all ?s - side)
    (supplied ?u - unit ?s - side)
  )
  (:functions
    (inf-mp ?c - card)      ; 24.4：卡牌顶部步兵移动力 5
    (cav-mp ?c - card)      ; 24.4：卡牌顶部骑兵移动力 7
    (vp ?c - card)          ; 24.23：胜利点数 -2
    (deck-count ?c - card)  ; 牌堆中的数量 1
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (score ?s - side)
    (bonus-turns ?s - side) ; 指挥值加成的剩余回合数
  )

  ; ----------------------------------------------------------
  ; 补给：supply-all 期间，不在敌方控制区的己方单位有补给
  ; ----------------------------------------------------------
  (:derived (supplied ?u - unit ?s - side)
    (and
      (supply-all ?s)
      (unit-side ?u ?s)
      (not (exists (?h - hex)
             (and (at ?u ?h) (in-ezoc ?h))))))

  ; ----------------------------------------------------------
  ; 打出卡牌 31：-2 分，5/7；指挥值 +1（4 回合）+ 补给
  ; ----------------------------------------------------------
  (:action play-game-card-31
    :parameters (?c - card ?s - side ?n - unit)
    :precondition (and
      (phase-command ?s)
      (in-hand ?c ?s)
      (card-type ?c game)
      (not (played ?c))
      (napoleon ?n)
      (leader ?n)
      (unit-side ?n ?s)
    )
    :effect (and
      (played ?c)
      (increase (score ?s) (vp ?c))
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (napoleon-cp-bonus ?s)
      (assign (bonus-turns ?s) 4)
      (supply-all ?s)
    )
  )

  ; ----------------------------------------------------------
  ; 回合结束：指挥值加成剩余回合递减
  ; ----------------------------------------------------------
  (:action advance-desmontion-turn
    :parameters (?s - side)
    :precondition (and
      (turn-end ?s)
      (napoleon-cp-bonus ?s)
    )
    :effect (and
      (decrease (bonus-turns ?s) 1)
      (when (= (bonus-turns ?s) 1)
        (not (napoleon-cp-bonus ?s)))
    )
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. “拿破仑的指挥值额外加 1”：napoleon-cp-bonus 由 6.1 的分配读取。
; 2. “本回合和接下来 3 个回合”：bonus-turns 初始 4，每回合结束减 1，
;    归零清除。
; 3. “下次补给检定所有不在敌方控制区的己方单位有补给”：supplied
;    派生供 17.0 读取；supply-all 的清除由下一次补给检定后处理。
; 4. 5/7 与 -2 分：5/7 按卡面数据赋给该方移动力；-2 分由 vp 处理。
; ============================================================
