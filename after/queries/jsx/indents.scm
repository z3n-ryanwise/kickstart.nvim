;; extends

; {done ? (
;   <A />
; ) : (
;   <B />      <- without this, one level too deep
; )}
(ternary_expression
  consequence: (parenthesized_expression)
  alternative: (parenthesized_expression
    [
      (jsx_element)
      (jsx_self_closing_element)
    ]) @indent.dedent)
