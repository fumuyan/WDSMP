(define (ruleset napoleon-termination)
  (:termination
    (evaluation-point round-end)
    (mid-round-policy defer)
    (rule round-limit)
    (rule score-threshold)))
