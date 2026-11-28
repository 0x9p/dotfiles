; extends

; Everything outside the template actions is one document in another language: YAML in
; config.yaml.tmpl, HTML in page.html.tmpl. set-inner-language! (languages.lua) picks the
; language from the file name; with no inner extension nothing is injected.
((text) @injection.content
  (#set-inner-language!)
  (#set! injection.combined))
