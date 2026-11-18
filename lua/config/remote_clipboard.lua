------------------------------
-- remote session: clipboard to the connecting terminal
-- Not about this editor. When someone reaches this machine over ssh/mosh,
-- this is what hands their yanks back to the terminal they came from.
------------------------------
-- Yanks go out as OSC 52, which tmux and mosh relay to the terminal on the
-- other end, so a yank on a remote host lands in the local clipboard. Always
-- on: inside a tmux started on this machine nothing says we came over ssh,
-- and at the local terminal the same request just writes our own clipboard.
--
-- pbcopy keeps working alongside it, so sitting at this machine behaves as
-- before. Paste never asks the terminal -- mosh cannot answer an OSC 52 read,
-- so asking would hang; it reads pbpaste, or the last yank where there is none.
local osc52 = require("vim.ui.clipboard.osc52")
local native = vim.fn.executable("pbcopy") == 1

local function copy(reg)
  local send = osc52.copy(reg)
  return function(lines, regtype)
    if native then
      vim.fn.system("pbcopy", lines)
    end
    send(lines, regtype)
  end
end

local paste = native and { "pbpaste" }
  or function()
    return { vim.fn.split(vim.fn.getreg(""), "\n"), vim.fn.getregtype("") }
  end

vim.g.clipboard = {
  name = "OSC 52 + native",
  copy = { ["+"] = copy("+"), ["*"] = copy("*") },
  paste = { ["+"] = paste, ["*"] = paste },
}
