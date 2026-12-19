return {
  'carlos-algms/agentic.nvim',
  keys = {
    { '<Leader>cc', function() require('agentic').toggle() end, mode = { 'n', 'v' }, desc = 'Toggle Agentic chat', },
    { '<Leader>ca', function() require('agentic').new_session() end, mode = { 'n', 'v' }, desc = 'New session', },
    { '<Leader>cr', function() require('agentic').restore_session() end, mode = { 'n', 'v' }, desc = 'Restore Agentic chat', },
  },
  keymaps = {
    prompt = {
      submit = {
        '<C-Cr>', mode = { 'i', 'n', 'v', },
      },
    },
  },
}
