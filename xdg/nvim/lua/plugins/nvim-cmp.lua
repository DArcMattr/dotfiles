return {
  'hrsh7th/nvim-cmp',
  dependencies = {
    'hrsh7th/cmp-nvim-lsp',
    'hrsh7th/cmp-buffer',
    'hrsh7th/cmp-path',
  },
  event = { 'InsertEnter', },
  opts = function()
    local cmp = require('cmp')
    local defaults = require('cmp.config.default')()
    return {
      mapping = cmp.mapping.preset.insert({
        ['<C-b>']     = cmp.mapping.scroll_docs(-4),
        ['<C-f>']     = cmp.mapping.scroll_docs(4),
        ['<C-n>']     = cmp.mapping.select_next_item({ behavior = cmp.SelectBehavior.Insert }),
        ['<C-p>']     = cmp.mapping.select_prev_item({ behavior = cmp.SelectBehavior.Insert }),
        ['<C-Space>'] = cmp.mapping.complete(),
        ['<C-e>']     = cmp.mapping.abort(),
        ['<Cr>']      = cmp.mapping.confirm({ select = true }),
        ['<S-Cr>']    = cmp.mapping.confirm({
          behavior = cmp.ConfirmBehavior.Replace,
          select = true,
        }),
        ['<C-Cr>'] = function(fallback)
          cmp.abort()
          fallback()
        end,
      }),
      sorting = defaults.sorting,
      sources = {
        { name = 'nvim_lsp' },
        { name = 'buffer' },
        { name = 'path' },
      },
      window = {
        completion = cmp.config.window.bordered()
      },
    }
  end,
  version = false,
}
