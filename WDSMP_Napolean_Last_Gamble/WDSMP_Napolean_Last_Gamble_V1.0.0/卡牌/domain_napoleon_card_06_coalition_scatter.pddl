; ============================================================
; 《拿破仑的孤注一掷》卡牌 06（红色 / 反法同盟）「编制打散」
; —— PDDL 2.2
;
; 卡面（模式卡牌 5/7，+1 分数，牌堆 ①）：
;   选择一个编制。法军玩家掷一颗六面骰（24.57）。
;   1-2，部队需要休息：被打散的编制中最强的堆叠被移出地图，并立刻
;       从最近的己方增援进场格（如果没有的话，则从最近的地图边缘
;       道路/小径格）重新进场。拥有者可以为该部队写下一项行军命令。
;   3-4，分遣：法军玩家从所选的反法同盟编制中移动任意 4 个单位到
;       最近的地图边缘进场格。这些单位在下一回合作为增援进场。
;   5-6，剽掠：法军玩家选择一个距离最强的堆叠 6 格以内的城镇（如果
;       没有，则选择不穿过禁入地形能到达的最近城镇）。反法同盟玩家
;       从被打散的编制中将任意 2 个轻骑兵单位移动到该城镇中。如果
;       没有足够的轻骑兵，则移动步兵作为代替。
;
; 规则接口：
;   24.57 编制打散；24.31/24.52/24.53 模式卡；24.4 卡牌移动力；
;   24.23 胜利点数（本卡 +1）；7.5 道路行军；17.4/17.5 补给源；
;   9.0 禁入地形；19.0 增援进场。
;
; 建模约定：
;   - 目标编制为反法同盟编制：formation-side ?f ?s（?s 为反法同盟）
;     + enemy-side ?s ?t（?t 为法军）。
;   - 六面骰用 :probabilistic 三支，各 2/6：scatter-rest（1-2）、
;     scatter-detach（3-4）、scatter-plunder（5-6）。
;   - 1-2：rest-reenter 把最强堆叠移出并从最近己方增援进场格/边缘
;     道路重新进场，置 march-order。
;   - 3-4：detach-unit 逐个移 4 个单位到最近边缘进场格，detach-done
;     后作为下回合增援。
;   - 5-6：plunder-unit 把 2 个轻骑兵（不足时步兵）移到最强堆叠
;     6 格内的城镇，plunder-done。
;   - 最小算例固定 1-2 结果，只演练 rest-reenter。
; ============================================================
(define (domain napoleon-card-06-coalition-scatter)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :disjunctive-preconditions :probabilistic-effects
    :conditional-effects
  )
  (:types
    side card card-type formation unit hex town - object
  )
  (:constants
    mode - card-type
  )
  (:predicates
    ; ---- 卡牌与回合 ----
    (mode-card-step)
    (in-hand ?c - card ?s - side)
    (card-type ?c - card ?t - card-type)
    (played ?c - card)
    ; ---- 编制与地图 ----
    (formation-side ?f - formation ?s - side)
    (enemy-side ?s - side ?t - side)
    (formation-of ?u - unit ?f - formation)
    (unit-side ?u - unit ?s - side)
    (strongest-stack ?f - formation ?h - hex)
    (nearest-entry ?f - formation ?h - hex)
    (nearest-edge ?f - formation ?h - hex)
    (within-6 ?h1 - hex ?h2 - hex)
    (town ?t - town)
    (road ?h - hex)
    (trail ?h - hex)
    ; ---- 三种结果 ----
    (scatter-pending ?f - formation)
    (scatter-rest ?f - formation)
    (scatter-detach ?f - formation)
    (scatter-plunder ?f - formation)
    ; ---- 1-2 ----
    (rest-reenter ?f - formation ?h - hex)
    (removed-stack ?f - formation)
    (march-order ?f - formation)
    ; ---- 3-4 ----
    (detached ?u - unit)
    (detach-entry ?f - formation ?h - hex)
    (detach-done ?f - formation)
    ; ---- 5-6 ----
    (plunder-moved ?u - unit ?t - town)
    (plunder-done ?f - formation)
    (light-cavalry ?u - unit)
    (infantry ?u - unit)
    ; ---- 完成 ----
    (scatter-resolved ?f - formation)
  )
  (:functions
    (inf-mp ?c - card)
    (cav-mp ?c - card)
    (vp ?c - card)
    (deck-count ?c - card)
    (mode-rank ?c - card)
    (score ?s - side)
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (detach-count ?s - side)
    (plunder-count ?s - side)
  )

  ; ----------------------------------------------------------
  ; 打出红色版「编制打散」：+1 分，5/7
  ; ----------------------------------------------------------
  (:action play-mode-card-06-red
    :parameters (?c - card ?s - side ?f - formation ?t - side)
    :precondition (and
      (mode-card-step)
      (in-hand ?c ?s)
      (card-type ?c mode)
      (not (played ?c))
      (formation-side ?f ?s)
      (enemy-side ?s ?t)
    )
    :effect (and
      (played ?c)
      (increase (score ?s) (vp ?c))
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (scatter-pending ?f)
      (assign (detach-count ?s) 0)
      (assign (plunder-count ?s) 0)
    )
  )

  ; ----------------------------------------------------------
  ; 掷骰：1-2 休息；3-4 分遣；5-6 剽掠
  ; ----------------------------------------------------------
  (:action scatter-roll
    :parameters (?f - formation)
    :precondition (scatter-pending ?f)
    :effect (probabilistic
      (/ 2 6) (and (not (scatter-pending ?f)) (scatter-rest ?f))
      (/ 2 6) (and (not (scatter-pending ?f)) (scatter-detach ?f))
      (/ 2 6) (and (not (scatter-pending ?f)) (scatter-plunder ?f)))
  )

  ; ----------------------------------------------------------
  ; 1-2 部队需要休息：最强堆叠移出并从最近进场格/边缘重新进场
  ; ----------------------------------------------------------
  (:action rest-reenter
    :parameters (?f - formation ?h - hex)
    :precondition (and
      (scatter-rest ?f)
      (or (nearest-entry ?f ?h) (nearest-edge ?f ?h))
      (or (road ?h) (trail ?h))
    )
    :effect (and
      (not (scatter-rest ?f))
      (not (scatter-pending ?f))
      (removed-stack ?f)
      (rest-reenter ?f ?h)
      (march-order ?f)
      (scatter-resolved ?f)
    )
  )

  ; ----------------------------------------------------------
  ; 3-4 分遣：逐个移 4 个单位到最近边缘进场格
  ; ----------------------------------------------------------
  (:action detach-unit
    :parameters (?u - unit ?f - formation ?h - hex ?s - side)
    :precondition (and
      (scatter-detach ?f)
      (formation-of ?u ?f)
      (not (detached ?u))
      (< (detach-count ?s) 4)
      (nearest-edge ?f ?h)
      (or (road ?h) (trail ?h))
    )
    :effect (and
      (detached ?u)
      (detach-entry ?f ?h)
      (increase (detach-count ?s) 1)
    )
  )

  (:action finish-detach
    :parameters (?f - formation ?s - side)
    :precondition (and
      (scatter-detach ?f)
      (>= (detach-count ?s) 4)
    )
    :effect (and
      (not (scatter-detach ?f))
      (not (scatter-pending ?f))
      (detach-done ?f)
      (scatter-resolved ?f)
    )
  )

  ; ----------------------------------------------------------
  ; 5-6 剽掠：2 个轻骑兵（不足时步兵）移到 6 格内城镇
  ; ----------------------------------------------------------
  (:action plunder-unit
    :parameters (?u - unit ?f - formation ?t - town ?s - side ?h - hex)
    :precondition (and
      (scatter-plunder ?f)
      (formation-of ?u ?f)
      (town ?t)
      (strongest-stack ?f ?h)
      (within-6 ?h ?t)
      (or (light-cavalry ?u) (infantry ?u))
      (< (plunder-count ?s) 2)
    )
    :effect (and
      (plunder-moved ?u ?t)
      (increase (plunder-count ?s) 1)
    )
  )

  (:action finish-plunder
    :parameters (?f - formation ?s - side)
    :precondition (and
      (scatter-plunder ?f)
      (>= (plunder-count ?s) 2)
    )
    :effect (and
      (not (scatter-plunder ?f))
      (not (scatter-pending ?f))
      (plunder-done ?f)
      (scatter-resolved ?f)
    )
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. 目标编制为反法同盟编制：formation-side ?f ?s + enemy-side ?s ?t；
;    法军玩家由 ?t 表示，掷骰/选择由卡牌效果承担。
; 2. “最强的堆叠”：strongest-stack 由问题/编制数据预计算。
; 3. “最近的己方增援进场格/边缘”：nearest-entry / nearest-edge 预计算。
; 4. “城镇、6 格内、禁入地形”：town / within-6 预计算；禁入地形已在
;    最近城镇的选择中排除。
; 5. “下一回合作为增援进场”：detach-entry + detached 由 19.0 消费。
; ============================================================
