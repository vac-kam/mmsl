local map = function(mode, lhs, rhs, desc)
    vim.keymap.set(mode, lhs, rhs, { silent = true, desc = desc })
end

local ok_conform, conform = pcall(require, "conform")
if ok_conform then
    conform.setup({
        formatters_by_ft = {
            lua = { "stylua" },
            javascript = { "prettierd", "eslint_d" },
            javascriptreact = { "prettierd", "eslint_d" },
            typescript = { "prettierd", "eslint_d" },
            typescriptreact = { "prettierd", "eslint_d" },
            json = { "prettierd" },
            jsonc = { "prettierd" },
            yaml = { "prettierd" },
            html = { "prettierd" },
            css = { "prettierd" },
            scss = { "prettierd" },
            markdown = { "prettierd" },
            nix = { "nixfmt" },
            go = { "gofmt" },
        },
    })

    map({ "n", "v" }, "<leader>f", function()
        conform.format({ async = true, lsp_format = "fallback" })
    end, "Format buffer / selection")
end
