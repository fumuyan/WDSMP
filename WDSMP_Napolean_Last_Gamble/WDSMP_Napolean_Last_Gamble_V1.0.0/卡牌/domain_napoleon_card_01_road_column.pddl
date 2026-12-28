; ============================================================
; 《拿破仑的孤注一掷》卡牌 01「道路纵队」—— PDDL 2.2
;
; 卡面（模式卡牌 4/6，+1 分数，牌堆 ①）：
;   选择一支己方部队。该部队必须重新部署为道路行军纵队，不能堆叠，
;   每个单位间隔一格（见 7.5）。
;   将其转移到距离最近的道路或小径，尽可能接近其初始格。根据需要
;   尽可能多的不同道路和/或小径格以在地图上容纳整支部队。
;   侦骑可以部署在距离道路纵队最多五格远的位置。
;
; 规则接口：
;   7.5/7.51  道路行军；7.52 花费；7.53 不堆叠、不能与己方道路行军
;             单位道路相邻（“间隔一格”的规则依据）；7.57 侦骑与将领
;             无需道路行军标记。
;   24.31/24.52 第一回合模式卡按点数升序打出；24.4 卡牌移动力；
;   24.23 胜利点数。
;
; 建模约定：
;   - 卡牌、部队、地图是数据。纵队布局由问题生成器按 7.5 预计算：
;     (column-hex ?f ?h)    部队占据的纵队格（隔一格取一格）；
;     (column-assign ?u ?h) 单位到格的指派；
;     (vedette-zone ?f ?h)  距纵队 ≤5 格的侦骑可用格。
;   - force-of 与基础域的 force-of 派生同义（术语表 p28 / 20.1）：编制或
;     堆叠的成员，排除脱离指挥的单位。本域自包含，成员关系仍由问题数据给出；
;     定义见 测试项目_孤注一掷/PDDL/术语表.md 与基础域 6.2 段。
;   - 硬约束集中在 (:derived (column-ready ?f))：单格单单位、只上道路/
;     小径、纵队格互不相邻、侦骑 ≤5 格、落位上无部队外单位。
;   - “最近的道路/小径”“尽可能接近初始格”“车辆居中、步兵分列前后”
;     是软约束/布局偏好，不在域内写死；见文末 Ω。
; ============================================================
(define (domain napoleon-card-01-road-column)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :disjunctive-preconditions :existential-preconditions
    :universal-preconditions :conditional-effects :equality
    :derived-predicates
  )
  (:types
    side card card-type force unit hex - object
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
    ; ---- 部队编成 ----
    (force-side ?f - force ?s - side)
    (force-of ?u - unit ?f - force)
    (vedette ?u - unit)
    ; ---- 地图与 7.5 布局 ----
    (at ?u - unit ?h - hex)
    (road ?h - hex)
    (trail ?h - hex)
    (adjacent ?h1 ?h2 - hex)
    (column-hex ?f - force ?h - hex)
    (column-assign ?u - unit ?h - hex)
    (vedette-zone ?f - force ?h - hex)
    ; ---- 效果标记 ----
    (column ?f - force)
    (road-march ?u - unit)
    (redeployed ?u - unit)
    ; ---- 派生 ----
    (column-ready ?f - force)
  )
  (:functions
    (inf-mp ?c - card)      ; 24.4：卡牌顶部步兵移动力 4
    (cav-mp ?c - card)      ; 24.4：卡牌顶部骑兵移动力 6
    (vp ?c - card)          ; 24.23：胜利点数 +1
    (deck-count ?c - card)  ; 牌堆中的数量 1
    (mode-rank ?c - card)   ; 24.52：模式卡点数 1
    (side-inf-mp ?s - side)
    (side-cav-mp ?s - side)
    (score ?s - side)
  )

  ; ----------------------------------------------------------
  ; 纵队布局合法性（7.5 / 7.53 + 卡面“不能堆叠、间隔一格”）
  ; ----------------------------------------------------------
  (:derived (column-ready ?f - force)
    (and
      ; 部队非空，且整支部队都在地图上
      (exists (?u - unit) (force-of ?u ?f))
      (forall (?u - unit)
        (imply (force-of ?u ?f)
               (exists (?h - hex) (at ?u ?h))))
      ; 每个单位恰好一个落位
      (forall (?u - unit)
        (imply (force-of ?u ?f)
               (exists (?h - hex) (column-assign ?u ?h))))
      (forall (?u - unit ?h1 ?h2 - hex)
        (imply (and (force-of ?u ?f)
                    (column-assign ?u ?h1) (column-assign ?u ?h2))
               (= ?h1 ?h2)))
      ; 不堆叠：不同单位不同格
      (forall (?u1 ?u2 - unit ?h - hex)
        (imply (and (force-of ?u1 ?f) (force-of ?u2 ?f)
                    (column-assign ?u1 ?h) (column-assign ?u2 ?h))
               (= ?u1 ?u2)))
      ; 非侦骑落在纵队格
      (forall (?u - unit ?h - hex)
        (imply (and (force-of ?u ?f) (not (vedette ?u))
                    (column-assign ?u ?h))
               (column-hex ?f ?h)))
      ; 纵队格必须是道路/小径格（含侦骑占用的纵队格）
      (forall (?h - hex)
        (imply (column-hex ?f ?h)
               (or (road ?h) (trail ?h))))
      ; 每个纵队格恰好一个单位
      (forall (?h - hex)
        (imply (column-hex ?f ?h)
               (exists (?u - unit)
                 (and (force-of ?u ?f) (column-assign ?u ?h)))))
      ; 7.53：纵队格互不相邻 = 每个单位间隔一格
      (forall (?h1 ?h2 - hex)
        (imply (and (column-hex ?f ?h1) (column-hex ?f ?h2)
                    (not (= ?h1 ?h2)))
               (not (adjacent ?h1 ?h2))))
      ; 侦骑：纵队格，或距纵队 ≤5 格
      (forall (?u - unit ?h - hex)
        (imply (and (force-of ?u ?f) (vedette ?u)
                    (column-assign ?u ?h))
               (or (column-hex ?f ?h) (vedette-zone ?f ?h))))
      ; 落位上不能有部队之外的单位（否则重部署后堆叠）
      (not (exists (?h - hex ?u ?o - unit)
             (and (column-assign ?u ?h)
                  (at ?o ?h)
                  (not (force-of ?o ?f))))))
  )

  ; ----------------------------------------------------------
  ; 打出「道路纵队」：整支部队一次性重部署
  ; ----------------------------------------------------------
  (:action play-mode-card-01
    :parameters (?c - card ?s - side ?f - force)
    :precondition (and
      (mode-card-step)
      (in-hand ?c ?s)
      (card-type ?c mode)
      (not (played ?c))
      (force-side ?f ?s)
      (column-ready ?f)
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
      ; 24.4 / 24.53：本卡移动力生效；后打的模式卡覆盖，最后一张即
      ; 第一回合移动力
      (assign (side-inf-mp ?s) (inf-mp ?c))
      (assign (side-cav-mp ?s) (cav-mp ?c))
      (column ?f)
      ; 一次性重部署：旧格 -> 纵队/侦骑格（原地不动者只记 redeployed）
      (forall (?u - unit ?from - hex ?to - hex)
        (when (and (force-of ?u ?f) (at ?u ?from)
                   (column-assign ?u ?to)
                   (not (= ?from ?to)))
          (and (not (at ?u ?from)) (at ?u ?to))))
      (forall (?u - unit)
        (when (force-of ?u ?f)
          (redeployed ?u)))
      ; 7.51：纵队内非侦骑进入道路行军状态；侦骑无需标记（7.57）
      (forall (?u - unit)
        (when (and (force-of ?u ?f) (not (vedette ?u)))
          (road-march ?u)))
    )
  )
)

; ============================================================
; Ω：本域不写成动作的辅助机制
;
; 1. 最近道路/小径的选取（卡面“距离最近的道路或小径”）：问题生成器
;    对每支候选部队计算其初始格到全部道路/小径格的最近距离，取最近
;    的一段；这是字典序偏好，不是硬前置。
; 2. “尽可能接近其初始格”与 7.5 的“车辆居中、步兵分列前后”：在
;    column-assign / column-hex 的枚举中按总位移最小、保持原先后
;    顺序、车辆不放在两端来筛选；属 PDDL3 preference 或问题生成器
;    的优化目标。
; 3. “根据需要尽可能多的不同道路和/或小径格”：纵队跨度取正好
;    2|F|-1 个连续道路/小径格（n 个占用格 + n-1 个空格），column-hex
;    只记占用格，column-assign 为单位到占用格的双射；域内只校验
;    占用格互不相邻，不数总长度。
; 4. 侦骑“可以”离开纵队 ≤5 格：由问题数据决定是否给侦骑一个
;    vedette-zone 落位；若玩家选择留在纵队，则给 column-hex 落位。
;    域内只校验落位在纵队格或 ≤5 格内。
; 5. 24.31 未使用的模式卡移出游戏、24.23 弃牌与每日胜利点结算，
;    属卡牌域的记账动作，不在本卡域重复。
; ============================================================
