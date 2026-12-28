; ============================================================
; 《拿破仑的孤注一掷》第 2 章 规则链 𝓡 —— 问题文件
; ★ 第 2 章是规则链，不是规则体系；链的节点和边都在 2-rules-chain.pddl 里。★
; ============================================================
(define (problem napoleon-chain)
  (:domain napoleon-rules-chain-2)
  (:objects
  )
  (:init
    (phase d1-weather)
  )
  (:goal (phase d1-cards))
)
