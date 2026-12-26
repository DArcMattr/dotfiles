local parsers = {
  'bash',
  'c',
  'c_sharp',
  'comment',
  'cpp',
  'css',
  'diff',
  'gitcommit',
  'go',
  'gomod',
  'gosum',
  'gotmpl',
  'gowork',
  'html',
  'javascript',
  'jsdoc',
  'json',
  'lua',
  'make',
  'markdown',
  'markdown_inline',
  'php',
  'phpdoc',
  'python',
  'rst',
  'typescript',
  'sql',
  'vim',
  'vimdoc',
  'xml',
  'yaml',
}

local filetype_parsers = {
  cs = 'c_sharp',
  sh = 'bash',
  zsh = 'bash',
  javascriptreact = 'javascript',
  jsx = 'javascript',
  typescriptreact = 'typescript',
  tsx = 'typescript',
}

return {
  'nvim-treesitter/nvim-treesitter',
  lazy = false,
  build = ':TSUpdate',
  config = function()
    require('nvim-treesitter').install(parsers)

    vim.api.nvim_create_autocmd('FileType', {
      callback = function(args)
        local lang = filetype_parsers[args.match]
          or vim.treesitter.language.get_lang(args.match)
        if not lang or not vim.tbl_contains(parsers, lang) then
          return
        end
        if #vim.api.nvim_get_runtime_file('parser/' .. lang .. '.*', false) == 0 then
          return
        end

        vim.treesitter.start(args.buf, lang)
        vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
      end,
    })
  end,
  dependencies = {
    'windwp/nvim-ts-autotag',
    'stevearc/aerial.nvim',
    'ray-x/go.nvim',
  },
}
