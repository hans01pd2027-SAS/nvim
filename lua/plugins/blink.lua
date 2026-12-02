
return {
    "saghen/blink.cmp",

    version = "1.*",

    dependencies = {
        "rafamadriz/friendly-snippets",
    },

    opts = {
        keymap = {
            preset = "default",

            ["<C-space>"] = {
                "show",
                "show_documentation",
                "hide_documentation",
            },

            ["<C-e>"] = {
                "hide",
                "fallback",
            },

            ["<CR>"] = {
                "accept",
                "fallback",
            },

            ["<Tab>"] = {
                "snippet_forward",
                "select_next",
                "fallback",
            },

            ["<S-Tab>"] = {
                "snippet_backward",
                "select_prev",
                "fallback",
            },

            ["<C-n>"] = {
                "select_next",
                "fallback",
            },

            ["<C-p>"] = {
                "select_prev",
                "fallback",
            },

            ["<C-b>"] = {
                "scroll_documentation_up",
                "fallback",
            },

            ["<C-f>"] = {
                "scroll_documentation_down",
                "fallback",
            },
        },

        appearance = {
            nerd_font_variant = "mono",
        },

        completion = {
            list = {
                selection = {
                    preselect = true,
                    auto_insert = false,
                },
            },

            accept = {
                auto_brackets = {
                    enabled = true,
                },
            },

            menu = {
                border = "rounded",
                auto_show = true,

                draw = {
                    columns = {
                        {
                            "kind_icon",
                            "label",
                            "label_description",
                            gap = 1,
                        },
                        {
                            "kind",
                        },
                    },
                },
            },

            documentation = {
                auto_show = true,
                auto_show_delay_ms = 200,

                window = {
                    border = "rounded",
                    max_width = 80,
                    max_height = 25,
                },
            },

            ghost_text = {
                enabled = true,
            },
        },

        signature = {
            enabled = true,

            window = {
                border = "rounded",
            },
        },

        snippets = {
            preset = "default",
        },

        sources = {
            default = {
                "lsp",
                "path",
                "snippets",
                "buffer",
            },

            providers = {
                lsp = {
                    name = "LSP",
                    module = "blink.cmp.sources.lsp",
                    score_offset = 4,
                },

                snippets = {
                    name = "Snippets",
                    module = "blink.cmp.sources.snippets",
                    score_offset = 2,
                },
            },
        },

        fuzzy = {
            implementation = "prefer_rust_with_warning",
        },

        cmdline = {
            enabled = true,
        },
    },

    opts_extend = {
        "sources.default",
    },
}

