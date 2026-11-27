return {
	"neovim/nvim-lspconfig",

	lazy = false,

	dependencies = {
		"saghen/blink.cmp",
		{
			"mason-org/mason.nvim",
			opts = {},
		},
	},

	config = function()
		----------------------------------------------------------------------
		-- General settings
		----------------------------------------------------------------------

		vim.opt.winborder = "rounded"
		vim.opt.signcolumn = "yes"
		vim.opt.updatetime = 250

		vim.lsp.config("*", {
			capabilities = require("blink.cmp").get_lsp_capabilities(),
		})

		----------------------------------------------------------------------
		-- Diagnostics
		----------------------------------------------------------------------

		vim.diagnostic.config({
			virtual_text = {
				spacing = 4,
				source = "if_many",
				prefix = "●",
			},

			virtual_lines = false,
			underline = true,
			severity_sort = true,
			update_in_insert = true,

			float = {
				style = "minimal",
				border = "rounded",
				source = "if_many",
				header = "",
				prefix = "",
			},

			signs = {
				text = {
					[vim.diagnostic.severity.ERROR] = "✘",
					[vim.diagnostic.severity.WARN]  = "▲",
					[vim.diagnostic.severity.HINT]  = "⚑",
					[vim.diagnostic.severity.INFO]  = "»",
				},
			},
		})

		----------------------------------------------------------------------
		-- Autocommand groups
		----------------------------------------------------------------------

		local attach_group = vim.api.nvim_create_augroup(
			"UserLspAttach", { clear = true }
		)

		local highlight_group = vim.api.nvim_create_augroup(
			"UserLspHighlight", { clear = true }
		)

		local format_group = vim.api.nvim_create_augroup(
			"UserLspFormat", { clear = true }
		)

		----------------------------------------------------------------------
		-- Formatting configuration
		----------------------------------------------------------------------

		local excluded_filetypes = {
			php = true,
			c = true,
			cpp = true,
		}

		local preferred_formatters = {
			lua = "lua_ls",
			python = "ruff",
			rust = "rust_analyzer",
			go = "gopls",
			zig = "zls",
			nix = "nil_ls",
			haskell = "hls",
			javascript = "ts_ls",
			typescript = "ts_ls",
			json = "jsonls",
			jsonc = "jsonls",
			css = "cssls",
			html = "html",
		}

		local function get_formatter(buf, method)
			local preferred = preferred_formatters[vim.bo[buf].filetype]
			local fallback

			method = method or "textDocument/formatting"

			for _, client in ipairs(vim.lsp.get_clients({
				bufnr = buf,
			})) do
				if client:supports_method(method, buf) then
					if client.name == preferred then
						return client
					end

					fallback = fallback or client
				end
			end

			return fallback
		end

		local function format(buf, async)
			local mode = vim.api.nvim_get_mode().mode
			local method = "textDocument/formatting"

			if mode == "v" or mode == "V" then
				method = "textDocument/rangeFormatting"
			end

			local client = get_formatter(buf, method)

			if not client then
				vim.notify(
					"No LSP formatter available",
					vim.log.levels.WARN
				)
				return
			end

			vim.lsp.buf.format({
				bufnr = buf,
				id = client.id,
				async = async,
				timeout_ms = 2000,
			})
		end

		----------------------------------------------------------------------
		-- LSP attachment
		----------------------------------------------------------------------

		vim.api.nvim_create_autocmd("LspAttach", {
			group = attach_group,

			callback = function(args)
				local buf = args.buf
				local client = vim.lsp.get_client_by_id(
					args.data.client_id
				)

				if not client then
					return
				end

				local function map(mode, lhs, rhs, desc)
					vim.keymap.set(mode, lhs, rhs, {
						buffer = buf,
						silent = true,
						desc = "LSP: " .. desc,
					})
				end

				--------------------------------------------------------------
				-- Documentation
				--------------------------------------------------------------

				map("n", "K", function()
					vim.lsp.buf.hover({
						border = "rounded",
						max_width = 80,
						max_height = 24,
					})
				end, "Hover documentation")

				map("n", "gs", function()
					vim.lsp.buf.signature_help({
						border = "rounded",
						max_width = 80,
						max_height = 24,
					})
				end, "Signature help")

				--------------------------------------------------------------
				-- Navigation
				--------------------------------------------------------------

				map("n", "gd", vim.lsp.buf.definition,
					"Go to definition")

				map("n", "gD", vim.lsp.buf.declaration,
					"Go to declaration")

				map("n", "gi", vim.lsp.buf.implementation,
					"Go to implementation")

				map("n", "go", vim.lsp.buf.type_definition,
					"Go to type definition")

				map("n", "gr", vim.lsp.buf.references,
					"Find references")

				--------------------------------------------------------------
				-- Diagnostics
				--------------------------------------------------------------

				map("n", "gl", vim.diagnostic.open_float,
					"Show diagnostics")

				map("n", "[d", function()
					vim.diagnostic.jump({
						count = -1,
						float = true,
					})
				end, "Previous diagnostic")

				map("n", "]d", function()
					vim.diagnostic.jump({
						count = 1,
						float = true,
					})
				end, "Next diagnostic")

				map("n", "<leader>dq", vim.diagnostic.setqflist,
					"Diagnostics quickfix list")

				map("n", "<leader>dl", vim.diagnostic.setloclist,
					"Buffer diagnostics")

				map("n", "<leader>dt", function()
					local enabled = vim.diagnostic.is_enabled({
						bufnr = buf,
					})

					vim.diagnostic.enable(not enabled, {
						bufnr = buf,
					})
				end, "Toggle diagnostics")

				--------------------------------------------------------------
				-- Refactoring
				--------------------------------------------------------------

				map("n", "<F2>", vim.lsp.buf.rename,
					"Rename symbol")

				map({ "n", "x" }, "<F3>", function()
					format(buf, true)
				end, "Format")

				map({ "n", "x" }, "<F4>", vim.lsp.buf.code_action,
					"Code action")

				map({ "n", "x" }, "<leader>ca",
					vim.lsp.buf.code_action,
					"Code action")

				--------------------------------------------------------------
				-- Symbols
				--------------------------------------------------------------

				map("n", "<leader>ls", vim.lsp.buf.document_symbol,
					"Document symbols")

				map("n", "<leader>lS", vim.lsp.buf.workspace_symbol,
					"Workspace symbols")

				--------------------------------------------------------------
				-- Inlay hints
				--------------------------------------------------------------

				if client:supports_method(
						"textDocument/inlayHint", buf
					) then
					vim.lsp.inlay_hint.enable(true, {
						bufnr = buf,
					})

					map("n", "<leader>ih", function()
						vim.lsp.inlay_hint.enable(
							not vim.lsp.inlay_hint.is_enabled({
								bufnr = buf,
							}),
							{ bufnr = buf }
						)
					end, "Toggle inlay hints")
				end

				--------------------------------------------------------------
				-- CodeLens
				--------------------------------------------------------------

				if client:supports_method(
						"textDocument/codeLens", buf
					) then
					map("n", "<leader>cl", vim.lsp.codelens.run,
						"Run CodeLens")

					map("n", "<leader>cr", function()
						vim.lsp.codelens.refresh({
							bufnr = buf,
						})
					end, "Refresh CodeLens")
				end

				--------------------------------------------------------------
				-- Reference highlighting
				--------------------------------------------------------------

				if client:supports_method(
						"textDocument/documentHighlight", buf
					) then
					vim.api.nvim_clear_autocmds({
						group = highlight_group,
						buffer = buf,
					})

					vim.api.nvim_create_autocmd({
						"CursorHold",
						"CursorHoldI",
					}, {
						group = highlight_group,
						buffer = buf,
						callback = vim.lsp.buf.document_highlight,
					})

					vim.api.nvim_create_autocmd({
						"CursorMoved",
						"CursorMovedI",
					}, {
						group = highlight_group,
						buffer = buf,
						callback = vim.lsp.buf.clear_references,
					})
				end

				--------------------------------------------------------------
				-- Format on save
				--------------------------------------------------------------

				vim.api.nvim_clear_autocmds({
					group = format_group,
					buffer = buf,
				})

				if not excluded_filetypes[vim.bo[buf].filetype] then
					vim.api.nvim_create_autocmd("BufWritePre", {
						group = format_group,
						buffer = buf,

						callback = function()
							local formatter = get_formatter(buf)

							if formatter
								and not formatter:supports_method(
									"textDocument/willSaveWaitUntil",
									buf
								)
							then
								format(buf, false)
							end
						end,
					})
				end
			end,
		})

		----------------------------------------------------------------------
		-- LSP detachment
		----------------------------------------------------------------------

		vim.api.nvim_create_autocmd("LspDetach", {
			group = attach_group,

			callback = function(args)
				local buf = args.buf
				local detached_id = args.data.client_id

				local has_clients = false
				local has_highlighter = false
				local has_inlay_hints = false

				for _, client in ipairs(vim.lsp.get_clients({
					bufnr = buf,
				})) do
					if client.id ~= detached_id then
						has_clients = true

						if client:supports_method(
								"textDocument/documentHighlight", buf
							) then
							has_highlighter = true
						end

						if client:supports_method(
								"textDocument/inlayHint", buf
							) then
							has_inlay_hints = true
						end
					end
				end

				if not has_highlighter then
					vim.api.nvim_clear_autocmds({
						group = highlight_group,
						buffer = buf,
					})

					vim.api.nvim_buf_call(
						buf,
						vim.lsp.buf.clear_references
					)
				end

				if not has_inlay_hints then
					vim.lsp.inlay_hint.enable(false, {
						bufnr = buf,
					})
				end

				if not has_clients then
					vim.api.nvim_clear_autocmds({
						group = format_group,
						buffer = buf,
					})
				end
			end,
		})

		----------------------------------------------------------------------
		-- Language servers
		----------------------------------------------------------------------

		local servers = {
			------------------------------------------------------------------
			-- Lua
			------------------------------------------------------------------

			lua_ls = {
				settings = {
					Lua = {
						runtime = {
							version = "LuaJIT",
						},

						diagnostics = {
							globals = { "vim" },
						},

						workspace = {
							checkThirdParty = false,
							library = {
								vim.env.VIMRUNTIME,
							},
						},

						completion = {
							callSnippet = "Replace",
						},

						hint = {
							enable = true,
							arrayIndex = "Disable",
							paramName = "All",
							paramType = true,
							semicolon = "Disable",
							setType = true,
						},

						telemetry = {
							enable = false,
						},
					},
				},
			},

			------------------------------------------------------------------
			-- C / C++
			------------------------------------------------------------------

			clangd = {
				cmd = {
					"clangd",
					"--background-index",
					"--clang-tidy",
					"--completion-style=detailed",
				},
			},

			------------------------------------------------------------------
			-- Rust
			------------------------------------------------------------------

			rust_analyzer = {
				settings = {
					["rust-analyzer"] = {
						cargo = {
							allFeatures = true,
						},

						check = {
							command = "clippy",
						},

						inlayHints = {
							bindingModeHints = {
								enable = true,
							},

							closureReturnTypeHints = {
								enable = "always",
							},

							lifetimeElisionHints = {
								enable = "skip_trivial",
							},

							parameterHints = {
								enable = true,
							},

							typeHints = {
								enable = true,
							},
						},
					},
				},
			},

			------------------------------------------------------------------
			-- Zig
			------------------------------------------------------------------

			zls = {
				settings = {
					zls = {
						enable_build_on_save = true,
						build_on_save_step = "install",
						warn_style = false,
						enable_snippets = true,
					},
				},
			},

			------------------------------------------------------------------
			-- Python
			------------------------------------------------------------------

			basedpyright = {
				settings = {
					basedpyright = {
						analysis = {
							typeCheckingMode = "standard",
							autoImportCompletions = true,
							autoSearchPaths = true,
							useLibraryCodeForTypes = true,
							diagnosticMode = "openFilesOnly",

							inlayHints = {
								variableTypes = true,
								callArgumentNames = true,
								functionReturnTypes = true,
								genericTypes = true,
							},
						},
					},
				},
			},

			ruff = {},

			------------------------------------------------------------------
			-- Go
			------------------------------------------------------------------

			gopls = {
				settings = {
					gopls = {
						staticcheck = true,

						analyses = {
							unusedparams = false,
							ST1000 = false,
							ST1003 = false,
						},

						hints = {
							assignVariableTypes = true,
							compositeLiteralFields = true,
							compositeLiteralTypes = true,
							constantValues = true,
							functionTypeParameters = true,
							parameterNames = true,
							rangeVariableTypes = true,
						},
					},
				},
			},

			------------------------------------------------------------------
			-- JavaScript / TypeScript
			------------------------------------------------------------------

			ts_ls = {
				settings = {
					completions = {
						completeFunctionCalls = true,
					},

					typescript = {
						inlayHints = {
							includeInlayParameterNameHints = "all",
							includeInlayParameterNameHintsWhenArgumentMatchesName = false,
							includeInlayFunctionParameterTypeHints = true,
							includeInlayVariableTypeHints = true,
							includeInlayPropertyDeclarationTypeHints = true,
							includeInlayFunctionLikeReturnTypeHints = true,
							includeInlayEnumMemberValueHints = true,
						},
					},

					javascript = {
						inlayHints = {
							includeInlayParameterNameHints = "all",
							includeInlayFunctionParameterTypeHints = true,
							includeInlayVariableTypeHints = true,
							includeInlayFunctionLikeReturnTypeHints = true,
						},
					},
				},
			},

			------------------------------------------------------------------
			-- PHP
			------------------------------------------------------------------

			intelephense = {
				settings = {
					intelephense = {
						files = {
							maxSize = 5000000,
						},

						telemetry = {
							enabled = false,
						},
					},
				},
			},

			------------------------------------------------------------------
			-- Web
			------------------------------------------------------------------

			html = {},
			cssls = {},
			jsonls = {},

			------------------------------------------------------------------
			-- Shell
			------------------------------------------------------------------

			bashls = {},

			------------------------------------------------------------------
			-- Configuration
			------------------------------------------------------------------

			yamlls = {},
			taplo = {},

			------------------------------------------------------------------
			-- Build systems
			------------------------------------------------------------------

			cmake = {},

			------------------------------------------------------------------
			-- Documentation
			------------------------------------------------------------------

			texlab = {},
			marksman = {},
		}

		----------------------------------------------------------------------
		-- Optional language servers
		----------------------------------------------------------------------

		-- These will only be enabled if their executables are available.

		local optional_servers = {
			c3_lsp = {
				cmd = { "c3-lsp" },
				filetypes = { "c3" },
				root_markers = { "project.json", ".git" },
			},

			serve_d = {
				cmd = { "serve-d" },
			},

			nil_ls = {
				cmd = { "nil" },

				settings = {
					["nil"] = {
						formatting = {
							command = { "alejandra" },
						},
					},
				},
			},

			hls = {
				cmd = {
					"haskell-language-server-wrapper",
					"--lsp",
				},

				settings = {
					haskell = {
						formattingProvider = "fourmolu",

						plugin = {
							semanticTokens = {
								globalOn = false,
							},
						},
					},
				},
			},

			templ = {
				cmd = { "templ", "lsp" },
			},
		}

		----------------------------------------------------------------------
		-- Additional filetypes
		----------------------------------------------------------------------

		vim.filetype.add({
			extension = {
				c3 = "c3",
				d = "d",
				templ = "templ",
			},
		})

		----------------------------------------------------------------------
		-- Register and enable language servers
		----------------------------------------------------------------------

		for name, config in pairs(servers) do
			vim.lsp.config(name, config)
			vim.lsp.enable(name)
		end

		for name, config in pairs(optional_servers) do
			if vim.fn.executable(config.cmd[1]) == 1 then
				vim.lsp.config(name, config)
				vim.lsp.enable(name)
			end
		end

		----------------------------------------------------------------------
		-- Custom commands
		----------------------------------------------------------------------

		vim.api.nvim_create_user_command("LspInfo", function()
			vim.cmd("checkhealth vim.lsp")
		end, {
			desc = "Show LSP information",
			force = true,
		})

		vim.api.nvim_create_user_command("LspLog", function()
			vim.cmd.edit(vim.lsp.log.get_filename())
		end, {
			desc = "Open LSP log",
			force = true,
		})
	end,
}
