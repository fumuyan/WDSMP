; ============================================================
; 《拿破仑的孤注一掷》按章模块：supply（从基准 domain.pddl 重新输出）
; ============================================================
(define (domain napoleon-supply)
  (:requirements
    :typing :numeric-fluents :negative-preconditions
    :disjunctive-preconditions :existential-preconditions
    :universal-preconditions :conditional-effects :equality
    :derived-predicates :probabilistic-effects :constraints
  )
  (:types
    object
    side hex edge formation source path card card-type result column roll
    die-face weather-kind effect-kind division round rule force
    unit - object
    command-target - unit
    blocker - command-target
    zoc-unit - blocker
    combat-unit - zoc-unit
    infantry cavalry artillery - combat-unit
    leader - unit
    officer - leader
    commander - leader
    commander-officer - officer
    vedette - zoc-unit
    vehicle - command-target
    pontoon train - vehicle
    stack - command-target
  )
  (:predicates
    (at ?u - unit ?h - hex)
    (auto-supply ?u - unit)
    (enemy-blocked ?s - side ?h - hex)
    (in-supply ?u - unit ?s - side)
    (on-path ?p - path ?h - hex)
    (path-clear ?s - side ?p - path)
    (path-from ?p - path ?h - hex)
    (path-terrain-ok ?p - path)
    (path-to-source ?p - path ?s - source)
    (path-to-train ?p - path ?t - train)
    (side-of ?u - unit ?s - side)
    (source-of ?s - source ?side - side)
    (train-of ?t - train ?side - side)
  )
  (:functions
    (path-length ?p - path)
  )
; ============================================================
; 《拿破仑的孤注一掷》17 补给 —— PDDL 2.2（派生谓词）
;
; 17 没有原子动作：
;   17.1 补给环节是判定（自动），17.2 是断补影响，
;   17.3 是自动补给，17.4/17.5 是补给线与补给源的定义。
; 所以 E=T=∅；代码是 in-supply 的派生 + 断补的状态标记。
;
; 补给线是路径问题（≤14 格、可穿地形、敌战斗单位/侦骑阻断），PDDL 不
; 表达路径搜索：问题文件预计算 path 对象（path-from、on-path、path-length、
; path-to-source/path-to-train），本域只做“路径是否被敌人阻断”与“是否在补给”。
; 17.44：敌方控制区不阻断补给，故不写 EZOC 条件。
; ============================================================
  (:derived (enemy-blocked ?s - side ?h - hex)
    (exists (?u - blocker)
      (and (at ?u ?h) (not (side-of ?u ?s)))))

  ; 路径上没有敌方战斗单位/侦骑
  (:derived (path-clear ?s - side ?p - path)
    (not (exists (?h - hex)
           (and (on-path ?p ?h) (enemy-blocked ?s ?h)))))

  ; 17.41/17.42/17.43：补给线
  (:derived (in-supply ?u - unit ?s - side)
    (or
      (auto-supply ?u)               ; 17.3
      (exists (?h - hex ?p - path ?src - source ?tr - train)
        (and
          (at ?u ?h)
          (side-of ?u ?s)
          (path-from ?p ?h)
          (<= (path-length ?p) 14)   ; 17.41：不超过 14 格
          (path-terrain-ok ?p)       ; 17.42：地形条件（已预计算）
          (path-clear ?s ?p)         ; 17.44：无敌人阻断
          (or
            (and (path-to-source ?p ?src) (source-of ?src ?s))
            (and (path-to-train ?p ?tr) (train-of ?tr ?s)))))))

; ============================================================
; 接口与边界：
;   17.1 的补给环节：每个天气/回复回合判定每个己方战斗单位；断补标记保持到
;     下一个天气/回复回合。判定动作本身不属“可选动作”，用 in-supply 的派生 +
;     阶段末的标记结算（chain）表达。
;   17.2 断补影响与士气低落（21.2）一致，且两者不累加：21.2 的修正函数里
;     把 out-of-supply 当作 low-morale 的同类，只在“是否已受罚”上取一次。
;   17.3 自动补给：开局在图的单位与进场增援用 auto-supply 表示；到下一个
;     天气/回复回合改为正常判定。
;   17.41 的“每个辎重车最多给一个其他编制的堆叠提供补给”：需要“每个 train
;     只服务一个 stack”的分配约束，PDDL 不能聚合/计数，属问题文件的分配
;     或外部求解；本域只判“能连到某个 train”。
;   17.42 的地形：湖泊、未冻结河流格边不能穿（冻结或有完好桥/浮桥可以）；
;     这些在预计算 path-terrain-ok 时扣除。
;   17.43 干线：通往补给源的连续道路/小径，长度不限；预计算 path-to-source。
;   17.5 补给源字母：C 反法同盟、A 奥地利/英盟军、P 普鲁士、R 俄罗斯、F 法国。
; ============================================================
)
