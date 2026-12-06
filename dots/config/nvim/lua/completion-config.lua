local ok_cmp, cmp = pcall(require, "cmp")
if ok_cmp then
    -- Helper: only act when the completion menu is visible, otherwise fall back.
    local when_visible = function(action)
        return cmp.mapping(function(fallback)
            if cmp.visible() then
                action()
            else
                fallback()
            end
        end, { "i", "s" })
    end

    cmp.setup({
        completion = {
            autocomplete = { require("cmp.types").cmp.TriggerEvent.TextChanged },
        },
        mapping = {
            -- Arrow keys navigate ONLY when the menu is open; otherwise normal cursor motion.
            ["<Down>"] = when_visible(function()
                cmp.select_next_item()
            end),
            ["<Up>"] = when_visible(function()
                cmp.select_prev_item()
            end),

            -- Confirm with Enter or Tab (only when menu is open and an item is selected)
            ["<CR>"] = when_visible(function()
                cmp.confirm({ select = false })
            end),
            ["<Tab>"] = when_visible(function()
                cmp.confirm({ select = true })
            end),

            -- Abort with Esc (only when menu is open; otherwise normal Esc to leave insert mode)
            ["<Esc>"] = when_visible(function()
                cmp.abort()
            end),

            -- Docs scroll with Ctrl + arrows (only useful when menu is visible)
            ["<C-Down>"] = cmp.mapping.scroll_docs(4),
            ["<C-Up>"] = cmp.mapping.scroll_docs(-4),
        },
        sources = cmp.config.sources({
            { name = "nvim_lsp" },
            { name = "path" },
            { name = "buffer" },
        }),
    })
end
