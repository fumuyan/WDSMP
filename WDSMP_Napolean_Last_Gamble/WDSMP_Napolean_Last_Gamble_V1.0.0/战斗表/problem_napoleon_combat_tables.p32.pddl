; ============================================================
; 《拿破仑的孤注一掷》第 32 页战斗表 —— 数据 + 演示问题
; 由 build_tables.py 生成（python build_tables.py），不要手改。
;
; 四张表：战斗结果表 12×6、炮击表 7×8、冲锋战斗表 4×6、
; 近战战斗表 7×7，共 201 格；每格一条静态谓词，详见 README.md。
;
; 演示：
;   inf1 在 h0 进攻 h1 的 def1：2:1 列、骰 1 -> Dr2（防御方退 2 格）；
;   art1 在 h0 炮击 h2 的 def2：炮击战斗力 10 -> 10+ 列、行 4 -> 1R
;   （目标减损 1 级）。
;
; 一条 4 步解（人工核对用）：
;   resolve-crt(inf1 def1 col-2-1 die1 Dr2)
;   apply-result(inf1 def1 Dr2)
;   select-gun-column(art1 gun-10p)
;   resolve-bombard(art1 h0 def2 h2 gun-10p grow-4 R1)
; ============================================================
(define (problem napoleon-combat-tables-demo)
  (:domain napoleon-combat-tables)
  (:objects
    french allies - side
    h0 h1 h2 - hex
    inf1 art1 def1 def2 - unit

    ; 战斗结果表 12 列（战斗力比 = 进攻方:防御方，从左到右）
    ;   1:5+ 1:4 1:3 1:2 1:1.5 1:1 1.5:1 2:1 3:1 4:1 5:1 6+:1
    col-1-5p col-1-4 col-1-3 col-1-2 col-1-1p5 col-1-1
    col-1p5-1 col-2-1 col-3-1 col-4-1 col-5-1 col-6p-1 - ratio-column

    ; 战斗结果表的骰点
    die1 die2 die3 die4 die5 die6 - die-roll

    ; 炮击表 7 列（炮击战斗力）：10+ 8-9 6-7 4-5 2-3 1 <1
    gun-10p gun-8-9 gun-6-7 gun-4-5 gun-2-3 gun-1 gun-lt1 - gun-column

    ; 炮击表 8 行（掷骰点数；-1,0 与 7+ 各占一行）
    grow-le0 grow-1 grow-2 grow-3 grow-4 grow-5 grow-6 grow-7p - gun-row

    ; 冲锋战斗表 4 列（战斗力比）：1+:1 1:2 1:3 1:4
    chg-1p1 chg-1-2 chg-1-3 chg-1-4 - charge-column

    ; 冲锋战斗表 6 行（掷骰点数；6,7 合并一行）
    crow-1 crow-2 crow-3 crow-4 crow-5 crow-6p - charge-row

    ; 近战战斗表 7 × 7 的主动值（1..7）
    av1 av2 av3 av4 av5 av6 av7 - av
  )
  (:init
    ; ---- 战斗力比的列顺序：列移 = 在列上走格 ----
    (right-of col-1-5p col-1-4)
    (right-of col-1-4 col-1-3)
    (right-of col-1-3 col-1-2)
    (right-of col-1-2 col-1-1p5)
    (right-of col-1-1p5 col-1-1)
    (right-of col-1-1 col-1p5-1)
    (right-of col-1p5-1 col-2-1)
    (right-of col-2-1 col-3-1)
    (right-of col-3-1 col-4-1)
    (right-of col-4-1 col-5-1)
    (right-of col-5-1 col-6p-1)
    (left-of col-1-4 col-1-5p)
    (left-of col-1-3 col-1-4)
    (left-of col-1-2 col-1-3)
    (left-of col-1-1p5 col-1-2)
    (left-of col-1-1 col-1-1p5)
    (left-of col-1p5-1 col-1-1)
    (left-of col-2-1 col-1p5-1)
    (left-of col-3-1 col-2-1)
    (left-of col-4-1 col-3-1)
    (left-of col-5-1 col-4-1)
    (left-of col-6p-1 col-5-1)
    ; 3:1 列：近战查表时进攻方 +1（p.31 近战“修正”）
    (is-three-to-one-column col-3-1)

    ; ---- 炮击表列的两端（含；10+ 的上限 999 = 无上限） ----
    (= (gun-column-min gun-10p) 10)
    (= (gun-column-max gun-10p) 999)
    (= (gun-column-min gun-8-9) 8)
    (= (gun-column-max gun-8-9) 9)
    (= (gun-column-min gun-6-7) 6)
    (= (gun-column-max gun-6-7) 7)
    (= (gun-column-min gun-4-5) 4)
    (= (gun-column-max gun-4-5) 5)
    (= (gun-column-min gun-2-3) 2)
    (= (gun-column-max gun-2-3) 3)
    (= (gun-column-min gun-1) 1)
    (= (gun-column-max gun-1) 1)
    (= (gun-column-min gun-lt1) 0)
    (= (gun-column-max gun-lt1) 0)

    ; ---- 近战表的主动值对象 → 数值 ----
    (= (av-value av1) 1)
    (= (av-value av2) 2)
    (= (av-value av3) 3)
    (= (av-value av4) 4)
    (= (av-value av5) 5)
    (= (av-value av6) 6)
    (= (av-value av7) 7)

    ; ---- 战斗结果表（12 列 × 6 行 = 72 格） ----
    ; 列 1:5+
    (crt col-1-5p die1 Ar)
    (crt col-1-5p die2 Ar2)
    (crt col-1-5p die3 Ae)
    (crt col-1-5p die4 Ae)
    (crt col-1-5p die5 Ae)
    (crt col-1-5p die6 Ae)
    ; 列 1:4
    (crt col-1-4 die1 Ar)
    (crt col-1-4 die2 Ar)
    (crt col-1-4 die3 Ar2)
    (crt col-1-4 die4 Ar3)
    (crt col-1-4 die5 Ae)
    (crt col-1-4 die6 Ae)
    ; 列 1:3
    (crt col-1-3 die1 Dr)
    (crt col-1-3 die2 Ar)
    (crt col-1-3 die3 Ar)
    (crt col-1-3 die4 Ar2)
    (crt col-1-3 die5 Ar3)
    (crt col-1-3 die6 Ae)
    ; 列 1:2
    (crt col-1-2 die1 Dr)
    (crt col-1-2 die2 DrStar)
    (crt col-1-2 die3 Sk)
    (crt col-1-2 die4 ArStar)
    (crt col-1-2 die5 Ar2)
    (crt col-1-2 die6 Ar3)
    ; 列 1:1.5
    (crt col-1-1p5 die1 Dr)
    (crt col-1-1p5 die2 DrStar)
    (crt col-1-1p5 die3 Sk)
    (crt col-1-1p5 die4 ArStar)
    (crt col-1-1p5 die5 Ar)
    (crt col-1-1p5 die6 Ar2)
    ; 列 1:1
    (crt col-1-1 die1 Dr2)
    (crt col-1-1 die2 Dr)
    (crt col-1-1 die3 DrStar)
    (crt col-1-1 die4 Sk)
    (crt col-1-1 die5 ArStar)
    (crt col-1-1 die6 Ar2)
    ; 列 1.5:1
    (crt col-1p5-1 die1 Dr2)
    (crt col-1p5-1 die2 Dr)
    (crt col-1p5-1 die3 Dr)
    (crt col-1p5-1 die4 DrStar)
    (crt col-1p5-1 die5 Sk)
    (crt col-1p5-1 die6 ArStar)
    ; 列 2:1
    (crt col-2-1 die1 Dr2)
    (crt col-2-1 die2 Dr2)
    (crt col-2-1 die3 Dr)
    (crt col-2-1 die4 Dr)
    (crt col-2-1 die5 Sk)
    (crt col-2-1 die6 ArStar)
    ; 列 3:1
    (crt col-3-1 die1 Dr3)
    (crt col-3-1 die2 Dr2)
    (crt col-3-1 die3 Dr2)
    (crt col-3-1 die4 Dr)
    (crt col-3-1 die5 Dr)
    (crt col-3-1 die6 Sk)
    ; 列 4:1
    (crt col-4-1 die1 De)
    (crt col-4-1 die2 Dr4)
    (crt col-4-1 die3 Dr3)
    (crt col-4-1 die4 Dr2)
    (crt col-4-1 die5 Dr)
    (crt col-4-1 die6 Ex)
    ; 列 5:1
    (crt col-5-1 die1 De)
    (crt col-5-1 die2 De)
    (crt col-5-1 die3 Dr3)
    (crt col-5-1 die4 Dr2)
    (crt col-5-1 die5 Ex)
    (crt col-5-1 die6 Ex)
    ; 列 6+:1
    (crt col-6p-1 die1 De)
    (crt col-6p-1 die2 De)
    (crt col-6p-1 die3 De)
    (crt col-6p-1 die4 Dr2)
    (crt col-6p-1 die5 Ex)
    (crt col-6p-1 die6 Ex)

    ; ---- 炮击表（7 列 × 8 行 = 56 格） ----
    ; 行 -1, 0
    (bomb-table gun-10p grow-le0 no-effect)
    (bomb-table gun-8-9 grow-le0 no-effect)
    (bomb-table gun-6-7 grow-le0 no-effect)
    (bomb-table gun-4-5 grow-le0 no-effect)
    (bomb-table gun-2-3 grow-le0 no-effect)
    (bomb-table gun-1 grow-le0 no-effect)
    (bomb-table gun-lt1 grow-le0 no-effect)
    ; 行 1
    (bomb-table gun-10p grow-1 no-effect)
    (bomb-table gun-8-9 grow-1 no-effect)
    (bomb-table gun-6-7 grow-1 no-effect)
    (bomb-table gun-4-5 grow-1 no-effect)
    (bomb-table gun-2-3 grow-1 no-effect)
    (bomb-table gun-1 grow-1 no-effect)
    (bomb-table gun-lt1 grow-1 no-effect)
    ; 行 2
    (bomb-table gun-10p grow-2 S)
    (bomb-table gun-8-9 grow-2 S)
    (bomb-table gun-6-7 grow-2 S)
    (bomb-table gun-4-5 grow-2 no-effect)
    (bomb-table gun-2-3 grow-2 no-effect)
    (bomb-table gun-1 grow-2 no-effect)
    (bomb-table gun-lt1 grow-2 no-effect)
    ; 行 3
    (bomb-table gun-10p grow-3 Dr)
    (bomb-table gun-8-9 grow-3 Dr)
    (bomb-table gun-6-7 grow-3 Dr)
    (bomb-table gun-4-5 grow-3 S)
    (bomb-table gun-2-3 grow-3 no-effect)
    (bomb-table gun-1 grow-3 no-effect)
    (bomb-table gun-lt1 grow-3 no-effect)
    ; 行 4
    (bomb-table gun-10p grow-4 R1)
    (bomb-table gun-8-9 grow-4 Dr)
    (bomb-table gun-6-7 grow-4 Dr)
    (bomb-table gun-4-5 grow-4 Dr)
    (bomb-table gun-2-3 grow-4 S)
    (bomb-table gun-1 grow-4 no-effect)
    (bomb-table gun-lt1 grow-4 no-effect)
    ; 行 5
    (bomb-table gun-10p grow-5 R1)
    (bomb-table gun-8-9 grow-5 R1)
    (bomb-table gun-6-7 grow-5 Dr)
    (bomb-table gun-4-5 grow-5 Dr)
    (bomb-table gun-2-3 grow-5 Dr)
    (bomb-table gun-1 grow-5 S)
    (bomb-table gun-lt1 grow-5 no-effect)
    ; 行 6
    (bomb-table gun-10p grow-6 R2)
    (bomb-table gun-8-9 grow-6 R1)
    (bomb-table gun-6-7 grow-6 R1)
    (bomb-table gun-4-5 grow-6 R1)
    (bomb-table gun-2-3 grow-6 Dr)
    (bomb-table gun-1 grow-6 Dr)
    (bomb-table gun-lt1 grow-6 no-effect)
    ; 行 7+
    (bomb-table gun-10p grow-7p R2)
    (bomb-table gun-8-9 grow-7p R2)
    (bomb-table gun-6-7 grow-7p R2)
    (bomb-table gun-4-5 grow-7p R1)
    (bomb-table gun-2-3 grow-7p R1)
    (bomb-table gun-1 grow-7p R1)
    (bomb-table gun-lt1 grow-7p Dr)

    ; ---- 冲锋战斗表（4 列 × 6 行 = 24 格） ----
    ; 行 1
    (charge-table chg-1p1 crow-1 OR)
    (charge-table chg-1-2 crow-1 OR)
    (charge-table chg-1-3 crow-1 OR)
    (charge-table chg-1-4 crow-1 OR)
    ; 行 2
    (charge-table chg-1p1 crow-2 OR)
    (charge-table chg-1-2 crow-2 OR)
    (charge-table chg-1-3 crow-2 OR)
    (charge-table chg-1-4 crow-2 Pr1)
    ; 行 3
    (charge-table chg-1p1 crow-3 OR)
    (charge-table chg-1-2 crow-3 Pr)
    (charge-table chg-1-3 crow-3 Pr1)
    (charge-table chg-1-4 crow-3 Pr2)
    ; 行 4
    (charge-table chg-1p1 crow-4 Pr)
    (charge-table chg-1-2 crow-4 Pr1)
    (charge-table chg-1-3 crow-4 Pr2)
    (charge-table chg-1-4 crow-4 Ae)
    ; 行 5
    (charge-table chg-1p1 crow-5 Pr1)
    (charge-table chg-1-2 crow-5 Pr2)
    (charge-table chg-1-3 crow-5 Ae)
    (charge-table chg-1-4 crow-5 Ae)
    ; 行 6, 7
    (charge-table chg-1p1 crow-6p Pr2)
    (charge-table chg-1-2 crow-6p Ae)
    (charge-table chg-1-3 crow-6p Ae)
    (charge-table chg-1-4 crow-6p Ae)

    ; ---- 近战战斗表（7 × 7 = 49 格） ----
    ; 防御方主动值 1
    (melee av1 av1 R1)
    (melee av2 av1 Dr)
    (melee av3 av1 Dr)
    (melee av4 av1 Dr2)
    (melee av5 av1 Dr2)
    (melee av6 av1 Dr3)
    (melee av7 av1 Dr3)
    ; 防御方主动值 2
    (melee av1 av2 Ar)
    (melee av2 av2 R1)
    (melee av3 av2 Dr)
    (melee av4 av2 Dr)
    (melee av5 av2 Dr2)
    (melee av6 av2 Dr2)
    (melee av7 av2 Dr3)
    ; 防御方主动值 3
    (melee av1 av3 Ar)
    (melee av2 av3 Ar)
    (melee av3 av3 R1)
    (melee av4 av3 Dr)
    (melee av5 av3 Dr)
    (melee av6 av3 Dr2)
    (melee av7 av3 Dr2)
    ; 防御方主动值 4
    (melee av1 av4 Ar2)
    (melee av2 av4 Ar)
    (melee av3 av4 Ar)
    (melee av4 av4 R1)
    (melee av5 av4 Dr)
    (melee av6 av4 Dr)
    (melee av7 av4 Dr2)
    ; 防御方主动值 5
    (melee av1 av5 Ar2)
    (melee av2 av5 Ar2)
    (melee av3 av5 Ar)
    (melee av4 av5 Ar)
    (melee av5 av5 R1)
    (melee av6 av5 Dr)
    (melee av7 av5 Dr)
    ; 防御方主动值 6
    (melee av1 av6 Ar3)
    (melee av2 av6 Ar2)
    (melee av3 av6 Ar2)
    (melee av4 av6 Ar)
    (melee av5 av6 Ar)
    (melee av6 av6 R1)
    (melee av7 av6 Dr)
    ; 防御方主动值 7
    (melee av1 av7 Ar3)
    (melee av2 av7 Ar3)
    (melee av3 av7 Ar2)
    (melee av4 av7 Ar2)
    (melee av5 av7 Ar)
    (melee av6 av7 Ar)
    (melee av7 av7 R1)

    ; ---- 演示局面（见文件头注释） ----
    (side-of inf1 french) (side-of art1 french)
    (side-of def1 allies) (side-of def2 allies)
    (at inf1 h0) (at art1 h0) (at def1 h1) (at def2 h2)
    (enemy french allies) (enemy allies french)
    (enemy-occupied h1) (enemy-occupied h2)
    (adjacent h0 h1) (adjacent h1 h0)
    (adjacent h1 h2) (adjacent h2 h1)
    (infantry inf1) (artillery art1)
    (infantry def1) (artillery def2)

    ; 第一场：inf1 攻 def1，2:1 列，骰 1 -> Dr2
    (engaged inf1 def1)
    (attack-column inf1 def1 col-2-1)
    (leading inf1 inf1) (leading def1 def1)
    (= (strength inf1) 4) (= (strength def1) 2)
    (= (active-value inf1) 4) (= (active-value def1) 2)
    (= (melee-av inf1) 4) (= (melee-av def1) 2)

    ; 第二场：art1 炮击 def2，炮击战斗力 10 -> 10+ 列，行 4 -> 1R
    (= (gun-strength art1) 10)
    (= (losses def2) 0)
  )
  (:goal (and
    (combat-result inf1 def1 Dr2)
    (retreat-pending def1)
    (= (retreat-distance def1) 2)
    (= (losses def2) 1)
  ))
)
