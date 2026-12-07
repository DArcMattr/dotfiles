U.utils = {}
U.null_ls_sources = {}

function U.utils.loadLocalPlugins()
  local path = vim.fn.getcwd() .. '/.nvim-plugins.lua'
  if vim.fn.filereadable(path) == 1 then
    local ok, plugins = pcall(dofile, path)
    return ok and plugins or {}
  end
  return {}
end

-- Project root of the current buffer, or nil when no marker is found.
-- Callers must handle nil: vim.fs.root() returns nil outside a project.
function U.utils.projectRoot()
  return vim.fs.root(0, { '.git', 'composer.json', 'CLAUDE.md', 'package.json', 'AGENTS.md' })
end

-- Setting lookup order: environment variable, then a field of a project
-- table (set from .nvim.lua), then the default. A project table is a plain
-- global such as vim.g.php_project.
function U.utils.setting(env, project, key, default)
  local value = vim.env[env]
  if value ~= nil and value ~= '' then
    return value
  end
  if type(project) == 'table' and project[key] ~= nil then
    return project[key]
  end
  return default
end

-- Parse 'remote=local;remote2=local2' into { [remote] = '<root>/<local>' }.
-- Local paths are relative to the project root so worktrees map correctly.
function U.utils.parsePathMap(spec, root)
  local map = {}
  for pair in vim.gsplit(spec, ';', { plain = true, trimempty = true }) do
    local remote, localPath = pair:match('^(.-)=(.*)$')
    if remote and remote ~= '' then
      map[remote] = root .. '/' .. localPath
    end
  end
  return map
end

-- @link https://github.com/timtyrrell/dotfiles/blob/main/debugHelper.lua
-- global function that loads a dap config and prompts for input args
function U.utils.dapRunConfigWithArgs()
  local dap = require('dap')
  local ft = vim.bo.filetype
  if ft == "" then
      print("Filetype option is required to determine which dap configs are available")
      return
  end
  local configs = dap.configurations[ft]
  if configs == nil then
      print("Filetype \"" .. ft .. "\" has no dap configs")
      return
  end
  local mConfig = nil
  vim.ui.select(
      configs,
      {
          prompt = "Select config to run: ",
          format_item = function(config)
              return config.name
          end
      },
      function(config)
          mConfig = config
      end
  )

  -- redraw to make ui selector disappear
  vim.api.nvim_command("redraw")

  if mConfig == nil then
      return
  end
  vim.ui.input(
      {
          prompt = mConfig.name .." - with args: ",
      },
      function(input)
          if input == nil then
              return
          end
          local args = vim.split(input, ' ', {trimempty = true})
          mConfig.args = args
          dap.run(mConfig)
      end
  )
end

function U.utils.tmux_move(direction)
  local oldw = vim.fn.winnr()

  vim.cmd('silent! wincmd ' .. direction)
  local neww = vim.fn.winnr()

  -- Move back to original window
  vim.cmd('silent! ' .. oldw .. 'wincmd w')

  if oldw == neww then
    local tmux_commands = {
      j = "tmux select-pane -D",
      k = "tmux select-pane -U",
      h = "tmux select-pane -L",
      l = "tmux select-pane -R"
    }

    local cmd = tmux_commands[direction]
    if cmd then
      vim.fn.system(cmd)
    end
  else
    vim.cmd('wincmd ' .. direction)
  end
end

function U.utils.silent_execute_shell(opts)
  local shell_command = ':silent!' .. opts.args

  vim.cmd(shell_command)
  vim.cmd('redraw!')
end

function U.utils.diff_orig()
  vim.api.nvim_command('vert new')
  local new_bufnr = vim.api.nvim_get_current_buf()
  vim.bo[new_bufnr].buftype = 'nofile'
  vim.api.nvim_command('read ++edit #')
  vim.api.nvim_buf_set_lines(new_bufnr, 0, 1, true, {})
  vim.wo.diff = true
  vim.api.nvim_command('wincmd p')
  vim.wo.diff = true
end

function U.utils.add_null_ls_sources(new_sources)
  if type(new_sources) == 'table' then
    for _, source in ipairs(new_sources) do
      table.insert(U.null_ls_sources, source)
      if U.null_ls then
        U.null_ls.register(source)
      end
    end
  end
end
