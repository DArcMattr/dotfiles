require('share.c').setup()

vim.lsp.enable('clangd')

vim.lsp.config('clangd', {
  autostart = true,
  capabilities = U.capabilities,
  flags = {
    debounce_text_changes = 150
  },
})
