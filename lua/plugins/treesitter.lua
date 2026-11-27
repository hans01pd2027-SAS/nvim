return {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    build = ":TSUpdate",

    dependencies = {
        "windwp/nvim-ts-autotag",
    },

    config = function()
        local treesitter = require("nvim-treesitter")

        local languages = {
            "lua",
            "tsx",
            "typescript",
            "php",
            "vim",
            "vimdoc",
            "markdown",
            "markdown_inline",
            "query",
            "c",
        }

        treesitter.install(languages)

        vim.api.nvim_create_autocmd("FileType", {
            group = vim.api.nvim_create_augroup(
                "TreesitterSetup", { clear = true }
            ),

            callback = function(args)
                local lang = vim.treesitter.language.get_lang(
                    vim.bo[args.buf].filetype
                )

                if not lang or not vim.tbl_contains(languages, lang) then
                    return
                end

                -- Syntax highlighting
                if not pcall(vim.treesitter.start, args.buf, lang) then
                    return
                end

                -- Indentation (when supported)
                if vim.treesitter.query.get(lang, "indents") then
                    vim.bo[args.buf].indentexpr =
                        "v:lua.require'nvim-treesitter'.indentexpr()"
                end
            end,
        })

        require("nvim-ts-autotag").setup({})
    end,
}
