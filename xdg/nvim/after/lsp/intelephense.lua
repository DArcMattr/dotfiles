return {
  autostart = true,
  capabilities = require('cmp_nvim_lsp').default_capabilities(),
  -- Nearest composer.json wins: a CakePHP checkout keeps composer.json and
  -- vendor/ in app/, and the server must index vendor/ to know Cake classes.
  -- A flat list is priority ordered, so .git is only the fallback.
  root_markers = { 'composer.json', 'index.php', '.git' },
  settings = {
    intelephense = {
      maxFileSize = 5000000, -- 5MB (default is 1MB)
      -- Version comes from PHP_VERSION or vim.g.php_project.version; unset
      -- leaves the server default.
      environment = {
        phpVersion = U.utils.setting('PHP_VERSION', vim.g.php_project, 'version', nil),
      },
      diagnostics = {
        unusedSymbols = false,
      },
    },
    codeLens = {
      references = {
        enable = true
      },
      implementations = {
        enable = true
      },
      usages = {
        enable = true
      },
      overrides = {
        enable = true
      },
      parent = {
        enable = true
      },
    },
  },
}
