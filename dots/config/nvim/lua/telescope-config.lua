local map = function(mode, lhs, rhs, desc)
    vim.keymap.set(mode, lhs, rhs, { silent = true, desc = desc })
end

local ok_telescope, telescope = pcall(require, "telescope")
if ok_telescope then
    telescope.setup({
        defaults = {
            prompt_prefix = " ",
            selection_caret = ">",
            entry_prefix = "  ",
            path_display = { "smart" },
        },
    })

    local builtin = require("telescope.builtin")

    map("n", "<leader>sf", builtin.find_files,            "Find files")
    map("n", "<leader>sg", builtin.live_grep,             "Live grep")
    map("n", "<leader>sb", function()
        builtin.buffers({ sort_mru = true, ignore_current_buffer = true })
    end, "Buffers")
    map("n", "<leader>sr", builtin.resume,                "Resume last picker")
    map("n", "<leader>sd", builtin.diagnostics,           "Diagnostics")
    map("n", "<leader>sh", builtin.help_tags,             "Help tags")
    map("n", "<leader>sk", builtin.keymaps,               "Keymaps")
    map("n", "<leader>sx", builtin.commands,              "Commands")
    map("n", "<leader>ss", builtin.lsp_document_symbols,  "Document symbols")
    map("n", "<leader>sS", builtin.lsp_workspace_symbols, "Workspace symbols")
end
