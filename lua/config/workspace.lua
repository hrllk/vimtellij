------------------------------
-- workspace
-- move the tab's cwd to the workspace of the current file
------------------------------

local M = {}

-- In order of priority: the nearest .git wins, and .marksman.toml marks the
-- root of a notes folder that is not a git repository. marksman reads it as a
-- project root too.
M.markers = { ".git", ".marksman.toml" }

-- Per tabpage: `cwd` is the directory this module set last, `bufs` the cwd each
-- side of a switch belongs to, so a jump across it can put that cwd back.
local trails = {}

local function root_of(source)
  local root = vim.fs.root(source, M.markers)
  return root and (vim.uv.fs_realpath(root) or root)
end

local function switch(trail, dir)
  local from = vim.fn.fnamemodify(vim.fn.getcwd(), ":~")
  vim.cmd.tcd(vim.fn.fnameescape(dir))
  trail.cwd = vim.fn.getcwd()
  vim.notify(("workspace has changed from %s to %s"):format(from, vim.fn.fnamemodify(trail.cwd, ":~")))
end

-- Follow the current buffer into its workspace. Comparing roots rather than
-- paths keeps a cwd that sits in a subfolder of the same repository.
-- Without a marker the root would be a guess, so the cwd stays.
---@param from integer buffer the link was followed from
function M.follow(from)
  local cwd = vim.fn.getcwd()
  local root = root_of(0)
  if not root then
    if not vim.fs.relpath(cwd, vim.api.nvim_buf_get_name(0)) then
      vim.notify("워크스페이스 루트(.git, .marksman.toml)가 없어 cwd를 유지합니다")
    end
    return
  end
  if root == root_of(cwd) then
    return
  end

  local tab = vim.api.nvim_get_current_tabpage()
  local trail = trails[tab]
  if not trail or trail.cwd ~= cwd then
    trail = { bufs = {} }
    trails[tab] = trail
  end
  trail.bufs[from] = cwd
  switch(trail, root)
  trail.bufs[vim.api.nvim_get_current_buf()] = trail.cwd
end

-- Move through the jumplist and bring the cwd to where the jump lands. Across a
-- switch made by follow() that is the exact cwd left behind, which may be a
-- subfolder or have no marker; otherwise a Markdown file's location decides.
-- Not a BufEnter autocmd: that would also fire when moving between splits.
---@param key string "<C-o>" or "<C-i>"
function M.jump(key)
  local from = vim.api.nvim_get_current_buf()
  vim.cmd.normal({ vim.v.count1 .. vim.keycode(key), bang = true })
  local buf = vim.api.nvim_get_current_buf()
  if buf == from then
    return
  end

  local trail = trails[vim.api.nvim_get_current_tabpage()]
  local cwd = trail and trail.cwd == vim.fn.getcwd() and trail.bufs[buf]
  if cwd then
    if cwd ~= trail.cwd then
      switch(trail, cwd)
    end
  elseif vim.bo[buf].filetype == "markdown" then
    M.follow(from)
  end
end

return M
