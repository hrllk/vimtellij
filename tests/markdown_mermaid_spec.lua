local test_file = debug.getinfo(1, "S").source:sub(2)
local repo_root = test_file:match("^(.*)/tests/")
package.path = repo_root .. "/lua/?.lua;" .. repo_root .. "/lua/?/init.lua;" .. package.path

local mermaid = require("config.markdown_mermaid")

local function assert_equal(actual, expected, message)
  if not vim.deep_equal(actual, expected) then
    error((message or "assertion failed") .. (" (expected %s, got %s)"):format(vim.inspect(expected), vim.inspect(actual)))
  end
end

-- block_at: finds the block around the cursor, with or without a space
local doc = { "text", "``` mermaid", "graph LR", "  A --> B", "```", "after" }
assert_equal(mermaid.block_at(doc, 3), { "graph LR", "  A --> B" }, "inside a spaced fence")
assert_equal(mermaid.block_at(doc, 1), nil, "before the block")
assert_equal(mermaid.block_at(doc, 6), nil, "after the block")
assert_equal(mermaid.block_at({ "```lua", "x", "```", "y" }, 2), nil, "other language")

-- diagram_type skips comments and front matter
assert_equal(mermaid.diagram_type({ "%% note", "", "sequenceDiagram", "A->>B: hi" }), "sequenceDiagram", "type")

-- prepare: rect boxes go, the messages inside and other blocks stay
local body, notes = mermaid.prepare({
  "sequenceDiagram",
  "rect rgb(240,240,255)",
  "  loop every 20s",
  "    A->>B: ping",
  "  end",
  "end",
  "A->>B: done",
})
assert_equal(body, { "sequenceDiagram", "  loop every 20s", "    A->>B: ping", "  end", "A->>B: done" }, "rect removed")
assert_equal(notes, { "rect 1개 제거" }, "rect note")

-- prepare: empty edge labels go
body, notes = mermaid.prepare({ "graph TD", "  a ---| | b" })
assert_equal(body, { "graph TD", "  a --- b" }, "empty label removed")
assert_equal(notes, { "빈 라벨 제거" }, "label note")

-- flipped: only horizontal graphs turn top-down
assert_equal(mermaid.flipped({ "graph LR", "A-->B" }), { "graph TD", "A-->B" }, "LR flipped")
assert_equal(mermaid.flipped({ "flowchart TD", "A-->B" }), nil, "TD untouched")
assert_equal(mermaid.flipped({ "sequenceDiagram" }), nil, "sequence untouched")

-- tidy: drops ANSI, blank edges and the shared margin
local lines, width = mermaid.tidy("\n\n    \27[31m┌─┐\27[0m\n    │A│\n      x\n\n")
assert_equal(lines, { "┌─┐", "│A│", "  x" }, "tidy lines")
assert_equal(width, 3, "tidy width")

print("markdown_mermaid_spec: ok")
