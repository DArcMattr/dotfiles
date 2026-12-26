local M = {}

vim.lsp.enable('clangd')
vim.lsp.enable('ctags_lsp')

function M.setup()
  U.dap.adapters.lldb = {
    type = 'executable',
    command = '/usr/bin/lldb-dap',
    name = 'lldb',
    env = {
      LLDB_LAUNCH_FLAG_LAUNCH_IN_TTY = "YES"
    },
  }
  U.dap.adapters.c = U.dap.adapters.lldb
  U.dap.adapters.cpp = U.dap.adapters.lldb

  for _, filetype in ipairs({ 'c', 'cpp' }) do
    if not U.dap.configurations[filetype] or #U.dap.configurations[filetype] == 0 then
      U.dap.configurations[filetype] = {
        {
          name = 'Launch',
          type = 'lldb',
          request = 'launch',
          program = function()
            return vim.fn.input('Path to executable: ', vim.fn.getcwd() .. '/', 'file')
          end,
          cwd = '${workspaceFolder}',
          stopOnEntry = false,
          args = {},
        }
      }
    end
  end
end

return M
