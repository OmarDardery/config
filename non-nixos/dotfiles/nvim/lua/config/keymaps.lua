-- Ergonomic navigation and editing keymaps on top of LazyVim defaults.
local map = vim.keymap.set

-- Keep cursor centered during half-page jumps and search cycling.
map("n", "<C-d>", "<C-d>zz", { desc = "Half-page down (centered)" })
map("n", "<C-u>", "<C-u>zz", { desc = "Half-page up (centered)" })
map("n", "n", "nzzzv", { desc = "Next search result (centered)" })
map("n", "N", "Nzzzv", { desc = "Previous search result (centered)" })

-- Paste over visual selection without overwriting the yank register.
map("x", "<leader>p", [["_dP]], { desc = "Paste without clobbering yank" })
