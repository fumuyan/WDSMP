; ============================================================
; 《拿破仑的孤注一掷》战斗表（规则书第 31–32 页）—— PDDL 2.1
;
; 来源：
;   p.31「战斗表说明」：战斗结果表、战斗力比的列移修正、炮击表、
;        冲锋战斗表、近战战斗表的文字说明；
;   p.32「战斗表」：四张表的全部格子。
;
; 编码方式（沿用本工程 12.0 的“表驱动”，表数据不抄进域）：
;   表数据 = 问题文件里的静态谓词
;     (crt 列 骰点 结果)                     12 列 × 6 行 = 72 格
;     (bomb-table 列 行 结果)                 7 列 × 8 行 = 56 格
;     (charge-table 列 行 结果)               4 列 × 6 行 = 24 格
;     (melee 攻方主动值 守方主动值 结果)      7 × 7     = 49 格
;   动作 = 查表 + 执行结果 + 列移/修正；
;   骰子 = 动作参数（真人掷骰；概率展开属 10.0/12.0 的 probabilistic 版）。
;
; 与第 31 页逐条的对应：
;   Ae (De) ...................... apply-result：进攻（防御）方被消灭
;   Ar / Ar2 / Ar3 ............... apply-result：进攻方退 1/2/3 格
;   Ar* / Dr* 转近战 ............. star-converts-to-melee + must-go-to-melee
;   Dr(2/3/4) 城堡中转近战 ...... castle-holds + must-go-to-melee
;   穿过损坏的桥梁进攻 ........... damaged-bridge-attack：
;                                 列移左移两列 + 近战类结果自动 1R
;   Sk 的领军/士气/独处炮兵/突破骑兵
;                                leading / low-morale / lone-artillery /
;                                breakthrough-cavalry（见 melee-* 动作）
;   1R / Ex ...................... apply-result / apply-exchange（细节在 12.1）
;   列移：损坏桥梁/驱逐失败/拿破仑/押上近卫/兵种协同
;                                shift-column-*（每种每次战斗一次）
;   炮击的战斗力修正 ............. gun-strength（已修正并向下取整的整数）
;   炮击的掷骰点数修正 ........... 行号由调用方给：泥泞 -2、侧射/大炮群 +1
;   炮击结果 •/S/Dr/1R/2R ........ resolve-bombard
;   冲锋结果 OR/Ae/Pr/Pr1/Pr2 .... resolve-charge
;   近战 +0/+1/+2 ................ 修正后的主动值直接给 melee-av（骰子属 12.2）
;   近战 3:1 列进攻方 +1 ......... melee-3to1-bonus
;
; 原文未说清、本域采用的读法（理由见同目录 README.md）：
;   1) “穿过损坏的桥梁进攻：左移两列”与“结果自动为 1R”并存。本域：
;      Ar* 不转近战（原文的“例外”），其它会被转成近战的结果
;      （Sk、Dr/Dr*/城堡 Dr）按 1R 执行；非近战结果照常查表，列已左移两列。
;   2) Dr 下第二条“如果穿过损坏的桥梁进攻（见 7.63）。”原文没有谓语；
;      本域按上面的 1R 读法落到 damaged-bridge-attack。
;   3) 冲锋 Pr（无数字）原表未给减损级数；本域按 0 级处理，
;      Pr1/Pr2 记 1/2 级。
;   4) “向下取整”的除法 PDDL 不提供：gun-strength 由调用方算好再查列。
;   5) 近战表只列主动值 1–7；7 以上/1 以下原表没有档位，动作自然不可用。
;   6) 列移方向按“进攻方视角”：拿破仑/押上近卫/兵种协同向右 +1，
;      损坏桥梁/驱逐失败向左 −2。防御方用拿破仑/近卫时方向相反，
;      本域只实现进攻方一侧，见 README 的“未实现”。
; ============================================================
(define (domain napoleon-combat-tables)
  (:requirements
    :typing :negative-preconditions :disjunctive-preconditions
    :existential-preconditions :conditional-effects :numeric-fluents
    :equality :derived-predicates
  )
  (:types
    side hex unit formation - object
    column - object
    gun-column ratio-column charge-column - column
    roll - object
    gun-row die-roll charge-row - roll
    av - object
    result - object
    shift - object
  )
  (:constants
    ; 第 32 页出现的结果代号。• 记作 no-effect，1R/2R 记作 R1/R2，
    ; Ar*/Dr* 里 PDDL 名字不能带 *，记作 ArStar/DrStar。
    no-effect S Dr Dr2 Dr3 Dr4 R1 R2 Ae De Ex Sk
    Ar Ar2 Ar3 ArStar DrStar OR Pr Pr1 Pr2 - result

    ; 列移的种类：每种列移对同一场战斗只允许一次
    sh-damaged-bridge sh-expelled-failure sh-napoleon sh-guard sh-combined-arms - shift
  )
  (:predicates
    ; ---------- 四张表（内容在问题文件） ----------
    (bomb-table ?c - gun-column ?row - gun-row ?res - result)
    (crt ?c - ratio-column ?r - die-roll ?res - result)
    (charge-table ?c - charge-column ?row - charge-row ?res - result)
    (melee ?att - av ?def - av ?res - result)

    ; ---------- 战斗力比各列的顺序（列移 = 在列上走格） ----------
    (left-of ?c ?cl - ratio-column)
    (right-of ?c ?cr - ratio-column)

    ; ---------- 地图、单位 ----------
    (at ?u - unit ?h - hex)
    (adjacent ?h1 ?h2 - hex)
    (side-of ?u - unit ?s - side)
    (enemy ?s1 ?s2 - side)
    (enemy-occupied ?h - hex)
    (empty ?h - hex)
    (los ?h1 ?h2 - hex)
    (stacked-with ?u - unit ?v - unit)
    (infantry ?u - unit)
    (cavalry ?u - unit)
    (artillery ?u - unit)
    (vedette ?u - unit)
    (leader ?u - unit)
    (guard ?u - unit)
    (napoleon ?u - unit)
    (low-morale ?u - unit)
    (in-command ?u - unit)
    (in-supply ?u - unit)
    (lone-artillery ?u - unit)
    (leading ?a - unit ?l - unit)
    (breakthrough-cavalry ?u - unit)
    (fired-this-round ?u - unit)
    (charged ?h - hex)

    ; ---------- 地形、天气（p.31 的转换条件） ----------
    (town ?h - hex)
    (woods ?h - hex)
    (orchard ?h - hex)
    (swamp ?h - hex)
    (castle ?h - hex)
    (fortification ?h - hex)
    (ridge-edge ?h1 ?h2 - hex)
    (bridge-edge ?h1 ?h2 - hex)
    (damaged-bridge-edge ?h1 ?h2 - hex)
    (hot) (rain) (snow) (thunderstorm) (sandstorm) (snowstorm) (mud)

    ; ---------- 战斗流程 ----------
    (engaged ?a - unit ?d - unit)
    (attack-column ?a - unit ?d - unit ?c - ratio-column)
    (crt-column-used ?a - unit ?d - unit ?c - ratio-column)
    (is-three-to-one-column ?c - ratio-column)   ; 3:1 列（近战 +1 用）
    (crt-looked-up ?a - unit ?d - unit)
    (melee-pending ?a - unit ?d - unit)
    (melee-looked-up ?a - unit ?d - unit)
    (melee-morale-applied ?u - unit)
    (melee-lone-artillery-applied ?u - unit)
    (melee-bonus-applied ?a - unit ?d - unit)
    (result-pending ?a - unit ?d - unit ?res - result)
    (result-from-melee ?a - unit ?d - unit)
    (combat-result ?a - unit ?d - unit ?res - result)
    (combat-resolved ?a - unit ?d - unit)
    (retreat-pending ?u - unit)
    (eliminated ?u - unit)
    (exchange-pending ?a - unit ?d - unit)
    (shift-used ?a - unit ?d - unit ?k - shift)
    (expelled-failure)
    (committed ?s - side)

    ; ---------- 炮击 ----------
    (gun-column-for ?u - unit ?c - gun-column)
    (bombarded ?h - hex)
    (bomb-result ?h - hex ?res - result)
    (suppressed ?u - unit)
    (may-retreat ?u - unit)
    (active-check-passed ?u - unit)
    (bomb-converted ?h - hex)

    ; ---------- 冲锋 ----------
    (square ?h - hex)
    (road-cost-doubled ?h - hex)

    ; ---------- 派生谓词的签名 ----------
    ; PDDL 2.2 只要求 (:derived ...) 给出定义；这里同时登记签名，
    ; 方便只从 :predicates 建符号表的解析器（如 pddl 0.6.1）。
    (bad-weather)
    (damaged-bridge-attack ?a - unit ?d - unit)
    (attack-into-rough ?a - unit ?d - unit)
    (attack-over-ridge ?a - unit ?d - unit)
    (star-converts-to-melee ?a - unit ?d - unit)
    (castle-holds ?d - unit)
    (napoleon-stacked ?a - unit)
    (combined-arms ?a - unit)
    (defender-in-protected-terrain ?a - unit ?d - unit)
    (must-go-to-melee ?a - unit ?d - unit ?res - result)
  )
  (:functions
    (strength ?u - unit)        ; 纸面（未修正）战斗力，Ex 用
    (gun-strength ?u - unit)    ; 炮击战斗力（p.31 修正后、向下取整的整数）
    (active-value ?u - unit)    ; 主动值（近战领军单位的基准）
    (melee-av ?u - unit)        ; 近战查表用的主动值（含士气/独处炮兵/3:1 修正）
    (av-value ?v - av)          ; av 对象 → 数值（问题文件里 1..7）
    (gun-column-min ?c - gun-column)  ; 炮击表列左端（含），数据在问题文件
    (gun-column-max ?c - gun-column)  ; 炮击表列右端（含），10+ 用 999 当“无上限”
    (retreat-distance ?u - unit)
    (losses ?u - unit)
  )

  ; ==========================================================
  ; 派生：第 31 页的几种“会变成近战 / 地形保护”的判定
  ; ==========================================================

  ; 雷暴/沙暴/雪暴（Ar*/Dr* 转近战的第一类条件）
  (:derived (bad-weather)
    (or (thunderstorm) (sandstorm) (snowstorm)))

  ; 进攻方与防御方之间的格边是损坏的桥梁（7.63）
  (:derived (damaged-bridge-attack ?a - unit ?d - unit)
    (exists (?ha ?hd - hex)
      (and (at ?a ?ha) (at ?d ?hd) (damaged-bridge-edge ?ha ?hd))))

  ; 攻入沼泽、树林、果园或城镇格（Ar*/Dr* 转近战的第二类条件）
  (:derived (attack-into-rough ?a - unit ?d - unit)
    (exists (?hd - hex)
      (and (at ?d ?hd)
           (or (swamp ?hd) (woods ?hd) (orchard ?hd) (town ?hd)))))

  ; 穿过山脊格边进攻（Ar*/Dr* 转近战的第三类条件）
  (:derived (attack-over-ridge ?a - unit ?d - unit)
    (exists (?ha ?hd - hex)
      (and (at ?a ?ha) (at ?d ?hd) (ridge-edge ?ha ?hd))))

  ; Ar*/Dr* 的“视为近战”条件；损坏桥梁进攻是原文的例外，排除在外
  (:derived (star-converts-to-melee ?a - unit ?d - unit)
    (and (or (bad-weather) (attack-over-ridge ?a ?d) (attack-into-rough ?a ?d))
         (not (damaged-bridge-attack ?a ?d))))

  ; 防御方在城堡中且没有士气低落（Dr/Dr2/Dr3/Dr4 转近战）
  (:derived (castle-holds ?d - unit)
    (exists (?hd - hex)
      (and (at ?d ?hd) (castle ?hd) (not (low-morale ?d)))))

  ; 拿破仑与参战部队堆叠（11.4）
  (:derived (napoleon-stacked ?a - unit)
    (exists (?n - unit)
      (and (napoleon ?n) (stacked-with ?a ?n))))

  ; 兵种协同（11.2）：进攻堆叠里步、炮、骑齐全；
  ; 忽略侦骑、本回合炮击过的炮兵；冲锋被消灭的骑兵仍计入（由 stacked-with
  ; 的建法体现，本域不另建模）。
  (:derived (combined-arms ?a - unit)
    (and
      (exists (?i - unit)
        (and (stacked-with ?a ?i) (infantry ?i)))
      (exists (?g - unit)
        (and (stacked-with ?a ?g) (artillery ?g)
             (not (fired-this-round ?g))))
      (exists (?c - unit)
        (and (stacked-with ?a ?c) (cavalry ?c) (not (vedette ?c))))))

  ; 兵种协同不适用：防御方在城镇/树林/果园/沼泽/工事化阵地、
  ; 或城堡中（除非士气低落）、或进攻方穿过桥梁（跨溪流可以）。
  (:derived (defender-in-protected-terrain ?a - unit ?d - unit)
    (exists (?hd - hex)
      (and (at ?d ?hd)
           (or (town ?hd) (woods ?hd) (orchard ?hd) (swamp ?hd)
               (fortification ?hd)
               (and (castle ?hd) (not (low-morale ?d)))
               (exists (?ha - hex)
                 (and (at ?a ?ha) (bridge-edge ?ha ?hd)))))))

  ; 本次查表结果是否必须转入近战表。
  ; Sk：损坏桥梁时反而自动 1R，所以只有“非损坏桥梁”的 Sk 转近战；
  ; Ar*/Dr*：满足地形/天气条件（损坏桥梁是例外）才转；
  ; Dr(2/3/4)：防御方在城堡且没有士气低落才转；
  ; 已经由近战表产生的结果不再转（否则 castle Dr 会无限循环）。
  (:derived (must-go-to-melee ?a - unit ?d - unit ?res - result)
    (and
      (not (result-from-melee ?a ?d))
      (or
        (and (= ?res Sk) (not (damaged-bridge-attack ?a ?d)))
        (and (= ?res ArStar) (star-converts-to-melee ?a ?d))
        (and (= ?res DrStar)
             (not (damaged-bridge-attack ?a ?d))
             (or (castle-holds ?d) (star-converts-to-melee ?a ?d)))
        (and (or (= ?res Dr) (= ?res Dr2) (= ?res Dr3) (= ?res Dr4))
             (not (damaged-bridge-attack ?a ?d))
             (castle-holds ?d)))))

  ; ==========================================================
  ; 战斗力比的列移修正（p.31）
  ; ==========================================================

  ; 穿过损坏的桥梁：左移两列（7.63）
  (:action shift-column-damaged-bridge
    :parameters (?a ?d - unit ?c ?c1 ?c2 - ratio-column)
    :precondition (and
      (engaged ?a ?d)
      (not (combat-resolved ?a ?d))
      (not (expelled-failure))          ; 驱逐失败时其它列移都不生效
      (not (shift-used ?a ?d sh-damaged-bridge))
      (attack-column ?a ?d ?c)
      (damaged-bridge-attack ?a ?d)
      (left-of ?c ?c1)
      (left-of ?c1 ?c2))
    :effect (and
      (shift-used ?a ?d sh-damaged-bridge)
      (not (attack-column ?a ?d ?c))
      (attack-column ?a ?d ?c2))
  )

  ; 驱逐失败：左移两列，且其它列移修正都不生效（9.22）
  (:action shift-column-expelled-failure
    :parameters (?a ?d - unit ?c ?c1 ?c2 - ratio-column)
    :precondition (and
      (engaged ?a ?d)
      (not (combat-resolved ?a ?d))
      (expelled-failure)
      (not (shift-used ?a ?d sh-expelled-failure))
      (attack-column ?a ?d ?c)
      (left-of ?c ?c1)
      (left-of ?c1 ?c2))
    :effect (and
      (shift-used ?a ?d sh-expelled-failure)
      (not (attack-column ?a ?d ?c))
      (attack-column ?a ?d ?c2))
  )

  ; 拿破仑：与参战部队堆叠时，法军玩家可选向有利方向修正一列（11.4）
  (:action shift-column-napoleon
    :parameters (?a ?d - unit ?c ?c2 - ratio-column)
    :precondition (and
      (engaged ?a ?d)
      (not (combat-resolved ?a ?d))
      (not (expelled-failure))
      (not (shift-used ?a ?d sh-napoleon))
      (attack-column ?a ?d ?c)
      (napoleon-stacked ?a)
      (right-of ?c ?c2))
    :effect (and
      (shift-used ?a ?d sh-napoleon)
      (not (attack-column ?a ?d ?c))
      (attack-column ?a ?d ?c2))
  )

  ; 押上近卫单位（青卫 YG 和骑卫 GC 不算）：每方每局一次，向有利方向一列
  (:action shift-column-guard
    :parameters (?a ?d ?g - unit ?s - side ?c ?c2 - ratio-column)
    :precondition (and
      (engaged ?a ?d)
      (not (combat-resolved ?a ?d))
      (not (expelled-failure))
      (not (shift-used ?a ?d sh-guard))
      (attack-column ?a ?d ?c)
      (guard ?g)
      (stacked-with ?a ?g)
      (side-of ?g ?s)
      (not (committed ?s))
      (right-of ?c ?c2))
    :effect (and
      (shift-used ?a ?d sh-guard)
      (committed ?s)
      (not (attack-column ?a ?d ?c))
      (attack-column ?a ?d ?c2))
  )

  ; 兵种协同：进攻方步、炮、骑齐全 -> 向右一列（11.2）；
  ; 防御方在保护性地形/城堡/过桥时不适用。
  (:action shift-column-combined-arms
    :parameters (?a ?d - unit ?c ?c2 - ratio-column)
    :precondition (and
      (engaged ?a ?d)
      (not (combat-resolved ?a ?d))
      (not (expelled-failure))
      (not (shift-used ?a ?d sh-combined-arms))
      (attack-column ?a ?d ?c)
      (combined-arms ?a)
      (not (defender-in-protected-terrain ?a ?d))
      (right-of ?c ?c2))
    :effect (and
      (shift-used ?a ?d sh-combined-arms)
      (not (attack-column ?a ?d ?c))
      (attack-column ?a ?d ?c2))
  )

  ; ==========================================================
  ; 炮击（p.31 炮击表）
  ; ==========================================================

  ; 按修正后的炮击战斗力选列：10+ / 8-9 / 6-7 / 4-5 / 2-3 / 1 / <1。
  ; 列的两端作为数据写在问题文件里（gun-column-min/max），域里不写死列名。
  ; “向下取整”后炮击战斗力是非负整数，所以 <1 即 0。
  (:action select-gun-column
    :parameters (?u - unit ?c - gun-column)
    :precondition (and
      (artillery ?u)
      (>= (gun-strength ?u) (gun-column-min ?c))
      (<= (gun-strength ?u) (gun-column-max ?c)))
    :effect (and (gun-column-for ?u ?c))
  )

  ; 炮击：查炮击表并落结果。行号由调用方给（泥泞 -2、侧射/大炮群 +1 之后）。
  ; 结果 •/S/Dr/1R/2R 的解释见 p.31「炮击结果说明」。
  (:action resolve-bombard
    :parameters (?u ?d - unit ?h ?ht - hex ?c - gun-column ?row - gun-row ?res - result)
    :precondition (and
      (artillery ?u)
      (at ?u ?h)
      (enemy-occupied ?ht)
      (at ?d ?ht)
      (gun-column-for ?u ?c)
      (not (bombarded ?ht))
      (bomb-table ?c ?row ?res))
    :effect (and
      (bombarded ?ht)
      (bomb-result ?ht ?res)
      ; S：放“被压制”标记，受士气低落影响（21.2）直到下一个战斗步骤结束
      (when (= ?res S) (suppressed ?d))
      ; Dr：防御单位撤退 1 格（通过主动性检定可改为 1R，见下）
      (when (= ?res Dr)
        (and (retreat-pending ?d) (assign (retreat-distance ?d) 1)))
      ; 1R / 2R：目标减损 1 / 2 级兵力（由炮击方选择）；目标堆叠可以撤退 1 格
      (when (= ?res R1)
        (and (increase (losses ?d) 1) (may-retreat ?d)))
      (when (= ?res R2)
        (and (increase (losses ?d) 2) (may-retreat ?d))))
  )

  ; 炮击 Dr“如果通过主动性检定，可以转换为 1R”：检定本身在 13.39，
  ; 本域只消费 active-check-passed；转换后不再撤退、改记 1 级减损。
  (:action convert-bombard-dr-to-r1
    :parameters (?d - unit ?h - hex)
    :precondition (and
      (bomb-result ?h Dr)
      (at ?d ?h)
      (retreat-pending ?d)
      (active-check-passed ?d)
      (not (bomb-converted ?h)))
    :effect (and
      (not (bomb-result ?h Dr))
      (bomb-result ?h R1)
      (not (retreat-pending ?d))
      (increase (losses ?d) 1)
      (may-retreat ?d)
      (bomb-converted ?h))
  )

  ; ==========================================================
  ; 战斗结果表（p.31 战斗结果表 + p.32 12×6 表）
  ; ==========================================================

  ; 查战斗结果表：骰点与列由调用方给（列移已做完）。
  (:action resolve-crt
    :parameters (?a ?d - unit ?c - ratio-column ?r - die-roll ?res - result)
    :precondition (and
      (engaged ?a ?d)
      (not (combat-resolved ?a ?d))
      (not (crt-looked-up ?a ?d))
      (attack-column ?a ?d ?c)
      (crt ?c ?r ?res))
    :effect (and
      (crt-looked-up ?a ?d)
      (crt-column-used ?a ?d ?c)
      (result-pending ?a ?d ?res))
  )

  ; 执行结果：Ae/Ar/Dr/De/Ex/1R 与损坏桥梁的 1R。
  ; “会变成近战”的结果必须先走 convert-result-to-melee。
  (:action apply-result
    :parameters (?a ?d - unit ?res - result)
    :precondition (and
      (result-pending ?a ?d ?res)
      (not (combat-resolved ?a ?d))
      (not (= ?res Ex))
      (not (must-go-to-melee ?a ?d ?res)))
    :effect (and
      (not (result-pending ?a ?d ?res))

      ; ---- 损坏的桥梁：Sk / Dr / Dr2 / Dr3 / Dr4 / Dr* 自动 1R ----
      (when (and
              (or (= ?res Sk) (= ?res Dr) (= ?res Dr2) (= ?res Dr3)
                  (= ?res Dr4) (= ?res DrStar))
              (damaged-bridge-attack ?a ?d))
        (and
          (combat-resolved ?a ?d)
          (combat-result ?a ?d R1)
          (increase (losses ?a) 1)
          (increase (losses ?d) 1)))

      ; ---- Ae / De ----
      (when (= ?res Ae)
        (and (combat-resolved ?a ?d) (combat-result ?a ?d Ae)
             (eliminated ?a)))
      (when (= ?res De)
        (and (combat-resolved ?a ?d) (combat-result ?a ?d De)
             (eliminated ?d)))

      ; ---- Ar / Ar2 / Ar3：所有进攻单位撤退 1/2/3 格 ----
      (when (= ?res Ar)
        (and (combat-resolved ?a ?d) (combat-result ?a ?d Ar)
             (retreat-pending ?a) (assign (retreat-distance ?a) 1)))
      (when (= ?res Ar2)
        (and (combat-resolved ?a ?d) (combat-result ?a ?d Ar2)
             (retreat-pending ?a) (assign (retreat-distance ?a) 2)))
      (when (= ?res Ar3)
        (and (combat-resolved ?a ?d) (combat-result ?a ?d Ar3)
             (retreat-pending ?a) (assign (retreat-distance ?a) 3)))

      ; ---- Ar*：未转近战时按 Ar 执行 ----
      (when (= ?res ArStar)
        (and (combat-resolved ?a ?d) (combat-result ?a ?d Ar)
             (retreat-pending ?a) (assign (retreat-distance ?a) 1)))

      ; ---- Dr / Dr2 / Dr3 / Dr4：所有防御单位撤退 1/2/3/4 格 ----
      ; （城堡/损坏桥梁的转近战已由 must-go-to-melee 引走）
      (when (= ?res Dr)
        (and (combat-resolved ?a ?d) (combat-result ?a ?d Dr)
             (retreat-pending ?d) (assign (retreat-distance ?d) 1)))
      (when (= ?res Dr2)
        (and (combat-resolved ?a ?d) (combat-result ?a ?d Dr2)
             (retreat-pending ?d) (assign (retreat-distance ?d) 2)))
      (when (= ?res Dr3)
        (and (combat-resolved ?a ?d) (combat-result ?a ?d Dr3)
             (retreat-pending ?d) (assign (retreat-distance ?d) 3)))
      (when (= ?res Dr4)
        (and (combat-resolved ?a ?d) (combat-result ?a ?d Dr4)
             (retreat-pending ?d) (assign (retreat-distance ?d) 4)))

      ; ---- Dr*：未转近战时按 Dr 执行 ----
      (when (= ?res DrStar)
        (and (combat-resolved ?a ?d) (combat-result ?a ?d Dr)
             (retreat-pending ?d) (assign (retreat-distance ?d) 1)))

      ; ---- Ex 见 apply-exchange ----

      ; ---- 1R：近战表里出现的 1R，双方各减损 1 个单位 ----
      ; （炮击的 1R 例外在 resolve-bombard）
      (when (= ?res R1)
        (and (combat-resolved ?a ?d) (combat-result ?a ?d R1)
             (increase (losses ?a) 1)
             (increase (losses ?d) 1))))
  )

  ; Ex（交换）：总战斗力较弱的一方所有战斗单位被消灭；较强一方被消灭的
  ; 单位总战斗力至少为弱方纸面总战斗力的 50%。
  ; 这里判方向（纸面 strength 必须由问题文件初始化，否则比较不成立、
  ; 动作不可用）并挂 exchange-pending；50% 的算法、堆叠炮兵计入、
  ; 突破骑兵先消灭属 12.1。
  (:action apply-exchange
    :parameters (?a ?d - unit)
    :precondition (and
      (result-pending ?a ?d Ex)
      (not (combat-resolved ?a ?d))
      (or (>= (strength ?a) (strength ?d))
          (< (strength ?a) (strength ?d))))
    :effect (and
      (not (result-pending ?a ?d Ex))
      (combat-resolved ?a ?d)
      (combat-result ?a ?d Ex)
      (when (>= (strength ?a) (strength ?d)) (eliminated ?d))
      (when (< (strength ?a) (strength ?d)) (eliminated ?a))
      (exchange-pending ?a ?d))
  )

  ; 查表结果转近战：Sk / Ar* / Dr* / 城堡 Dr。
  (:action convert-result-to-melee
    :parameters (?a ?d - unit ?res - result)
    :precondition (and
      (result-pending ?a ?d ?res)
      (must-go-to-melee ?a ?d ?res))
    :effect (and
      (not (result-pending ?a ?d ?res))
      (melee-pending ?a ?d))
  )

  ; ==========================================================
  ; 近战（p.31 近战战斗表）
  ; ==========================================================

  ; 近战：双方领军单位（领军单位由 leading 指定），
  ; 查 (melee 攻方主动值 守方主动值 结果)。
  ; 主动值 1–7 由 av-value 映射；修正后超出 1–7 时无档位、动作不可用。
  (:action resolve-melee
    :parameters (?a ?d ?la ?ld - unit ?aa ?da - av ?res - result)
    :precondition (and
      (melee-pending ?a ?d)
      (not (melee-looked-up ?a ?d))
      (leading ?a ?la)
      (leading ?d ?ld)
      (= (melee-av ?la) (av-value ?aa))
      (= (melee-av ?ld) (av-value ?da))
      (melee ?aa ?da ?res))
    :effect (and
      (not (melee-pending ?a ?d))
      (melee-looked-up ?a ?d)
      (result-from-melee ?a ?d)
      (result-pending ?a ?d ?res))
  )

  ; 近战：士气低落的单位主动值减 1
  (:action melee-morale-penalty
    :parameters (?u - unit)
    :precondition (and
      (low-morale ?u)
      (not (melee-morale-applied ?u))
      (not (melee-lone-artillery-applied ?u))   ; 独处炮兵主动值已定为 1
      (exists (?a ?d - unit)
        (and (melee-pending ?a ?d)
             (or (leading ?a ?u) (leading ?d ?u)))))
    :effect (and
      (decrease (melee-av ?u) 1)
      (melee-morale-applied ?u))
  )

  ; 近战：炮兵独处一格时，主动值无论多少都视为 1
  (:action melee-lone-artillery-av
    :parameters (?u - unit)
    :precondition (and
      (artillery ?u)
      (lone-artillery ?u)
      (not (melee-lone-artillery-applied ?u))
      (exists (?a ?d - unit)
        (and (melee-pending ?a ?d)
             (or (leading ?a ?u) (leading ?d ?u)))))
    :effect (and
      (assign (melee-av ?u) 1)
      (melee-lone-artillery-applied ?u))
  )

  ; 近战：若战斗使用的是战斗结果表的 3:1 列结算，则进攻方 +1
  (:action melee-3to1-bonus
    :parameters (?a ?d ?u - unit ?c - ratio-column)
    :precondition (and
      (melee-pending ?a ?d)
      (leading ?a ?u)
      (crt-column-used ?a ?d ?c)
      (is-three-to-one-column ?c)
      (not (melee-bonus-applied ?a ?d)))
    :effect (and
      (increase (melee-av ?u) 1)
      (melee-bonus-applied ?a ?d))
  )

  ; ==========================================================
  ; 冲锋（p.31 冲锋战斗表）
  ; ==========================================================

  ; 冲锋：查冲锋表并执行 OR/Ae/Pr/Pr1/Pr2。
  ; 泥泞不能冲锋；高于 1:1 视为 1:1、低于 1:4 不能冲锋（14.22 处理）。
  ; 天气 +1 是行修正，行号由调用方给。
  (:action resolve-charge
    :parameters (?u - unit ?h0 ?h1 - hex ?c - charge-column ?row - charge-row ?res - result)
    :precondition (and
      (cavalry ?u)
      (at ?u ?h0)
      (adjacent ?h0 ?h1)
      (enemy-occupied ?h1)
      (not (charged ?h1))
      (not (mud))
      (charge-table ?c ?row ?res))
    :effect (and
      (charged ?h1)
      ; OR：突破，冲锋单位停在目标格
      (when (= ?res OR)
        (and (not (at ?u ?h0)) (at ?u ?h1) (breakthrough-cavalry ?u)))
      ; Ae：冲锋单位被消灭
      (when (= ?res Ae)
        (and (eliminated ?u) (not (at ?u ?h0))))
      ; Pr / Pr1 / Pr2：退回起始格；按结果数字减损 0/1/2 级；
      ; 目标格放方阵标记，目标下一移动阶段道路外移动消耗加倍
      (when (= ?res Pr)
        (and (square ?h1) (road-cost-doubled ?h1)))
      (when (= ?res Pr1)
        (and (increase (losses ?u) 1) (square ?h1) (road-cost-doubled ?h1)))
      (when (= ?res Pr2)
        (and (increase (losses ?u) 2) (square ?h1) (road-cost-doubled ?h1))))
  )
)

; ============================================================
; 接口与边界：
;   10.3 划定战斗：先置 (engaged ?a ?d)；多格战斗/堆叠合并未在本域展开。
;   10.4 步骤 1：按战斗力比选 (attack-column ?a ?d ?c)，再走 shift-column-*。
;   10.4 步骤 2：resolve-crt（骰点 ?r 由真人掷出）→ apply-result /
;     convert-result-to-melee → resolve-melee。
;   10.4 步骤 3：撤退/推进（12.3/12.4）只落 retreat-pending、
;     retreat-distance、square、road-cost-doubled，实际走格在 12.0/7.x。
;   11.1 地形：城镇/树林/果园/沼泽/城堡/山脊/桥梁/损坏桥梁的字段与判定在
;     star-converts-to-melee、castle-holds、defender-in-protected-terrain；
;     战斗力修正折进 strength / gun-strength。
;   11.2 兵种协同：combined-arms（忽略侦骑、本回合炮击过的炮兵；冲锋被
;     消灭的骑兵计入）。
;   11.3 押上近卫：shift-column-guard（每方一次；青卫 YG/骑卫 GC 不算，
;     由 guard 的赋值排除）。
;   11.4 拿破仑：shift-column-napoleon（法军玩家可选）。
;   13.x 炮击：13.35/13.36 的战斗力修正折进 gun-strength；13.37 查
;     bomb-table；13.38 的 1R 例外是“炮击只让目标减损、不波及进攻方”，
;     见 resolve-bombard；13.39 的 Dr→1R 主动性检定用 active-check-passed。
;   14.x 冲锋：14.1/14.22 的资格（未移动、非轻骑兵、目标同时被常规进攻、
;     不能进树林/果园/城镇/城堡、不能上坡/过溪/过桥、道路行军不能冲锋）
;     属 14.x 前置，本域只写“泥泞不能冲锋”与结果执行。
;   12.2 近战：+0/+1/+2 的骰子属 12.2 的概率展开；本域把修正后的主动值
;     作为 melee-av 的输入（另含士气 -1、独处炮兵 =1、3:1 +1）。
;   未实现：多格战斗、堆叠整体进攻、Ex 的 50% 算法、撤退路径与过桥掷骰、
;     战斗后推进、天气对 LOS 的影响；这些分别属 10.33、12.1、12.3、12.4、23.x。
; ============================================================
