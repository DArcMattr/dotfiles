local indent_highlights = {
  'Whitespace',
  'NormalFloat',
}

return {
  'lukas-reineke/indent-blankline.nvim',
  main = 'ibl',
  opts = {
    indent = {
      highlight = indent_highlights,
      char = '',
    },
    whitespace = {
      highlight = indent_highlights,
      remove_blankline_trail = false,
    },
    scope = { enabled = false, },
  },
}
