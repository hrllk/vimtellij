-- Declare the path where lazy will clone plugin code
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"

-- Check to see if lazy itself has been cloned, if not clone it into the lazy.nvim directory
if not (vim.uv or vim.loop).fs_stat(lazypath) then
	vim.fn.system({
		"git",
		"clone",
		"--filter=blob:none",
		"https://github.com/folke/lazy.nvim.git",
		"--branch=stable", -- latest stable release
		lazypath,
	})
end

-- Add the path to the lazy plugin repositories to the vim runtime path
vim.opt.rtp:prepend(lazypath)

-- Declare a few options for lazy
local opts = {
	change_detection = {
		-- Don't notify us every time a change is made to the configuration
		notify = false,
	},
	checker = {
		-- Automatically check for package updates
		enabled = true,
		-- Don't spam us with notification every time there is an update available
		notify = false,
	},
}

-- Load the options from the config/options.lua file
require("config.options")
-- Hand yanks back to the terminal of whoever connected over ssh/mosh
require("config.remote_clipboard")
-- Load user-defined theme overrides
require("config.theme")
-- Load the keymaps from the config/keymaps.lua file.
-- This has to run before lazy.setup() below. keymaps.lua sets vim.g.mapleader,
-- and lazy.nvim registers every spec's `keys` entries as lazy-load triggers
-- during setup, resolving "<leader>" against whatever mapleader is at that
-- moment. Move this after setup and the five specs that declare <leader>
-- mappings bind against the default backslash instead, with no error.
require("config.keymaps")
-- Load the auto commands from the config/autocmds.lua file
require("config.autocmds")



-- require("ftplugin")
-- Setup lazy, this should always be last.
-- Import root specs and each feature directory explicitly.
require("lazy").setup({
  { import = "plugins" },
  { import = "plugins.ai" },
  { import = "plugins.editor" },
  { import = "plugins.git" },
  { import = "plugins.lsp" },
  { import = "plugins.ui" },
}, opts)
