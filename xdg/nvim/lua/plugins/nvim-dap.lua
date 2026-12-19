return {
  'https://codeberg.org/mfussenegger/nvim-dap.git',
  dependencies = {
    'theHamsta/nvim-dap-virtual-text',
    'rcarriga/nvim-dap-ui',
  },
  keys = function()
    local dap = require('dap')
    local dapui = require('dapui')
    local function add_watch()
      local mode = vim.fn.mode()
      local expression
      if mode == 'v' or mode == 'V' or mode == '\22' then
        expression = table.concat(vim.fn.getregion(
          vim.fn.getpos('v'),
          vim.fn.getpos('.'),
          { type = mode }
        ), '\n')
      end
      if not expression or expression:match('^%s*$') then
        expression = vim.fn.expand('<cword>')
      end
      dapui.elements.watches.add(expression)
    end
    local function set_conditional_breakpoint()
      dap.set_breakpoint(vim.fn.input('Breakpoint condition: '))
    end
    return {
      { '<F2>',  dap.step_over, desc = 'Step Over', },
      { '<F3>',  dap.step_into, desc = 'Step Into', },
      { '<F4>',  dap.step_out, },
      { '<F5>',  dap.continue, },
      { '<F6>',  function() dap.terminate(); dapui.close() end, },
      { '<F7>',  add_watch, mode = { 'n', 'v', 'x', }, desc = 'Add watch', },
      { '<F8>',  dap.pause, desc = 'Pause execution', },
      { '<F9>',  dap.toggle_breakpoint, },
      { '<F11>', function() dap.set_exception_breakpoints('Exception') end,},
      { '<F12>', function() dap.set_breakpoint(nil, nil, vim.fn.input('Log point message: ')) end,},
      { '<Leader>dlc', U.utils.dapRunConfigWithArgs, },
      { '<Leader>drl', dap.run_last, },
      { '<Leader>dro', dap.repl.open, },
      { '<S-F9>', set_conditional_breakpoint, desc = 'Set conditional breakpoint', },
      { '<F21>', set_conditional_breakpoint, desc = 'Set conditional breakpoint', },
    }
  end,
  config = function()
    local dap = require('dap')
    local dapui = require('dapui')

    dap.listeners.after.event_initialized['dapui_config'] = dapui.open
    dap.listeners.after.event_terminated['dapui_config'] = dapui.close
    dap.listeners.after.event_exited['dapui_config'] = dapui.close

    dapui.setup({
      controls = {
        enabled = true,
        element = 'repl',
        icons = {
          pause = '',
          play = '',
          step_into = '',
          step_over = '',
          step_out = '',
          step_back = '',
          run_last = '↻',
          terminate = '□',
        },
      },
      icons = {
        expanded = '▾',
        collapsed = '▸',
        current_frame = '»'
      },
      layouts = {
        {
          elements = {
            'watches',
            { id = 'scopes', size = 0.5 },
            { id = 'stacks', size = 0.25 },
            { id = 'breakpoints', size = 0.1 },
            { id = 'console', size = 0.15 },
          },
          size = 79,
          position = 'right',
        },
        {
          elements = {
            'repl',
          },
          size = 0.15,
          position = 'bottom',
        },
      },
      mappings = {
        edit = 'e',
        open = { '<Cr>', 'o' },
        remove = 'd',
        repl = 'r',
        toggle = 't',
      },
      render = {
        indent = 1,
        max_value_lines = 100,
      },
    })

    vim.fn.sign_define('DapBreakpoint',
      { text = '●', texthl = '', linehl = 'debugBreakpoint', numhl = 'debugBreakpoint' }
    )
    vim.fn.sign_define('DapBreakpointCondition',
      { text = '◆', texthl = '', linehl = 'debugBreakpoint', numhl = 'debugBreakpoint' }
    )
    vim.fn.sign_define('DapStopped',
      { text = '▶', texthl = '', linehl = 'debugPC', numhl = 'debugPC' }
    )

    U.dap = dap
    U.dapui = dapui
  end,
}
