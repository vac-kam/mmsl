local map = function(mode, lhs, rhs, desc)
    vim.keymap.set(mode, lhs, rhs, { silent = true, desc = desc })
end

-- gitsigns: in-buffer git decorations + blame
local ok_gitsigns, gitsigns = pcall(require, "gitsigns")
if ok_gitsigns then
    gitsigns.setup()

    map("n", "<leader>b", function()
        gitsigns.blame_line({ full = true })
    end, "Git blame line")
end

-- git-conflict: in-buffer merge-conflict navigation and resolution
local ok_conflict, conflict = pcall(require, "git-conflict")
if ok_conflict then
    conflict.setup({
        default_mappings = true, -- co/ct/cb/c0 for ours/theirs/both/none
        default_commands = true, -- :GitConflictListQf, :GitConflictRefresh, etc.
    })

    -- <leader>sc: list conflicts in current buffer via Telescope (quickfix picker
    -- backed by :GitConflictListQf). Falls back to plain quickfix if Telescope
    -- isn't available.
    map("n", "<leader>sc", function()
        vim.cmd("GitConflictListQf")
        local ok_telescope, builtin = pcall(require, "telescope.builtin")
        if ok_telescope then
            builtin.quickfix()
        else
            vim.cmd("copen")
        end
    end, "Conflicts in buffer")

    -- <leader>sC: project-wide files with unresolved conflicts via Telescope.
    map("n", "<leader>sC", function()
        local ok_telescope, builtin = pcall(require, "telescope.builtin")
        if not ok_telescope then
            vim.notify("Telescope not available", vim.log.levels.WARN)
            return
        end

        local handle = io.popen("git diff --name-only --diff-filter=U 2>/dev/null")
        if not handle then
            vim.notify("Failed to run git", vim.log.levels.ERROR)
            return
        end
        local out = handle:read("*a") or ""
        handle:close()

        local files = {}
        for line in out:gmatch("[^\r\n]+") do
            table.insert(files, line)
        end

        if #files == 0 then
            vim.notify("No unresolved conflicts", vim.log.levels.INFO)
            return
        end

        builtin.find_files({
            prompt_title = "Files with unresolved conflicts",
            cwd = vim.fn.systemlist("git rev-parse --show-toplevel")[1],
            search_dirs = files,
        })
    end, "Files with unresolved conflicts")
end
