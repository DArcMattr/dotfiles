-- Merged over nvim-lspconfig's phpantom_lsp. The default markers put
-- .phpantom.toml and .git first, which roots a CakePHP checkout above app/,
-- where composer.json and vendor/ live. Nearest composer.json wins instead;
-- keep .phpantom.toml next to that composer.json.
return {
  root_markers = { '.phpantom.toml', 'composer.json', '.git' },
  settings = {
    -- Same version source as intelephense; unset lets the server read the
    -- php requirement from composer.json.
    php = { version = U.utils.setting('PHP_VERSION', vim.g.php_project, 'version', nil) },
  },
}
