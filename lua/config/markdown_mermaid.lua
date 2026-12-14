------------------------------
-- Mermaid as text, on request
-- Draw the ```mermaid block under the cursor with mmdflux (`brew install
-- mmdflux` from the kevinswiber/mmdflux tap) and show it in a centered
-- overlay. Text instead of a picture: it needs no graphics protocol, so it
-- reads the same in any terminal, inside tmux, and over ssh.
--
-- Text cannot be scaled down like a picture. To fit the overlay, the block is
-- redrawn with less spacing and, for a left-to-right graph, top-down, and the
-- first layout that fits is kept. Whatever still overflows scrolls.
--
-- mmdflux draws flowchart/graph, sequence, state and class diagrams. Others,
-- erDiagram, gitGraph, gantt and the like, get a pointer to :MarkdownPreview.
------------------------------
local M = {}

M.opts = {
  -- share of the editor the overlay may take, width and height
  ratio = { 0.9, 0.8 },
}

local supported = {
  flowchart = true,
  graph = true,
  sequenceDiagram = true,
  stateDiagram = true,
  ["stateDiagram-v2"] = true,
  classDiagram = true,
}

local tight = { "--node-spacing", "1", "--rank-spacing", "1", "--edge-spacing", "1", "--cluster-ranksep", "1" }

---Lines between the fences of the ```mermaid block holding `row`, or nil.
---Accepts "``` mermaid" with a space, which some notes use.
---@param lines string[]
---@param row integer 1-based
---@return string[]?
function M.block_at(lines, row)
  local s
  for i = row, 1, -1 do
    if lines[i]:match("^%s*```%s*mermaid") then
      s = i
      break
    end
    if i < row and lines[i]:match("^%s*```") then
      return nil
    end
  end
  if not s then
    return nil
  end
  for i = s + 1, #lines do
    if lines[i]:match("^%s*```") then
      return row <= i and vim.list_slice(lines, s + 1, i - 1) or nil
    end
  end
end

local function header_index(body)
  for i, l in ipairs(body) do
    local s = vim.trim(l)
    if s ~= "" and not s:match("^%%%%") and not s:match("^%-%-%-") then
      return i
    end
  end
end

---@param body string[]
---@return string? keyword such as "flowchart" or "sequenceDiagram"
function M.diagram_type(body)
  local i = header_index(body)
  return i and vim.trim(body[i]):match("^(%S+)") or nil
end

---Rewrite what mmdflux rejects but can draw without:
---  `rect rgb(...)` blocks in a sequence diagram (the box and its `end` go,
---  the messages inside stay), and empty edge labels such as `---| |`.
---@param body string[]
---@return string[] body, string[] notes what was dropped
function M.prepare(body)
  local out, notes, stack, rects, emptied = {}, {}, {}, 0, false
  local sequence = M.diagram_type(body) == "sequenceDiagram"
  for _, l in ipairs(body) do
    local s = vim.trim(l)
    local keep = true
    if sequence then
      local kw = s:match("^(%a+)")
      if kw == "rect" then
        table.insert(stack, true)
        rects = rects + 1
        keep = false
      elseif kw and vim.tbl_contains({ "loop", "alt", "opt", "par", "critical", "break", "box" }, kw) then
        table.insert(stack, false)
      elseif s == "end" and #stack > 0 then
        keep = not table.remove(stack)
      end
    end
    if keep then
      local cleaned, n = l:gsub("|%s*|", "")
      emptied = emptied or n > 0
      table.insert(out, cleaned)
    end
  end
  if rects > 0 then
    table.insert(notes, ("rect %d개 제거"):format(rects))
  end
  if emptied then
    table.insert(notes, "빈 라벨 제거")
  end
  return out, notes
end

---`graph LR` / `flowchart RL` turned top-down, or nil when not horizontal.
---@param body string[]
---@return string[]?
function M.flipped(body)
  local i = header_index(body)
  if not i then
    return nil
  end
  local kw, dir = vim.trim(body[i]):match("^(%a+)%s+(%u%u)")
  if not (kw == "graph" or kw == "flowchart") or not (dir == "LR" or dir == "RL") then
    return nil
  end
  local copy = vim.deepcopy(body)
  copy[i] = copy[i]:gsub(dir, "TD", 1)
  return copy
end

---Strip ANSI codes, blank lines at both ends and the shared left margin;
---mmdflux pads some layouts with hundreds of leading spaces.
---@param text string
---@return string[] lines, integer width
function M.tidy(text)
  local out = vim.split((text:gsub("\27%[[%d;]*m", "")), "\n")
  while #out > 0 and vim.trim(out[1]) == "" do
    table.remove(out, 1)
  end
  while #out > 0 and vim.trim(out[#out]) == "" do
    table.remove(out)
  end
  local margin = math.huge
  for _, l in ipairs(out) do
    if vim.trim(l) ~= "" then
      margin = math.min(margin, #l:match("^ *"))
    end
  end
  local width = 0
  for i, l in ipairs(out) do
    if margin ~= math.huge and margin > 0 then
      out[i] = l:sub(margin + 1)
    end
    width = math.max(width, vim.fn.strdisplaywidth(out[i]))
  end
  return out, width
end

local function render(body, extra)
  local file = vim.fn.tempname() .. ".mmd"
  vim.fn.writefile(body, file)
  local args = vim.list_extend({ "mmdflux", "--color", "off" }, extra)
  table.insert(args, file)
  local r = vim.system(args, { text = true }):wait()
  vim.fn.delete(file)
  local lines, width = M.tidy(r.code == 0 and r.stdout or r.stderr)
  return { lines = lines, width = width, height = #lines, code = r.code }
end

-- Loosest layout first; keep the first that fits. Failing that, prefer one
-- that fits the width, since scrolling down beats scrolling sideways.
local function render_fit(body, max_w, max_h)
  local attempts = { { "기본", body, {} }, { "간격축소", body, tight } }
  local td = M.flipped(body)
  if td then
    vim.list_extend(attempts, { { "TD", td, {} }, { "TD+간격축소", td, tight } })
  end
  local best
  for _, a in ipairs(attempts) do
    local res = render(a[2], a[3])
    res.label = a[1]
    if res.code ~= 0 then
      return res -- the source itself is wrong; another layout will not help
    end
    if res.width <= max_w and res.height <= max_h then
      return res
    end
    if not best then
      best = res
    else
      local fa, fb = res.width <= max_w, best.width <= max_w
      if fa ~= fb and fa or (fa == fb and res.width * res.height < best.width * best.height) then
        best = res
      end
    end
  end
  return best
end

function M.open()
  if vim.fn.executable("mmdflux") == 0 then
    return vim.notify("mmdflux가 없습니다: brew install kevinswiber/mmdflux/mmdflux", vim.log.levels.WARN)
  end
  local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
  local body = M.block_at(lines, vim.api.nvim_win_get_cursor(0)[1])
  if not body then
    return vim.notify("커서가 mermaid 블록 안에 있지 않습니다", vim.log.levels.WARN)
  end
  local kind = M.diagram_type(body) or "?"
  if not supported[kind] then
    return vim.notify(("%s는 텍스트로 그릴 수 없습니다: :MarkdownPreview로 보세요"):format(kind), vim.log.levels.INFO)
  end

  local cols, rows = vim.o.columns, vim.o.lines - vim.o.cmdheight - 1
  local max_w = math.floor(cols * M.opts.ratio[1]) - 2 -- border
  local max_h = math.floor(rows * M.opts.ratio[2]) - 2
  local prepared, notes = M.prepare(body)
  local res = render_fit(prepared, max_w, max_h)
  if res.code ~= 0 then
    return vim.notify("mmdflux: " .. table.concat(res.lines, "\n"), vim.log.levels.ERROR)
  end

  local w = math.max(math.min(res.width, max_w), 30)
  local h = math.max(math.min(res.height, max_h), 1)
  local fits = res.width <= max_w and res.height <= max_h
  local title = { kind, res.label }
  vim.list_extend(title, notes)
  if not fits then
    table.insert(title, ("%dx%d, 스크롤"):format(res.width, res.height))
  end

  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, res.lines)
  vim.bo[buf].modifiable = false
  vim.bo[buf].bufhidden = "wipe"
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    row = math.floor((rows - h - 2) / 2),
    col = math.floor((cols - w - 2) / 2),
    width = w,
    height = h,
    style = "minimal",
    border = "rounded",
    title = " " .. table.concat(title, " · ") .. " ",
    title_pos = "center",
  })
  vim.wo[win].wrap = false
  for _, key in ipairs({ "q", "<Esc>" }) do
    vim.keymap.set("n", key, "<cmd>close<cr>", { buffer = buf, nowait = true })
  end
end

return M
