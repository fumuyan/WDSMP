; ============================================================
; 《拿破仑的孤注一掷》卡牌 05「提早到达」—— PDDL 2.2
;
; 卡面（模式卡牌 4/6，-1 分数，牌堆 ①）：
;   地图上的所有己方“初始”部队在第一回合都接受指挥。
;   此卡牌会取消卡牌 #2 推迟开始的效果。
;
; 规则接口：
;   24.31/24.52/24.53 第一回合模式卡按点数升序打出；24.4 卡牌移动力；
;   24.23 胜利点数（本卡 -1）；6.2 接受指挥；卡牌 #2「推迟开始」
;   （24.5）的 delayed-start + sleeping。
;
; 建模约定：
;   - (initial-unit ?u) 是静态标记：只给开局在地图上的部队，增援不标。
;   - 第一效果：对每个 unit-side ?s、initial-unit、且 at 在地图上的
;     单位置 (in-command ?u)。
;   - 第二效果：删除 (delayed-start ?s)，并对该方所有 leader 删除
;     (sleeping ?g)——即取消 #2 的效果。
;   - in-command 的后续重置由 6.x 的指挥环节负责；本卡只做第一回合的授予。
; ============================================================
(define (domain napoleon-card-05-early-arrival)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :existential-preconditions :conditional-effects
  )
  (:types
    side card card-type unit hex - object
  )
  (:constants
    mode - card-type
  )
  (:predicates
    ; ---- 卡牌与回合 ----
    (in-hand ?c - card ?s - side)
    (card-type ?c - card ?t - card-type)
    (played ?c - card)
    (mode-card-step)
    ; ---- 部队与指挥 ----
    (unit-side ?u - unit ?s - side)
    (initial-unit ?u - unit)
    (in-command ?u - unit)
    (at ?u - unit ?h - hex)
    ; ---- 卡牌 #2 的状态 ----
    (leader ?g - unit)
    (sleeping ?g - unit)
    (delayed-start ?s - side)
  )
  (:functions
    (inf-mp ?c - card)      ; 24.4：卡牌顶部步兵移动力 4
    (cav-mp ?c - card)      ; 24.4：卡牌顶部骑兵移动力 6
    (vp ?c - card)          ; 24.23：胜利点数 -1
    (deck-count ?c - card)  ; 牌堆中的数量 1
    (mode-rank ?c - card)   ; 24.52：模式卡点数 5
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (score ?s - side)
  )

  ; ----------------------------------------------------------
  ; 打出卡牌 05：初始部队第一回合接受指挥，并取消 #2
  ; ----------------------------------------------------------
  (:action play-mode-card-05
    :parameters (?c - card ?s - side)
    :precondition (and
      (mode-card-step)
      (in-hand ?c ?s)
      (card-type ?c mode)
      (not (played ?c))
      ; 24.52：按点数升序，不能跳过点数更小的未打出模式卡
      (not (exists (?c2 - card)
             (and (in-hand ?c2 ?s)
                  (card-type ?c2 mode)
                  (not (played ?c2))
                  (< (mode-rank ?c2) (mode-rank ?c)))))
    )
    :effect (and
      (played ?c)
      (increase (score ?s) (vp ?c))
      ; 24.4 / 24.53：本卡移动力生效；后打的模式卡覆盖
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      ; 第一效果：地图上的己方“初始”部队接受指挥
      (forall (?u - unit ?h - hex)
        (when (and (unit-side ?u ?s) (initial-unit ?u) (at ?u ?h))
          (in-command ?u)))
      ; 第二效果：取消 #2「推迟开始」
      (not (delayed-start ?s))
      (forall (?g - unit)
        (when (and (leader ?g) (unit-side ?g ?s))
          (not (sleeping ?g))))
    )
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. “初始部队”：initial-unit 是静态标记，由问题文件按剧本开局在图上
;    的部队给出；19.0 的增援进场单位不标。
; 2. “在第一回合都接受指挥”：本卡在模式卡阶段设置 in-command；6.x 的
;    指挥环节按正常规则重置/维持，第一回合之后不再由本卡授予。
; 3. “取消 #2 推迟开始”：删除 delayed-start 与该方统帅的 sleeping；
;    #2 域的 wake-threshold/rolled 等辅助事实不再影响已醒状态。
; 4. 本卡 -1 分：vp = -1，play 时 score 减 1。
; ============================================================
