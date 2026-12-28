; ============================================================
; 《拿破仑的孤注一掷》卡牌 06「编制打散」—— PDDL 2.2
;
; 卡面（模式卡牌 5/7，+1 分数，牌堆 ①）：
;   选择一个编制（见 24.57）。反法同盟玩家掷一颗六面骰。
;   1-2，不情愿的向导：反法同盟玩家选择该编制中战斗力最强的格的
;   6 格范围以内（不能穿过禁入地形）的一个道路或小径格。法军玩家将
;   被打散的编制以道路行军纵队状态重新部署到该道路或小径上，所选的
;   格作为纵队的开头，每格一个单位，各单位之间没有间隔。
;   3-4，行军迟缓：反法同盟玩家将该编制中战斗力最强的格中的所有
;   单位朝任意方向移动最多 4 点步兵移动点数。法军玩家将该编制的
;   其余单位移动最多 4/6 移动点数（取决于单位类型）。
;   5-6，奔赴战场：反法同盟玩家选择最近的补给源格的 6 格范围以内
;   （不能穿过禁入地形）的一个道路或小径格。法军玩家将被打散的编制
;   部署到该道路或小径格的 1 格范围以内。
;
; 规则接口：
;   24.57 选择被打击的编制；24.31/24.52/24.53 模式卡升序与移动力；
;   24.4 卡牌移动力；24.23 胜利点数（本卡 +1）；7.5 道路行军纵队；
;   17.4/17.5 补给源；9.0 禁入地形（本卡只引用“不能穿过”）。
;
; 建模约定：
;   - 目标编制是敌方编制：formation-side ?f ?t + enemy-side ?s ?t。
;   - 六面骰三支各 2/6：scatter-guide（1-2）、scatter-slow（3-4）、
;     scatter-rush（5-6）；roll 后清 scatter-pending。
;   - 1-2：guide-layout 由问题生成器预计算（头格、逐格无间隔、每格
;     一单位）；guide-ready 校验头格在最强格 6 格内、道路/小径、目标
;     不堆叠。
;   - 3-4：置 scatter-move + scatter-mp（最强格内 4；其余非骑兵 4、
;     骑兵 6）；实际移动交给 7.0。
;   - 5-6：rush-layout 预计算；rush-ready 校验锚格在最近补给源 6 格
;     内、各目标在锚格 1 格内。
;   - 最小算例固定 1-2 结果，只演练 guide-redeploy。
; ============================================================
(define (domain napoleon-card-06-formation-scatter)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :disjunctive-preconditions :existential-preconditions
    :conditional-effects :probabilistic-effects :derived-predicates
  )
  (:types
    side card card-type formation unit hex - object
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
    ; ---- 编制 ----
    (formation-side ?f - formation ?s - side)
    (enemy-side ?s - side ?t - side)
    (formation-of ?u - unit ?f - formation)
    (at ?u - unit ?h - hex)
    ; ---- 地图 ----
    (road ?h - hex)
    (trail ?h - hex)
    (strongest-hex ?f - formation ?h - hex)
    (nearest-source ?f - formation ?h - hex)
    (within-6 ?h1 - hex ?h2 - hex)
    (within-1 ?h1 - hex ?h2 - hex)
    ; ---- 1-2 向导 ----
    (guide-head ?f - formation ?h - hex)
    (guide-target ?u - unit ?h - hex)
    (guide-layout ?f - formation)
    ; ---- 3-4 迟缓 ----
    (cavalry ?u - unit)
    (scatter-move ?u - unit)
    ; ---- 5-6 奔赴 ----
    (rush-anchor ?f - formation ?h - hex)
    (rush-target ?u - unit ?h - hex)
    (rush-layout ?f - formation)
    ; ---- 卡牌状态 ----
    (scatter-pending ?f - formation)
    (scatter-guide ?f - formation)
    (scatter-slow ?f - formation)
    (scatter-rush ?f - formation)
    (scatter-resolved ?f - formation)
    (road-march ?u - unit)
    ; ---- 派生 ----
    (guide-ready ?f - formation)
    (rush-ready ?f - formation)
  )
  (:functions
    (inf-mp ?c - card)      ; 24.4：卡牌顶部步兵移动力 5
    (cav-mp ?c - card)      ; 24.4：卡牌顶部骑兵移动力 7
    (vp ?c - card)          ; 24.23：胜利点数 +1
    (deck-count ?c - card)  ; 牌堆中的数量 1
    (mode-rank ?c - card)   ; 24.52：模式卡点数 6
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (score ?s - side)
    (scatter-mp ?u - unit)  ; 3-4 分支的单位移动 allowance
  )

  ; ----------------------------------------------------------
  ; 1-2 向导：头格 + 纵队布局合法
  ; ----------------------------------------------------------
  (:derived (guide-ready ?f - formation)
    (and
      (guide-layout ?f)
      ; 头格存在、是某单位的目标、在最强格 6 格内、且是道路/小径格
      (exists (?h0 - hex ?h - hex)
        (and (strongest-hex ?f ?h0)
             (guide-head ?f ?h)
             (within-6 ?h0 ?h)
             (or (road ?h) (trail ?h))
             (exists (?u - unit)
               (and (formation-of ?u ?f) (guide-target ?u ?h)))))
      ; 每个单位都有落位
      (forall (?u - unit)
        (imply (formation-of ?u ?f)
               (exists (?h - hex) (guide-target ?u ?h))))
      ; 不堆叠：不同单位不同格
      (forall (?u1 ?u2 - unit ?h - hex)
        (imply (and (formation-of ?u1 ?f) (formation-of ?u2 ?f)
                    (guide-target ?u1 ?h) (guide-target ?u2 ?h))
               (= ?u1 ?u2)))
      ; 只上道路/小径
      (forall (?u - unit ?h - hex)
        (imply (and (formation-of ?u ?f) (guide-target ?u ?h))
               (or (road ?h) (trail ?h))))))

  ; ----------------------------------------------------------
  ; 5-6 奔赴：锚格在最近补给源 6 格内，目标是锚格 1 格内
  ; ----------------------------------------------------------
  (:derived (rush-ready ?f - formation)
    (and
      (rush-layout ?f)
      (exists (?a - hex ?src - hex)
        (and (rush-anchor ?f ?a)
             (nearest-source ?f ?src)
             (within-6 ?a ?src)
             (or (road ?a) (trail ?a))))
      (forall (?u - unit)
        (imply (formation-of ?u ?f)
               (exists (?h - hex) (rush-target ?u ?h))))
      (forall (?u - unit ?h - hex)
        (imply (and (formation-of ?u ?f) (rush-target ?u ?h))
               (exists (?a - hex)
                 (and (rush-anchor ?f ?a) (within-1 ?a ?h)))))))

  ; ----------------------------------------------------------
  ; 打出卡牌 06：选目标编制，+1 分，开 scatter-pending
  ; ----------------------------------------------------------
  (:action play-mode-card-06
    :parameters (?c - card ?s - side ?t - side ?f - formation)
    :precondition (and
      (mode-card-step)
      (in-hand ?c ?s)
      (card-type ?c mode)
      (not (played ?c))
      (enemy-side ?s ?t)
      (formation-side ?f ?t)
      (not (scatter-pending ?f))
      (not (scatter-resolved ?f))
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
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (scatter-pending ?f)
    )
  )

  ; ----------------------------------------------------------
  ; 掷骰：1-2 / 3-4 / 5-6，各 2/6
  ; ----------------------------------------------------------
  (:action scatter-roll
    :parameters (?f - formation)
    :precondition (scatter-pending ?f)
    :effect (probabilistic
      (/ 2 6) (and (scatter-guide ?f) (not (scatter-pending ?f)))
      (/ 2 6) (and (scatter-slow ?f) (not (scatter-pending ?f)))
      (/ 2 6) (and (scatter-rush ?f) (not (scatter-pending ?f))))
  )

  ; ----------------------------------------------------------
  ; 1-2：按预计算布局重部署为道路行军纵队
  ; ----------------------------------------------------------
  (:action guide-redeploy
    :parameters (?f - formation)
    :precondition (and
      (scatter-guide ?f)
      (guide-ready ?f)
    )
    :effect (and
      (forall (?u - unit ?from - hex ?to - hex)
        (when (and (formation-of ?u ?f) (at ?u ?from)
                   (guide-target ?u ?to) (not (= ?from ?to)))
          (and (not (at ?u ?from)) (at ?u ?to))))
      (forall (?u - unit)
        (when (formation-of ?u ?f)
          (road-march ?u)))
      (scatter-resolved ?f)
      (not (scatter-guide ?f))
    )
  )

  ; ----------------------------------------------------------
  ; 3-4：最强格内 4 点；其余非骑兵 4、骑兵 6
  ; ----------------------------------------------------------
  (:action slow-march
    :parameters (?f - formation ?h - hex)
    :precondition (and
      (scatter-slow ?f)
      (strongest-hex ?f ?h)
    )
    :effect (and
      (forall (?u - unit)
        (when (and (formation-of ?u ?f) (at ?u ?h))
          (and (scatter-move ?u) (assign (scatter-mp ?u) 4))))
      (forall (?u - unit)
        (when (and (formation-of ?u ?f) (not (at ?u ?h)) (not (cavalry ?u)))
          (and (scatter-move ?u) (assign (scatter-mp ?u) 4))))
      (forall (?u - unit)
        (when (and (formation-of ?u ?f) (not (at ?u ?h)) (cavalry ?u))
          (and (scatter-move ?u) (assign (scatter-mp ?u) 6))))
      (scatter-resolved ?f)
      (not (scatter-slow ?f))
    )
  )

  ; ----------------------------------------------------------
  ; 5-6：部署到锚格 1 格范围内
  ; ----------------------------------------------------------
  (:action rush-redeploy
    :parameters (?f - formation)
    :precondition (and
      (scatter-rush ?f)
      (rush-ready ?f)
    )
    :effect (and
      (forall (?u - unit ?from - hex ?to - hex)
        (when (and (formation-of ?u ?f) (at ?u ?from)
                   (rush-target ?u ?to) (not (= ?from ?to)))
          (and (not (at ?u ?from)) (at ?u ?to))))
      (scatter-resolved ?f)
      (not (scatter-rush ?f))
    )
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. 最强格：strongest-hex 由问题文件按编制内单位战斗力预计算。
; 2. 最近补给源：nearest-source 由 17.4/17.5 的补给源与地图预计算；
;    within-6 表示“不穿过禁入地形”的 6 格可达。
; 3. 1-2 的纵队布局：guide-layout 由问题生成器给出（头格、逐格无
;    间隔、每格一单位、只上道路/小径）；guide-ready 只校验与头格/单位
;    相关的一致性，不重算道路链。
; 4. 5-6 的部署：rush-layout 预计算（锚格、1 格内落位）；rush-ready
;    校验锚格在最近补给源 6 格内、各目标在锚格 1 格内。
; 5. 3-4 的移动：本域只给 scatter-mp/scatter-move；实际逐格移动由 7.0
;    的 move 动作消费。最强格内的单位按“4 点步兵移动点数”处理，
;    其余按 4（非骑兵）/6（骑兵）。
; 6. 掷骰后 1-2/3-4/5-6 互斥，各 2/6；最小算例为确定性验证直接置
;    scatter-guide，不跑 scatter-roll。
; ============================================================
