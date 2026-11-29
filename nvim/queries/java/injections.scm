((block_comment) @injection.content
  (#lua-match? @injection.content "^/[*][*]")
  (#set! injection.language "javadoc")
  (#set! injection.include-children true))
