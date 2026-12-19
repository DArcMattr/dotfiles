return {
  'nvim-telescope/telescope.nvim',
  cmd = 'Telescope',
  config = function(_, opts)
    local telescope = require('telescope')
    telescope.setup(opts)
    telescope.load_extension('fzf')
  end,
  dependencies = {
    'nvim-lua/plenary.nvim',
    'nvim-telescope/telescope-fzf-native.nvim',
  },
  event = { 'VeryLazy' },
  keys = function()
    local builtin = require('telescope.builtin')
    return {
      { '<C-p>', builtin.find_files },
      { '<Leader>d*', builtin.grep_string, mode = { 'n', 'v' }, },
      { '<Leader>d/', builtin.live_grep },
      { '<Leader>ds', builtin.lsp_document_symbols },
      { '<Leader>ls', builtin.buffers },
    }
  end,
  opts = {
    extensions = {
      fzf = {
        case_mode = 'smart_case',
        fuzzy = true,
        override_file_sorter = true,
        override_generic_sorter = true,
      },
    },
    defaults = {
      file_ignore_patterns = vim.opt.wildignore:get(),
      set_env = { ['COLORTERM'] = 'truecolor' },
    },
    pickers = {
      find_files = {
        hidden = true,
        find_command = (function()
          local fzf_cmd = vim.env.FZF_DEFAULT_COMMAND
          if fzf_cmd and fzf_cmd ~= '' then
            local clean_cmd = fzf_cmd:gsub("['\"]", '')
            return vim.split(clean_cmd, ' ')
          end
          return { 'rg', '--files', '--hidden', '--follow', '--no-ignore', '--glob', '!.git/*' }
        end)(),
        path_display = { 'truncate' },
      },
    },
  },
}
