; ============================================================
; 《拿破仑的孤注一掷》第 49 页「天气表」—— PDDL 2.1（表驱动）
;
; 第 49 页有三张表：
;   1) 天气判定：按日期（6/15、6/16、6/17、6/18）查掷骰点数；
;      再按回合（3AM/6AM -1、3PM +1、6PM/9PM +2）修正；
;      修正后的结果为 0 = 良好；良好/炎热还有“持续性”转换。
;   2) 历史天气：6/15–16、6/17、6/18 在 6AM/9AM/Noon/3PM/6PM/9PM
;      的固定天气，用来替代掷骰。
;   3) 天气影响：下雨/雷暴/泥泞/夜晚/炎热 对视线、炮击、浮桥、
;      工事、冲锋、河流湖泊、战斗力、移动、Ar*/Dr* 的影响。
;
; 骰型：第 49 页只写“掷骰点数”，范围 1–8，但 7–8 只有 +1/+2 修正才够得到；
; 按 1D6 + 时间修正（0–8）处理。这样“修正后的结果为零 = 良好”也正好补齐
; 表里没有的 0 档。
;
; 表数据在问题文件：
;   (= (weather-roll-min 日期 天气) n) / (= (weather-roll-max ...) n)
;   (= (die-value 骰面) n) / (= (time-mod-up 回合) n) / (= (time-mod-down 回合) n)
;   (historical-weather 日期 回合 天气)
;   (weather-effect 天气 效果)
;   (= (bombard-penalty 天气) n) / (= (artillery-factor 天气) x)
;   (= (infantry-factor 天气) x) / (= (move-factor 天气) x)
;
; 与 23.0（domain/chapter/23-weather.pddl）的关系：
;   沿用 weather / weather-effect / los-adj / bombard-forbidden /
;   charge-plus-1 / arstar-to-melee / river-frozen / artillery-factor /
;   infantry-factor / move-factor 这套词汇；
;   23.0 的 bombard-mod 是负数，这里改成同幅度的正数 bombard-penalty
;   （应用时从掷骰点数里减去），因为 PDDL 的数值字面量不带负号；
;   新增 charge-forbidden（p.49 泥泞、夜晚禁止冲锋）与日期/回合/历史天气。
;   23.0 是天气规则的域；本目录是 p.49 表的数据与查表动作。
;
; 不建模的：
;   - 天气与地形的修正不累计、取较差者（规则文字，接口给 11.1/23.0）；
;   - 雷暴只持续 1 小时、之后 2 回合为下雨+泥泞（23.16 的持续掷骰）；
;   - 夜晚本身（23.14）：把 (weather night) 作为当前天气置入即可；
;   - 浮桥/工事/河流湖泊在 p.49 的五种天气里都是空单元格，只保留效果常量
;     与派生谓词，没有事实。
; ============================================================
(define (domain napoleon-weather-tables)
  (:requirements
    :typing :negative-preconditions :disjunctive-preconditions
    :existential-preconditions :conditional-effects :numeric-fluents
    :equality :derived-predicates
  )
  (:types
    date die-face time-of-day weather-kind effect-kind - object
  )
  (:constants
    ; p.49 出现/需要的天气。夜晚是 23.14 的夜间状态，不是掷骰结果。
    good hot rain thunderstorm mud night - weather-kind

    ; 天气影响表的列（p.49 只用到前七个；后三个保留给 23.0）
    los-adj bombard-forbidden charge-forbidden charge-plus-1
    arstar-to-melee pontoon-forbidden fortification-forbidden river-frozen
    - effect-kind
  )
  (:predicates
    ; 当前天气（每回合只有一个；由 determine-weather 或历史天气设置）
    (weather ?w - weather-kind)

    ; p.49 天气影响表：天气 → 效果
    (weather-effect ?w - weather-kind ?e - effect-kind)

    ; p.49 历史天气表
    (historical-weather ?d - date ?t - time-of-day ?w - weather-kind)

    ; 掷骰判定用的表：日期 × 天气 → 修正后点数的闭区间
    (weather-roll-min ?d - date ?w - weather-kind)
    (weather-roll-max ?d - date ?w - weather-kind)

    ; 本局采用掷骰天气还是历史天气
    (rolled-mode)
    (historical-mode)

    ; 派生谓词的签名（PDDL 2.2 允许只写在 :derived；这里同时登记，
    ; 方便只从 :predicates 建符号表的解析器）
    (weather-rolls-to ?d - date ?die - die-face ?t - time-of-day ?w - weather-kind)
    (weather-follows ?prev - weather-kind ?rolled - weather-kind ?actual - weather-kind)
    (los-adjacent)
    (bombard-forbidden)
    (pontoon-forbidden)
    (fortification-forbidden)
    (charge-forbidden)
    (charge-plus-1)
    (river-frozen)
    (arstar-to-melee)
  )
  (:functions
    (die-value ?d - die-face)                   ; 1..6
    (time-mod-up ?t - time-of-day)              ; 回合修正的上调量 0..2
    (time-mod-down ?t - time-of-day)            ; 回合修正的下调量 0..1
    (weather-roll-min ?d - date ?w - weather-kind)
    (weather-roll-max ?d - date ?w - weather-kind)
    (bombard-penalty ?w - weather-kind)         ; 炮击点数惩罚幅度：泥泞 2、炎热 1
    (artillery-factor ?w - weather-kind)        ; 炮兵战斗力系数（向下取整）
    (infantry-factor ?w - weather-kind)         ; 步兵战斗力系数（向下取整）
    (move-factor ?w - weather-kind)             ; 车辆/炮兵移动消耗系数
  )

  ; ==========================================================
  ; 天气判定：日期 + 骰面 + 回合修正 -> 表里的天气
  ; ==========================================================

  ; 修正后点数 = die-value + time-mod-up - time-mod-down；0 视为良好；
  ; 其余查 4 个闭区间（把 down 移到区间两边，避免 PDDL 里出现负数）。
  (:derived (weather-rolls-to ?d - date ?die - die-face ?t - time-of-day ?w - weather-kind)
    (or
      (and (= ?w good)
           (= (+ (die-value ?die) (time-mod-up ?t))
              (time-mod-down ?t)))
      (and (>= (+ (die-value ?die) (time-mod-up ?t))
               (+ (weather-roll-min ?d ?w) (time-mod-down ?t)))
           (<= (+ (die-value ?die) (time-mod-up ?t))
               (+ (weather-roll-max ?d ?w) (time-mod-down ?t))))))

  ; 持续性（表里“良好/炎热”两行的附注）：
  ;   上一次是 下雨/雷暴/泥泞 时，本次良好 -> 泥泞；本次炎热 -> 良好；
  ;   其它情况保持本次掷出的天气。
  (:derived (weather-follows ?prev - weather-kind ?rolled - weather-kind ?actual - weather-kind)
    (or
      (and (or (= ?prev rain) (= ?prev thunderstorm) (= ?prev mud))
           (= ?rolled good)
           (= ?actual mud))
      (and (or (= ?prev rain) (= ?prev thunderstorm) (= ?prev mud))
           (= ?rolled hot)
           (= ?actual good))
      (and (not (and (or (= ?prev rain) (= ?prev thunderstorm) (= ?prev mud))
                     (or (= ?rolled good) (= ?rolled hot))))
           (= ?actual ?rolled))))

  ; ==========================================================
  ; 天气影响：p.49 表 -> 布尔效果（派生）
  ; ==========================================================
  (:derived (los-adjacent)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w los-adj))))
  (:derived (bombard-forbidden)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w bombard-forbidden))))
  (:derived (pontoon-forbidden)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w pontoon-forbidden))))
  (:derived (fortification-forbidden)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w fortification-forbidden))))
  (:derived (charge-forbidden)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w charge-forbidden))))
  (:derived (charge-plus-1)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w charge-plus-1))))
  (:derived (river-frozen)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w river-frozen))))
  (:derived (arstar-to-melee)
    (exists (?w - weather-kind)
      (and (weather ?w) (weather-effect ?w arstar-to-melee))))

  ; ==========================================================
  ; 动作：设置天气（掷骰 / 历史）
  ; ==========================================================

  ; 掷骰判定：给出日期、骰面、回合；?prev 是当前天气（也当“上一次”），
  ; ?rolled 是查表得到的天气，?actual 是持续性转换后的天气。
  (:action determine-weather
    :parameters (?d - date ?die - die-face ?t - time-of-day
                 ?prev ?rolled ?actual - weather-kind)
    :precondition (and
      (weather ?prev)
      (not (historical-mode))
      (weather-rolls-to ?d ?die ?t ?rolled)
      (weather-follows ?prev ?rolled ?actual))
    :effect (and
      ; prev 与 actual 可能相同（泥泞 -> 泥泞），同真同删会互相抵消，
      ; 所以只在不同时删旧值。
      (when (not (= ?prev ?actual)) (not (weather ?prev)))
      (weather ?actual)
      (rolled-mode))
  )

  ; 历史天气：直接取历史表里该日期/回合的天气。
  (:action set-historical-weather
    :parameters (?d - date ?t - time-of-day
                 ?prev ?actual - weather-kind)
    :precondition (and
      (weather ?prev)
      (not (rolled-mode))
      (historical-weather ?d ?t ?actual))
    :effect (and
      (when (not (= ?prev ?actual)) (not (weather ?prev)))
      (weather ?actual)
      (historical-mode))
  )
)

; ============================================================
; 接口与边界：
;   23.0 天气域：本域提供当前天气、天气效果和修正系数；23.0 的
;     天气持续掷骰/雷暴持续/夜晚仍在 23.0。
;   11.1 地形：天气与地形的影响不累计，取较差者（p.49 下方文字）；
;     战斗修正取 min(天气系数, 地形系数)，本域只给天气一侧。
;   13.x 炮击：bombard-penalty 是炮击点数的惩罚幅度（泥泞 2、炎热 1），
;     应用时从掷骰点数里减去；禁止炮击用 bombard-forbidden。注意 p.31
;     的炮击战斗力修正（三格距离、城镇/沼泽、天气 ×0.75）是另一条线，
;     别与本表的“战斗力下降”混用。
;   14.x 冲锋：charge-plus-1 / charge-forbidden 是冲锋掷骰的修正/禁止。
;   12.1 战斗结果：arstar-to-melee 表示 Ar*/Dr* 按 Sk 结算。
;   战斗力下降只作用于相邻格的进攻/防御（p.49 说明），炮兵的系数在
;     artillery-factor、步兵在 infantry-factor；调用方只在相邻战斗里用。
; ============================================================
