local map = function(mode, lhs, rhs, desc)
    vim.keymap.set(mode, lhs, rhs, { silent = true, desc = desc })
end

local ok_oil, oil = pcall(require, "oil")
if ok_oil then
    oil.setup({
        default_file_explorer = false,
        view_options = {
            show_hidden = true,
        },
    })

    map("n", "<leader>nn", "<cmd>Oil<CR>", "Oil file explorer")
end
