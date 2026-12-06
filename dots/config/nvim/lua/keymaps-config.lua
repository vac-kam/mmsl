local map = function(mode, lhs, rhs, desc)
    vim.keymap.set(mode, lhs, rhs, { silent = true, desc = desc })
end

-- Better window navigation
map("n", "<C-h>", "<C-w>h", "Move to left window")
map("n", "<C-l>", "<C-w>l", "Move to right window")
map("n", "<C-j>", "<C-w>j", "Move to lower window")
map("n", "<C-k>", "<C-w>k", "Move to upper window")
map("n", "<C-Left>", "<C-w>h", "Move to left window")
map("n", "<C-Right>", "<C-w>l", "Move to right window")
map("n", "<C-Down>", "<C-w>j", "Move to lower window")
map("n", "<C-Up>", "<C-w>k", "Move to upper window")

-- Stay in indent mode
map("v", "<", "<gv", "Indent left")
map("v", ">", ">gv", "Indent right")

-- Move lines up/down
map("v", "J", ":m '>+1<CR>gv=gv", "Move selection down")
map("v", "K", ":m '<-2<CR>gv=gv", "Move selection up")

-- Keep cursor centered on search
map("n", "n", "nzzzv", "Next match centered")
map("n", "N", "Nzzzv", "Prev match centered")

-- Clear search highlight
map("n", "<Esc>", "<cmd>nohlsearch<CR>", "Clear search highlight")

-- Save / quit
map("n", "<leader>w", "<cmd>w<CR>", "Save")
map("n", "<leader>q", "<cmd>q<CR>", "Quit window")
map("n", "<leader>Q", "<cmd>qa!<CR>", "Force quit all")

-- Paste in visual mode without overwriting the unnamed register
map("v", "<leader>p", [["_dP]], "Paste without yanking selection")

-- UI toggles
-- Cycle line numbers: both → relative only → off → both ...
map("n", "<leader>un", function()
    if vim.wo.number and vim.wo.relativenumber then
        vim.wo.number = true
        vim.wo.relativenumber = false
    elseif vim.wo.number and not vim.wo.relativenumber then
        vim.wo.number = false
        vim.wo.relativenumber = false
    else
        vim.wo.number = true
        vim.wo.relativenumber = true
    end
end, "Toggle line numbers")

map("n", "<leader>uw", function()
    vim.wo.wrap = not vim.wo.wrap
end, "Toggle wrap")

map("n", "<leader>us", function()
    vim.wo.spell = not vim.wo.spell
end, "Toggle spell check")
