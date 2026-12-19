return {
  'nvim-lualine/lualine.nvim',
  opts = {
    options = {
      -- theme = 'osc-colors'
      theme = 'powerline',
      always_show_tabline = false,
      disabled_filetypes = {
        winbar = { 'dap-repl' },
      },
    },
    sections = {
      lualine_c = {
        {
          'filename',
          path = 1,
        },
        'aerial',
      },
    },
    tabline = {
      lualine_a = {
        {
          'tabs',
          mode = 2,
        },
      },
    },
    winbar = {
      lualine_a = {
        {
          'buffers',
          mode = 4,
          cond = function()
            return vim.bo.buftype == ''
          end,
        },
      },
    },
    inactive_winbar = {
      lualine_a = {
        {
          'buffers',
          mode = 4,
          cond = function()
            return vim.bo.buftype == ''
          end,
        },
      },
    },
  },
}
