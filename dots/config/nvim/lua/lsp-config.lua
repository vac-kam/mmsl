-- Native vim.lsp.config — Neovim 0.11+
-- nvim-lspconfig provides server-specific configs, vim.lsp.enable activates them

local capabilities = vim.lsp.protocol.make_client_capabilities()
local ok_cmp_lsp, cmp_lsp = pcall(require, "cmp_nvim_lsp")
if ok_cmp_lsp then
    capabilities = cmp_lsp.default_capabilities(capabilities)
end

vim.api.nvim_create_autocmd("LspAttach", {
    callback = function(args)
        local bmap = function(mode, lhs, rhs, desc)
            vim.keymap.set(mode, lhs, rhs, { buffer = args.buf, silent = true, desc = desc })
        end

        -- Telescope-backed pickers for multi-result LSP queries; fall back to
        -- plain LSP if Telescope isn't available.
        local ok_telescope, builtin = pcall(require, "telescope.builtin")
        local references = ok_telescope and builtin.lsp_references or vim.lsp.buf.references
        local implementation = ok_telescope and builtin.lsp_implementations or vim.lsp.buf.implementation

        bmap("n", "gd", vim.lsp.buf.definition, "Go to definition")
        bmap("n", "gr", references, "References")
        bmap("n", "gi", implementation, "Go to implementation")
        bmap("n", "<leader>rn", vim.lsp.buf.rename, "Rename")
        bmap("n", "<leader>ca", vim.lsp.buf.code_action, "Code action")
        bmap("n", "<leader>gf", function()
            vim.lsp.buf.format({ async = true })
        end, "Format (LSP)")
        bmap("n", "[d", function()
            vim.diagnostic.jump({ count = -1, float = true })
        end, "Prev diagnostic")
        bmap("n", "]d", function()
            vim.diagnostic.jump({ count = 1, float = true })
        end, "Next diagnostic")
    end,
})

-- TypeScript / JavaScript
vim.lsp.config("ts_ls", { capabilities = capabilities })

-- Lua
vim.lsp.config("lua_ls", {
    capabilities = capabilities,
    settings = {
        Lua = {
            runtime = { version = "LuaJIT" },
            workspace = {
                checkThirdParty = false,
                library = vim.api.nvim_get_runtime_file("", true),
            },
            diagnostics = { globals = { "vim" } },
            telemetry = { enable = false },
        },
    },
})

-- Nix
vim.lsp.config("nixd", { capabilities = capabilities })

-- Golang
vim.lsp.config("gopls", { capabilities = capabilities })

-- OpenSCAD
vim.lsp.config("openscad_lsp", { capabilities = capabilities })

vim.lsp.enable({ "ts_ls", "lua_ls", "nixd", "gopls", "openscad_lsp" })
