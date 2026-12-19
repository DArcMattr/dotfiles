return {
  'petertriho/nvim-scrollbar',
  branch = 'refactor/v2',
  config = function()
    require('scrollbar').setup({
      scrollbar = {
        visibility = 'active',
        thumb = {
          highlight = { bg = '#404040' },
        },
      },
      marks = {
        Search = { highlight = { fg = '#ff9e64' } },
        Error = { highlight = { fg = '#db4b4b' } },
        Warn = { highlight = { fg = '#e0af68' } },
        Info = { highlight = { fg = '#0db9d7' } },
        Hint = { highlight = { fg = '#10b981' } },
        Misc = { highlight = { fg = '#9d7cd8' } },
      },
      exclude = {
        filetypes = {
          'cmp_menu',
          'noice',
          'prompt',
          'TelescopePrompt',
        },
      },
    })
  end,
}
