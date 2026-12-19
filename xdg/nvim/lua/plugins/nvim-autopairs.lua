return {
  'windwp/nvim-autopairs',
  config = function()
    require('nvim-autopairs').setup {
      disable_filetype = { 'dap-repl' },
    }
  end,
}
