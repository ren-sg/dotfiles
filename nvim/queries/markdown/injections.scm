; Все fenced-блоки, кроме php — стандартная инъекция по языку
((fenced_code_block
  (info_string
    (language) @injection.language)
  (code_fence_content) @injection.content)
  (#not-eq? @injection.language "php"))

; Блоки ```php с тегом <?php / <?= — стандартный парсер php
((fenced_code_block
  (info_string
    (language) @_lang)
  (code_fence_content) @injection.content)
  (#eq? @_lang "php")
  (#lua-match? @injection.content "<%?")
  (#set! injection.language "php"))

; Блоки ```php без <? — только php_only (без двойной инъекции php + html)
((fenced_code_block
  (info_string
    (language) @_lang)
  (code_fence_content) @injection.content)
  (#eq? @_lang "php")
  (#not-lua-match? @injection.content "<%?")
  (#set! injection.language "php_only"))

((html_block) @injection.content
  (#set! injection.language "html")
  (#set! injection.combined)
  (#set! injection.include-children))

((minus_metadata) @injection.content
  (#set! injection.language "yaml")
  (#offset! @injection.content 1 0 -1 0)
  (#set! injection.include-children))

((plus_metadata) @injection.content
  (#set! injection.language "toml")
  (#offset! @injection.content 1 0 -1 0)
  (#set! injection.include-children))

([
  (inline)
  (pipe_table_cell)
] @injection.content
  (#set! injection.language "markdown_inline"))
