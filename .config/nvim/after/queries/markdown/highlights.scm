;; extends

(atx_heading
  [
    (atx_h1_marker)
    (atx_h2_marker)
    (atx_h3_marker)
    (atx_h4_marker)
    (atx_h5_marker)
    (atx_h6_marker)
  ] @conceal
  (#offset! @conceal 0 0 0 1)
  (#set! conceal ""))

; GitHub issue/PR number
(paragraph (inline "#") @_inline (#match? @_inline "^([cC]lose[sd]?|[fF]ix(e[sd])?|[rR]esolve[sd]?|[rR]elate[sd] to) #[0-9]+")) @keyword
