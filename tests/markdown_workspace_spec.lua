local test_file = debug.getinfo(1, "S").source:sub(2)
local repo_root = vim.fs.normalize(vim.fn.fnamemodify(test_file, ":p:h:h"))
package.path = repo_root .. "/lua/?.lua;" .. repo_root .. "/lua/?/init.lua;" .. package.path

local notes = {}
vim.notify = function(msg) table.insert(notes, msg) end

local tmp = vim.fn.tempname()
vim.fn.mkdir(tmp, "p")
tmp = vim.uv.fs_realpath(tmp)

local function write(path, text)
  path = tmp .. "/" .. path
  vim.fn.mkdir(vim.fs.dirname(path), "p")
  vim.fn.writefile({ text or "" }, path)
end

for _, repo in ipairs({ "A", "B", "B/nested" }) do
  vim.fn.mkdir(tmp .. "/" .. repo .. "/.git", "p")
end
write("B/docs/b.md")
write("B/sub/s.md", "[b](../docs/b.md)")
write("B/nested/n.md")
write("marked/.marksman.toml")
write("marked/docs/m.md")
write("plain/p.md")

-- Follow a link with the real gd mapping, starting from `from` with cwd `cwd`.
local function gd(cwd, from, target)
  write(from, "[x](" .. target .. ")")
  notes = {}
  vim.cmd.cd(tmp .. "/" .. cwd)
  vim.cmd.edit(tmp .. "/" .. from)
  vim.cmd.source(repo_root .. "/ftplugin/markdown.lua")
  vim.api.nvim_win_set_cursor(0, { 1, 0 })
  vim.fn.maparg("gd", "n", false, true).callback()
end

local function check(message, cwd, file, note_count)
  local actual = { vim.fn.getcwd(), vim.api.nvim_buf_get_name(0), #notes }
  local expected = { tmp .. "/" .. cwd, tmp .. "/" .. file, note_count }
  if not vim.deep_equal(actual, expected) then
    error(("%s (expected %s, got %s)"):format(message, vim.inspect(expected), vim.inspect(actual)))
  end
end

gd("A", "A/a.md", "../B/docs/b.md")
check("another repository: switch", "B", "B/docs/b.md", 1)
local short = function(dir) return vim.fn.fnamemodify(tmp .. "/" .. dir, ":~") end
assert(notes[1] == ("workspace has changed from %s to %s"):format(short("A"), short("B")), notes[1])

gd("B/sub", "B/sub/s.md", "../docs/b.md")
check("same repository: keep the subfolder", "B/sub", "B/docs/b.md", 0)

gd("A", "A/a.md", "../B/nested/n.md")
check("nested repository: nearest .git", "B/nested", "B/nested/n.md", 1)

gd("A", "A/a.md", "../marked/docs/m.md")
check("no .git: .marksman.toml", "marked", "marked/docs/m.md", 1)

gd("A", "A/a.md", "../plain/p.md")
check("no marker: keep and say so", "A", "plain/p.md", 1)

gd("plain", "plain/q.md", "p.md")
check("no marker, inside cwd: keep quietly", "plain", "plain/p.md", 0)

-- Jumping back and forth over a switch takes the cwd along.
local jump = require("config.workspace").jump

gd("B/sub", "B/sub/s.md", "../../A/a.md")
check("switch before jumping", "A", "A/a.md", 1)
jump("<C-o>")
check("back: the exact cwd, not the repository root", "B/sub", "B/sub/s.md", 2)
jump("<C-i>")
check("forward: switch again", "A", "A/a.md", 3)

-- A jump that skips past the remembered buffers goes by the file's location.
write("B/docs/first.md")
vim.cmd.cd(tmp .. "/B")
vim.cmd.edit(tmp .. "/B/docs/first.md")
vim.bo.filetype = "markdown"
gd("B", "B/docs/second.md", "../../A/a.md")
vim.cmd.normal({ "2" .. vim.keycode("<C-o>"), bang = true })
vim.cmd.edit(tmp .. "/A/a.md")
vim.cmd.tcd(tmp .. "/A")
vim.keymap.set("n", "g[", function() jump("<C-o>") end)
notes = {}
vim.cmd.normal("g[")
check("location of the Markdown file", "B", "B/docs/first.md", 1)

-- A workspace without a marker is restored too.
gd("plain", "plain/q.md", "../B/docs/b.md")
check("leave a folder without a marker", "B", "B/docs/b.md", 1)
jump("<C-o>")
check("back to a folder without a marker", "plain", "plain/q.md", 2)

vim.fn.delete(tmp, "rf")
print("markdown_workspace_spec: ok")
