local group = vim.api.nvim_create_augroup('project_tags', { clear = true })

local function refresh_project_tags()
  local bufnr = vim.api.nvim_get_current_buf()
  if vim.bo[bufnr].buftype ~= '' then
    return
  end

  local previous = vim.b[bufnr].project_tags or {}
  local previous_set = {}
  for _, path in ipairs(previous) do
    previous_set[path] = true
  end

  local retained = {}
  local seen = {}
  for _, path in ipairs(vim.opt_local.tags:get()) do
    if not previous_set[path] and not seen[path] then
      retained[#retained + 1] = path
      seen[path] = true
    end
  end

  local project = {}
  local root = vim.fs.root(bufnr, { '.git' })
  if root then
    for _, name in ipairs({ 'tags', 'php.tags', 'python.tags', 'js.tags' }) do
      project[#project + 1] = root .. '/' .. name
    end
    for _, pattern in ipairs({ '*.tags', '*.ctag' }) do
      vim.list_extend(project, vim.fn.globpath(root, pattern, false, true))
    end
  end

  local tags = {}
  for _, path in ipairs(project) do
    if not seen[path] then
      tags[#tags + 1] = path
      seen[path] = true
    end
  end
  vim.list_extend(tags, retained)

  if #project > 0 or #previous > 0 then
    vim.opt_local.tags = tags
    vim.b[bufnr].project_tags = project
  end
end

vim.api.nvim_create_autocmd({ 'BufEnter', 'DirChanged' }, {
  group = group,
  callback = refresh_project_tags,
})
