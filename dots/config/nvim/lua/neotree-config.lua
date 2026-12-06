local map = function(mode, lhs, rhs, desc)
    vim.keymap.set(mode, lhs, rhs, { silent = true, desc = desc })
end

local ok_neotree, neotree = pcall(require, "neo-tree")
if ok_neotree then
    neotree.setup({
        filesystem = {
            filtered_items = {
                visible = true,
                hide_dotfiles = false,
                hide_gitignored = false,
            },
        },
    })

    map("n", "<leader>nt", "<cmd>Neotree toggle<CR>", "Toggle Neotree")
end
