
return {
    "saghen/blink.cmp",

    version = "1.*",

    event = {
        "InsertEnter",
        "CmdlineEnter",
    },

    dependencies = {
        "rafamadriz/friendly-snippets",
    },

    opts = {
        ----------------------------------------------------------------------
        -- Keymaps
        ----------------------------------------------------------------------

        keymap = {
            preset = "default",

            ["<C-Space>"] = {
                "show",
                "show_documentation",
                "hide_documentation",
            },

            ["<C-n>"] = {
                "select_next",
                "fallback",
            },

            ["<C-p>"] = {
                "select_prev",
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

            ["<CR>"] = {
                "accept",
                "fallback",
            },

            ["<C-y>"] = {
                "select_and_accept",
                "fallback",
            },

            ["<C-e>"] = {
                "hide",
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

            ["<C-k>"] = {
                "show_signature",
                "hide_signature",
                "fallback",
            },
        },

        ----------------------------------------------------------------------
        -- Appearance
        ----------------------------------------------------------------------

        appearance = {
            nerd_font_variant = "mono",
        },

        ----------------------------------------------------------------------
        -- Completion
        ----------------------------------------------------------------------

        completion = {
            trigger = {
                show_on_keyword = true,
                show_on_trigger_character = true,
            },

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
                auto_show = true,
                border = "rounded",

                draw = {
                    columns = {
                        {
                            "kind_icon",
                        },
                        {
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
                auto_show_delay_ms = 100,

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

        ----------------------------------------------------------------------
        -- Function signature help
        ----------------------------------------------------------------------

        signature = {
            enabled = true,

            window = {
                border = "rounded",
                show_documentation = true,
                max_width = 80,
                max_height = 20,
            },
        },

        ----------------------------------------------------------------------
        -- Completion sources
        ----------------------------------------------------------------------

        sources = {
            default = {
                "lazydev",
                "lsp",
                "path",
                "snippets",
                "buffer",
            },

            providers = {
                lazydev = {
                    name = "LazyDev",
                    module = "lazydev.integrations.blink",
                    score_offset = 100,
                },

                lsp = {
                    name = "LSP",
                    score_offset = 100,
                },

                snippets = {
                    name = "Snippets",
                    score_offset = 50,
                },

                path = {
                    name = "Path",
                    score_offset = 20,
                },

                buffer = {
                    name = "Buffer",
                    score_offset = -20,
                    min_keyword_length = 3,
                },
            },
        },

        ----------------------------------------------------------------------
        -- Fuzzy matching
        ----------------------------------------------------------------------

        fuzzy = {
            implementation = "lua",
        },

        ----------------------------------------------------------------------
        -- Command-line completion
        ----------------------------------------------------------------------

        cmdline = {
            enabled = true,

            keymap = {
                preset = "cmdline",

                ["<Tab>"] = {
                    "show",
                    "select_next",
                },

                ["<S-Tab>"] = {
                    "show",
                    "select_prev",
                },
            },

            completion = {
                menu = {
                    auto_show = true,
                },

                ghost_text = {
                    enabled = true,
                },

                list = {
                    selection = {
                        preselect = false,
                        auto_insert = true,
                    },
                },
            },
        },
    },
}

