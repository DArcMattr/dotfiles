return {
  'stevearc/aerial.nvim',
  event = { 'VeryLazy' },
  keys = {
    { '<Leader>do', '<Cmd>AerialToggle!<Cr>', { silent = true } },
  },
  opts = {
    layout = {
      min_width = { 20, .1 },
      resize_to_content = true,
      default_direction = 'prefer_left',
      win_opts = {
        signcolumn = 'no',
        statuscolumn = ' ',
      },
    },
  },
}
