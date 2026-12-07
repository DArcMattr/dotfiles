-- One PHP language server at a time: two would duplicate completions.
-- PHP_LSP=intelephense (or vim.g.php_project.lsp) switches; the default is
-- phpantom_lsp. Switching needs a restart of nvim. ctags_lsp stays on as a
-- fallback for symbols neither server can resolve (Cake magic properties).
local php_lsps = { 'phpantom_lsp', 'intelephense' }
local chosen = U.utils.setting('PHP_LSP', vim.g.php_project, 'lsp', 'phpantom_lsp')
for _, name in ipairs(php_lsps) do
  vim.lsp.enable(name, name == chosen)
end
vim.lsp.enable('ctags_lsp')

vim.opt_local.iskeyword:append {'$'}
vim.opt_local.suffixesadd:append {'.php'}
vim.opt.foldmarker = '-[[[-,-]]]-'
vim.g.mta_filetypes.php = 1 -- needed for MatchTagAlways

U.dap.adapters.php = {
  type = 'executable',
  command = 'node',
  args = { os.getenv('HOME') .. '/contrib/vscode-php-debug/out/phpDebug.js' }
}

-- Project values come from the environment first, then from vim.g.php_project
-- (set in the project's .nvim.lua), then from the defaults below.
--   PHP_VERSION      e.g. 8.3        project field: version
--   PHP_XDEBUG_PORT  e.g. 9003       project field: xdebug_port
--   PHP_DAP_PATHMAP  remote=local;.. project field: pathmap (table or string),
--                    local is relative to the project root
local project = vim.g.php_project
local root = U.utils.projectRoot()

local version = U.utils.setting('PHP_VERSION', project, 'version', nil)
if version then
  local major, minor = tostring(version):match('^(%d+)%.(%d+)')
  if major then
    -- Vim's php runtime files expect PHP_VERSION_ID, e.g. 8.3 -> 80300
    vim.g.php_version_id = tonumber(major) * 10000 + tonumber(minor) * 100
  end
end

-- gf on an include path written from the web root, e.g. '/src/Foo.php'
vim.opt_local.includeexpr = "substitute(v:fname, '^/', '', '')"

if root then
  vim.opt_local.path = { '.', root }
  -- The tags file is generated per project; a missing file is harmless.
  vim.opt_local.tags:append { root .. '/php.tags' }

  local pathmap = U.utils.setting('PHP_DAP_PATHMAP', project, 'pathmap', nil)
  if type(pathmap) == 'table' then
    -- shortcut: table values are root-relative too, same as the string form
    local spec = {}
    for remote, localPath in pairs(pathmap) do
      table.insert(spec, remote .. '=' .. localPath)
    end
    pathmap = table.concat(spec, ';')
  end

  U.dap.configurations.php = {
    {
      name = 'Listen for Xdebug',
      type = 'php',
      request = 'launch',
      port = tonumber(U.utils.setting('PHP_XDEBUG_PORT', project, 'xdebug_port', 9003)),
      -- Xdebug connects from the container, so listen on all interfaces
      hostname = '0.0.0.0',
      pathMappings = pathmap and U.utils.parsePathMap(pathmap, root) or nil,
    },
  }
end
