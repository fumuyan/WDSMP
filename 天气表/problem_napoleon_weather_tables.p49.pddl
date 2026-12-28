; ============================================================
; 《拿破仑的孤注一掷》第 49 页天气表 —— 数据 + 演示问题
; 由 build_weather_tables.py 生成（python build_weather_tables.py）。
;
; 演示：jun15 的 6PM 掷 d5：5 + (+2) = 7 -> 雷暴。
;   调用（1 步）：determine-weather jun15 d5 t6pm good thunderstorm thunderstorm
;   目标天气 = 雷暴，于是 los-adjacent / bombard-forbidden /
;   charge-plus-1 / arstar-to-melee 都成立。
;
; 持续性示例（不在本目标里）：若当前天气是泥泞，jun15 的 3PM 掷 d4，
;   4 + (+1) = 5 -> 炎热；因为上一次是泥泞，持续性把炎热改为良好。
;
; 天气判定是 1D6 + 回合修正：表里的 7–8 只可能由 +1/+2 得到，
; 修正后点数范围 0（良好）到 8（雷暴）。
; ============================================================
(define (problem napoleon-weather-tables-p49)
  (:domain napoleon-weather-tables)
  (:objects
    jun15 jun16 jun17 jun18 - date
    t3am t6am t9am tnoon t3pm t6pm t9pm - time-of-day
    d1 d2 d3 d4 d5 d6 - die-face
  )
  (:init
    ; ---- 骰面与回合修正（up/down 两项，避免负数） ----
    (= (die-value d1) 1)
    (= (die-value d2) 2)
    (= (die-value d3) 3)
    (= (die-value d4) 4)
    (= (die-value d5) 5)
    (= (die-value d6) 6)
    (= (time-mod-up t3am) 0)
    (= (time-mod-down t3am) 1)
    (= (time-mod-up t6am) 0)
    (= (time-mod-down t6am) 1)
    (= (time-mod-up t9am) 0)
    (= (time-mod-down t9am) 0)
    (= (time-mod-up tnoon) 0)
    (= (time-mod-down tnoon) 0)
    (= (time-mod-up t3pm) 1)
    (= (time-mod-down t3pm) 0)
    (= (time-mod-up t6pm) 2)
    (= (time-mod-down t6pm) 0)
    (= (time-mod-up t9pm) 2)
    (= (time-mod-down t9pm) 0)

    ; ---- 天气判定表（4 日期 × 4 天气的闭区间） ----
    ; 6月15日
    (= (weather-roll-min jun15 good) 1)
    (= (weather-roll-max jun15 good) 3)
    (= (weather-roll-min jun15 hot) 4)
    (= (weather-roll-max jun15 hot) 5)
    (= (weather-roll-min jun15 rain) 6)
    (= (weather-roll-max jun15 rain) 6)
    (= (weather-roll-min jun15 thunderstorm) 7)
    (= (weather-roll-max jun15 thunderstorm) 8)
    ; 6月16日
    (= (weather-roll-min jun16 good) 1)
    (= (weather-roll-max jun16 good) 3)
    (= (weather-roll-min jun16 hot) 4)
    (= (weather-roll-max jun16 hot) 5)
    (= (weather-roll-min jun16 rain) 6)
    (= (weather-roll-max jun16 rain) 6)
    (= (weather-roll-min jun16 thunderstorm) 7)
    (= (weather-roll-max jun16 thunderstorm) 8)
    ; 6月17日
    (= (weather-roll-min jun17 good) 1)
    (= (weather-roll-max jun17 good) 3)
    (= (weather-roll-min jun17 hot) 4)
    (= (weather-roll-max jun17 hot) 5)
    (= (weather-roll-min jun17 rain) 6)
    (= (weather-roll-max jun17 rain) 6)
    (= (weather-roll-min jun17 thunderstorm) 7)
    (= (weather-roll-max jun17 thunderstorm) 8)
    ; 6月18日
    (= (weather-roll-min jun18 good) 1)
    (= (weather-roll-max jun18 good) 4)
    (= (weather-roll-min jun18 hot) 5)
    (= (weather-roll-max jun18 hot) 6)
    (= (weather-roll-min jun18 rain) 7)
    (= (weather-roll-max jun18 rain) 7)
    (= (weather-roll-min jun18 thunderstorm) 8)
    (= (weather-roll-max jun18 thunderstorm) 8)

    ; ---- 历史天气表（4 日期 × 6 回合） ----
    ; 6月15日
    (historical-weather jun15 t6am good)
    (historical-weather jun15 t9am good)
    (historical-weather jun15 tnoon hot)
    (historical-weather jun15 t3pm hot)
    (historical-weather jun15 t6pm rain)
    (historical-weather jun15 t9pm thunderstorm)
    ; 6月16日
    (historical-weather jun16 t6am good)
    (historical-weather jun16 t9am good)
    (historical-weather jun16 tnoon hot)
    (historical-weather jun16 t3pm hot)
    (historical-weather jun16 t6pm rain)
    (historical-weather jun16 t9pm thunderstorm)
    ; 6月17日
    (historical-weather jun17 t6am good)
    (historical-weather jun17 t9am good)
    (historical-weather jun17 tnoon hot)
    (historical-weather jun17 t3pm thunderstorm)
    (historical-weather jun17 t6pm rain)
    (historical-weather jun17 t9pm mud)
    ; 6月18日
    (historical-weather jun18 t6am mud)
    (historical-weather jun18 t9am mud)
    (historical-weather jun18 tnoon good)
    (historical-weather jun18 t3pm good)
    (historical-weather jun18 t6pm good)
    (historical-weather jun18 t9pm good)

    ; ---- 天气影响表：布尔效果 ----
    (weather-effect rain los-adj)
    (weather-effect rain bombard-forbidden)
    (weather-effect thunderstorm los-adj)
    (weather-effect thunderstorm bombard-forbidden)
    (weather-effect thunderstorm charge-plus-1)
    (weather-effect thunderstorm arstar-to-melee)
    (weather-effect mud charge-forbidden)
    (weather-effect night los-adj)
    (weather-effect night bombard-forbidden)
    (weather-effect night charge-forbidden)
    (weather-effect hot charge-plus-1)

    ; ---- 天气影响表：数值修正 ----
    (= (bombard-penalty good) 0)
    (= (artillery-factor good) 1)
    (= (infantry-factor good) 1)
    (= (move-factor good) 1)
    (= (bombard-penalty rain) 0)
    (= (artillery-factor rain) 0.75)
    (= (infantry-factor rain) 1)
    (= (move-factor rain) 1)
    (= (bombard-penalty thunderstorm) 0)
    (= (artillery-factor thunderstorm) 0.75)
    (= (infantry-factor thunderstorm) 0.5)
    (= (move-factor thunderstorm) 2)
    (= (bombard-penalty mud) 2)
    (= (artillery-factor mud) 0.5)
    (= (infantry-factor mud) 1)
    (= (move-factor mud) 2)
    (= (bombard-penalty night) 0)
    (= (artillery-factor night) 1)
    (= (infantry-factor night) 1)
    (= (move-factor night) 1)
    (= (bombard-penalty hot) 1)
    (= (artillery-factor hot) 0.75)
    (= (infantry-factor hot) 1)
    (= (move-factor hot) 1)

    ; ---- 演示起点：前一天良好 ----
    (weather good)
  )
  (:goal (and
    (weather thunderstorm)
    (rolled-mode)
    (los-adjacent)
    (bombard-forbidden)
    (charge-plus-1)
    (arstar-to-melee)
  ))
)
