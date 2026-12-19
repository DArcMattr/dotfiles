vim.lsp.enable('tsc')
vim.lsp.enable('ctags_lsp')
vim.opt_local.iskeyword:append {'$'}

local root = U.utils.projectRoot()
if root then
  vim.opt_local.path = { '.', root }
  -- The tags file is generated per project; a missing file is harmless.
  vim.opt_local.tags:append { root .. '/js.tags' }
end

U.dap.adapters['pwa-node'] = { -- also repeat for typescript
  type = 'server',
  host = 'localhost',
  port = '${port}',
  executable = {
    command = 'node',
    args = { os.getenv('HOME') .. '/contrib/vscode-js-debug/dist/src/dapDebugServer.js', '${port}', },
  },
}

U.dap.configurations.javascript = {
  {
    type = 'pwa-node',
    request = 'launch',
    name = 'Launch file',
    program = '${file}',
    cwd = '${workspaceFolder}',
  }
}
