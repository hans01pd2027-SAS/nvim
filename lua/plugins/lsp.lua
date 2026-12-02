----------------------------------------------------------------------
-- Shared Rust Analyzer settings
----------------------------------------------------------------------

local rust_settings = {
	["rust-analyzer"] = {
		cargo = {
			allTargets = true,
			features = {},

			buildScripts = {
				enable = true,
			},

			autoreload = true,
		},

		procMacro = {
			enable = true,
		},

		checkOnSave = true,

		check = {
			command = "clippy",
			allTargets = true,
			workspace = true,
		},

		diagnostics = {
			enable = true,
			experimental = {
				enable = false,
			},
		},

		completion = {
			autoimport = {
				enable = true,
			},

			autoAwait = {
				enable = true,
			},

			autoIter = {
				enable = true,
			},

			autoDyn = {
				enable = true,
			},

			autoself = {
				enable = true,
			},

			callable = {
				snippets = "fill_arguments",
			},

			fullFunctionSignatures = {
				enable = true,
			},

			postfix = {
				enable = true,
			},

			addColonsToModule = true,
			addSemicolonToUnit = true,
		},

		imports = {
			granularity = {
				group = "module",
			},

			prefix = "crate",
		},

		assist = {
			emitMustUse = true,
		},

		inlayHints = {
			bindingModeHints = {
				enable = true,
			},

			chainingHints = {
				enable = true,
			},

			closingBraceHints = {
				enable = true,
				minLines = 25,
			},

			closureCaptureHints = {
				enable = true,
			},

			closureReturnTypeHints = {
				enable = "always",
			},

			closureStyle = "impl_fn",

			discriminantHints = {
				enable = "fieldless",
			},

			expressionAdjustmentHints = {
				enable = "reborrow",
				hideOutsideUnsafe = false,
			},

			lifetimeElisionHints = {
				enable = "skip_trivial",
				useParameterNames = true,
			},

			parameterHints = {
				enable = true,
			},

			typeHints = {
				enable = true,
				hideClosureInitialization = false,
				hideNamedConstructor = false,
			},

			genericParameterHints = {
				const = {
					enable = true,
				},

				lifetime = {
					enable = true,
				},

				type = {
					enable = true,
				},
			},

			implicitSizedBoundHints = {
				enable = true,
			},

			impliedDynTraitHints = {
				enable = true,
			},

			implicitDrops = {
				enable = true,
			},

			maxLength = 40,
		},

		hover = {
			actions = {
				enable = true,

				implementations = {
					enable = true,
				},

				references = {
					enable = true,
				},

				run = {
					enable = true,
				},

				debug = {
					enable = true,
				},

				gotoTypeDef = {
					enable = true,
				},
			},

			documentation = {
				enable = true,
			},

			links = {
				enable = true,
			},
		},

		lens = {
			enable = true,

			run = {
				enable = true,
			},

			debug = {
				enable = true,
			},

			implementations = {
				enable = true,
			},

			references = {
				adt = {
					enable = true,
				},

				enumVariant = {
					enable = true,
				},

				method = {
					enable = true,
				},

				trait = {
					enable = true,
				},
			},
		},

		rustfmt = {
			extraArgs = {},
		},

		semanticHighlighting = {
			strings = {
				enable = true,
			},
		},
	},
}

----------------------------------------------------------------------
-- Plugin specifications
----------------------------------------------------------------------

return {
	------------------------------------------------------------------
	-- General LSP
	------------------------------------------------------------------

	{
		"neovim/nvim-lspconfig",

		lazy = false,

		dependencies = {
			"saghen/blink.cmp",

			{
				"mason-org/mason.nvim",
				opts = {
					PATH = "prepend",
				},
			},

			"mason-org/mason-lspconfig.nvim",
		},

		config = function()
			----------------------------------------------------------
			-- General settings
			----------------------------------------------------------

			vim.opt.winborder = "rounded"
			vim.opt.signcolumn = "yes"
			vim.opt.updatetime = 250

			local capabilities =
				require("blink.cmp").get_lsp_capabilities()

			vim.lsp.config("*", {
				capabilities = capabilities,
			})

			----------------------------------------------------------
			-- Zig toolchain
			----------------------------------------------------------

			local zig_root = vim.fn.expand(
				"~/.local/zig-aarch64-linux-0.17.1"
			)

			local zig_exe = zig_root .. "/zig"
			local zig_lib = zig_root .. "/lib"

			-- Fall back to the Zig executable on PATH.
			if vim.fn.executable(zig_exe) ~= 1 then
				local path_zig = vim.fn.exepath("zig")

				if path_zig ~= "" then
					zig_exe = path_zig
					zig_root = vim.fs.dirname(path_zig)
					zig_lib = nil
				end
			end

			----------------------------------------------------------
			-- Diagnostics
			----------------------------------------------------------

			local virtual_text_options = {
				spacing = 4,
				source = "if_many",
				prefix = "●",
			}

			vim.diagnostic.config({
				virtual_text = virtual_text_options,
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

			----------------------------------------------------------
			-- Autocommand groups
			----------------------------------------------------------

			local function augroup(name)
				return vim.api.nvim_create_augroup(
					"UserLsp" .. name,
					{ clear = true }
				)
			end

			local attach_group = augroup("Attach")
			local highlight_group = augroup("Highlight")
			local format_group = augroup("Format")
			local codelens_group = augroup("CodeLens")
			local folding_group = augroup("Folding")
			----------------------------------------------------------------------
			-- Rust Analyzer attachment recovery
			----------------------------------------------------------------------

			local rust_recovery_group = augroup("RustRecovery")

			local function ensure_rust_attached(buf)
				if not vim.api.nvim_buf_is_valid(buf)
					or not vim.api.nvim_buf_is_loaded(buf)
				then
					return
				end

				if vim.bo[buf].filetype ~= "rust"
					or vim.bo[buf].buftype ~= ""
				then
					return
				end

				local filename = vim.api.nvim_buf_get_name(buf)

				if filename == "" or not vim.uv.fs_stat(filename) then
					return
				end

				for _, client in ipairs(vim.lsp.get_clients({
					bufnr = buf,
				})) do
					if client.name == "rust-analyzer"
						or client.name == "rust_analyzer"
					then
						return
					end
				end

				vim.api.nvim_buf_call(buf, function()
					if vim.fn.exists(":RustAnalyzer") == 2 then
						vim.cmd("RustAnalyzer start")
					end
				end)
			end

			vim.api.nvim_create_autocmd({
				"BufNewFile",
				"BufReadPost",
				"BufEnter",
				"BufWritePost",
			}, {
				group = rust_recovery_group,
				pattern = "*.rs",

				callback = function(args)
					local buf = args.buf

					if vim.b[buf].rust_recovery_pending then
						return
					end

					vim.b[buf].rust_recovery_pending = true

					vim.defer_fn(function()
						if not vim.api.nvim_buf_is_valid(buf) then
							return
						end

						vim.b[buf].rust_recovery_pending = nil
						ensure_rust_attached(buf)
					end, 1000)
				end,
			})

			----------------------------------------------------------
			-- Capability helpers
			----------------------------------------------------------

			local function clients(buf)
				return vim.lsp.get_clients({
					bufnr = buf,
				})
			end

			local function supports(buf, method, excluded_id)
				for _, client in ipairs(clients(buf)) do
					if client.id ~= excluded_id
						and client:supports_method(method, buf)
					then
						return true
					end
				end

				return false
			end

			local function clear_autocmds(group, buf)
				vim.api.nvim_clear_autocmds({
					group = group,
					buffer = buf,
				})
			end

			----------------------------------------------------------
			-- Formatting
			----------------------------------------------------------

			local excluded_filetypes = {
				php = true,
				c = true,
				cpp = true,
			}

			local preferred_formatters = {
				lua = "lua_ls",
				python = "ruff",
				rust = "rust-analyzer",
				go = "gopls",
				zig = "zls",
				nix = "nil_ls",
				haskell = "hls",

				javascript = "ts_ls",
				javascriptreact = "ts_ls",
				typescript = "ts_ls",
				typescriptreact = "ts_ls",

				json = "jsonls",
				jsonc = "jsonls",
				css = "cssls",
				html = "html",

				yaml = "yamlls",
				toml = "taplo",
				sh = "bashls",
			}

			local function get_formatter(buf, method)
				method = method or "textDocument/formatting"

				local preferred =
					preferred_formatters[vim.bo[buf].filetype]

				local fallback

				for _, client in ipairs(clients(buf)) do
					if client:supports_method(method, buf) then
						local matches = client.name == preferred

						if vim.bo[buf].filetype == "rust" then
							matches = matches
								or client.name == "rust_analyzer"
						end

						if matches then
							return client
						end

						fallback = fallback or client
					end
				end

				return fallback
			end

			local function visual_range()
				local first = vim.fn.getpos("v")
				local last = vim.fn.getpos(".")

				local start_pos = {
					first[2],
					math.max(first[3] - 1, 0),
				}

				local end_pos = {
					last[2],
					math.max(last[3] - 1, 0),
				}

				if start_pos[1] > end_pos[1]
					or (
						start_pos[1] == end_pos[1]
						and start_pos[2] > end_pos[2]
					)
				then
					start_pos, end_pos = end_pos, start_pos
				end

				local mode = vim.fn.mode()

				if mode == "V" then
					start_pos[2] = 0

					local line = vim.api.nvim_buf_get_lines(
						0,
						end_pos[1] - 1,
						end_pos[1],
						false
					)[1] or ""

					end_pos[2] = #line
				end

				return {
					start = start_pos,
					["end"] = end_pos,
				}
			end

			local function format(buf, async, range, quiet)
				if not vim.api.nvim_buf_is_valid(buf) then
					return
				end

				local method = range
					and "textDocument/rangeFormatting"
					or "textDocument/formatting"

				local client = get_formatter(buf, method)

				if not client then
					if not quiet then
						vim.notify(
							"No compatible LSP formatter available",
							vim.log.levels.WARN
						)
					end

					return
				end

				vim.lsp.buf.format({
					bufnr = buf,
					id = client.id,
					async = async,
					timeout_ms = 5000,
					range = range,
				})
			end

			----------------------------------------------------------
			-- Format-on-save
			----------------------------------------------------------

			local function setup_formatting(buf)
				clear_autocmds(format_group, buf)

				if excluded_filetypes[vim.bo[buf].filetype] then
					return
				end

				vim.api.nvim_create_autocmd("BufWritePre", {
					group = format_group,
					buffer = buf,

					callback = function()
						if vim.b[buf].disable_autoformat
							or vim.g.disable_autoformat
						then
							return
						end

						format(buf, false, nil, true)
					end,
				})
			end

			----------------------------------------------------------
			-- CodeLens compatibility
			----------------------------------------------------------

			local function refresh_codelens(buf)
				if not vim.api.nvim_buf_is_valid(buf) then
					return
				end

				if vim.lsp.codelens.refresh then
					vim.lsp.codelens.refresh({
						bufnr = buf,
					})
				elseif vim.lsp.codelens.enable then
					vim.lsp.codelens.enable(false, {
						bufnr = buf,
					})

					vim.lsp.codelens.enable(true, {
						bufnr = buf,
					})
				end
			end

			local function setup_codelens(buf)
				if not supports(buf, "textDocument/codeLens") then
					return
				end

				if vim.lsp.codelens.enable then
					vim.lsp.codelens.enable(true, {
						bufnr = buf,
					})

					return
				end

				clear_autocmds(codelens_group, buf)

				vim.api.nvim_create_autocmd({
					"BufEnter",
					"InsertLeave",
					"BufWritePost",
				}, {
					group = codelens_group,
					buffer = buf,

					callback = function()
						refresh_codelens(buf)
					end,
				})

				refresh_codelens(buf)
			end

			----------------------------------------------------------
			-- Reference highlighting
			----------------------------------------------------------

			local function setup_highlighting(buf)
				clear_autocmds(highlight_group, buf)

				if not supports(
						buf,
						"textDocument/documentHighlight"
					) then
					return
				end

				vim.api.nvim_create_autocmd({
					"CursorHold",
					"CursorHoldI",
				}, {
					group = highlight_group,
					buffer = buf,

					callback = function()
						vim.lsp.buf.document_highlight()
					end,
				})

				vim.api.nvim_create_autocmd({
					"CursorMoved",
					"CursorMovedI",
					"BufLeave",
				}, {
					group = highlight_group,
					buffer = buf,

					callback = function()
						vim.lsp.buf.clear_references()
					end,
				})
			end

			----------------------------------------------------------
			-- LSP folding
			----------------------------------------------------------

			local function setup_folding(buf)
				if not vim.lsp.foldexpr then
					return
				end

				if not supports(
						buf,
						"textDocument/foldingRange"
					) then
					return
				end

				for _, win in ipairs(vim.fn.win_findbuf(buf)) do
					if vim.api.nvim_win_is_valid(win) then
						vim.wo[win].foldmethod = "expr"
						vim.wo[win].foldexpr =
						"v:lua.vim.lsp.foldexpr()"

						vim.wo[win].foldlevel = 99
					end
				end
			end

			vim.api.nvim_create_autocmd("BufWinEnter", {
				group = folding_group,

				callback = function(args)
					setup_folding(args.buf)
				end,
			})

			----------------------------------------------------------
			-- General buffer-local keymaps
			----------------------------------------------------------

			local function setup_keymaps(buf)
				local function map(mode, lhs, rhs, desc)
					vim.keymap.set(mode, lhs, rhs, {
						buffer = buf,
						silent = true,
						desc = "LSP: " .. desc,
					})
				end

				------------------------------------------------------
				-- Documentation
				------------------------------------------------------

				-- Rust hover is owned by after/ftplugin/rust.lua.
				if vim.bo[buf].filetype ~= "rust" then
					map("n", "K", function()
						vim.lsp.buf.hover({
							border = "rounded",
							max_width = 90,
							max_height = 30,
						})
					end, "Hover documentation")
				end

				local function signature()
					vim.lsp.buf.signature_help({
						border = "rounded",
						max_width = 90,
						max_height = 24,
					})
				end

				map("n", "gs", signature, "Signature help")
				map("i", "<C-k>", signature, "Signature help")

				------------------------------------------------------
				-- Navigation
				------------------------------------------------------

				map("n", "gd",
					vim.lsp.buf.definition,
					"Go to definition")

				map("n", "gD",
					vim.lsp.buf.declaration,
					"Go to declaration")

				map("n", "gi",
					vim.lsp.buf.implementation,
					"Go to implementation")

				map("n", "go",
					vim.lsp.buf.type_definition,
					"Go to type definition")

				map("n", "gr",
					vim.lsp.buf.references,
					"Find references")

				------------------------------------------------------
				-- Diagnostics
				------------------------------------------------------

				map("n", "gl",
					vim.diagnostic.open_float,
					"Show diagnostic")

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

				map("n", "[e", function()
					vim.diagnostic.jump({
						count = -1,
						severity = vim.diagnostic.severity.ERROR,
						float = true,
					})
				end, "Previous error")

				map("n", "]e", function()
					vim.diagnostic.jump({
						count = 1,
						severity = vim.diagnostic.severity.ERROR,
						float = true,
					})
				end, "Next error")

				map("n", "<leader>dq",
					vim.diagnostic.setqflist,
					"Workspace diagnostics")

				map("n", "<leader>dl",
					vim.diagnostic.setloclist,
					"Buffer diagnostics")

				map("n", "<leader>dt", function()
					local enabled = vim.diagnostic.is_enabled({
						bufnr = buf,
					})

					vim.diagnostic.enable(not enabled, {
						bufnr = buf,
					})
				end, "Toggle diagnostics")

				map("n", "<leader>dv", function()
					local config = vim.diagnostic.config()

					vim.diagnostic.config({
						virtual_text = config.virtual_text
							and false
							or virtual_text_options,
					})
				end, "Toggle virtual text")

				map("n", "<leader>da", function()
					local config = vim.diagnostic.config()

					vim.diagnostic.config({
						virtual_lines = not config.virtual_lines,
					})
				end, "Toggle virtual lines")

				------------------------------------------------------
				-- Refactoring
				------------------------------------------------------

				map("n", "<F2>",
					vim.lsp.buf.rename,
					"Rename symbol")

				map("n", "<F3>", function()
					format(buf, true)
				end, "Format buffer")

				map("x", "<F3>", function()
					format(buf, true, visual_range())
				end, "Format selection")

				map({ "n", "x" }, "<F4>",
					vim.lsp.buf.code_action,
					"Code action")

				map({ "n", "x" }, "<leader>ca",
					vim.lsp.buf.code_action,
					"Code action")

				map("n", "<leader>tf", function()
					vim.b[buf].disable_autoformat =
						not vim.b[buf].disable_autoformat

					vim.notify(
						"Autoformat: " ..
						(
							vim.b[buf].disable_autoformat
							and "disabled"
							or "enabled"
						)
					)
				end, "Toggle format-on-save")

				------------------------------------------------------
				-- Symbols
				------------------------------------------------------

				map("n", "<leader>ls",
					vim.lsp.buf.document_symbol,
					"Document symbols")

				map("n", "<leader>lS", function()
					vim.ui.input({
						prompt = "Workspace symbol: ",
					}, function(query)
						if query and query ~= "" then
							vim.lsp.buf.workspace_symbol(query)
						end
					end)
				end, "Workspace symbols")

				------------------------------------------------------
				-- Hierarchy
				------------------------------------------------------

				map("n", "<leader>li",
					vim.lsp.buf.incoming_calls,
					"Incoming calls")

				map("n", "<leader>lo",
					vim.lsp.buf.outgoing_calls,
					"Outgoing calls")

				if vim.lsp.buf.typehierarchy then
					map("n", "<leader>lt", function()
						vim.lsp.buf.typehierarchy("subtypes")
					end, "Subtypes")

					map("n", "<leader>lT", function()
						vim.lsp.buf.typehierarchy("supertypes")
					end, "Supertypes")
				end

				------------------------------------------------------
				-- Inlay hints
				------------------------------------------------------

				map("n", "<leader>ih", function()
					if not supports(
							buf,
							"textDocument/inlayHint"
						) then
						return
					end

					local enabled =
						vim.lsp.inlay_hint.is_enabled({
							bufnr = buf,
						})

					vim.lsp.inlay_hint.enable(
						not enabled,
						{ bufnr = buf }
					)
				end, "Toggle inlay hints")

				------------------------------------------------------
				-- CodeLens
				------------------------------------------------------

				map("n", "<leader>cl", function()
					if supports(buf, "textDocument/codeLens") then
						vim.lsp.codelens.run()
					end
				end, "Run CodeLens")

				map("n", "<leader>cr", function()
					refresh_codelens(buf)
				end, "Refresh CodeLens")

				------------------------------------------------------
				-- Semantic highlighting
				------------------------------------------------------

				if vim.lsp.semantic_tokens.force_refresh then
					map("n", "<leader>sr", function()
						vim.lsp.semantic_tokens.force_refresh(buf)
					end, "Refresh semantic tokens")
				end

				------------------------------------------------------
				-- Document colors
				------------------------------------------------------

				if vim.lsp.document_color then
					map("n", "<leader>lc", function()
						vim.lsp.document_color.color_presentation()
					end, "Color presentation")
				end

				------------------------------------------------------
				-- Native completion fallback
				------------------------------------------------------

				map("i", "<C-x><C-o>", "<C-x><C-o>",
					"Native LSP completion")
			end

			----------------------------------------------------------
			-- LSP attachment
			----------------------------------------------------------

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

					-- Ruff handles linting and formatting.
					-- Basedpyright handles Python documentation.
					if client.name == "ruff" then
						client.server_capabilities.hoverProvider =
							false
					end

					-- Reinstall buffer-local mappings on every attachment.
					setup_keymaps(buf)
					setup_formatting(buf)

					--------------------------------------------------
					-- Native completion fallback
					--------------------------------------------------

					vim.bo[buf].omnifunc =
					"v:lua.vim.lsp.omnifunc"

					--------------------------------------------------
					-- Inlay hints
					--------------------------------------------------

					if client:supports_method(
							"textDocument/inlayHint",
							buf
						) then
						vim.lsp.inlay_hint.enable(true, {
							bufnr = buf,
						})
					end

					--------------------------------------------------
					-- Advanced LSP features
					--------------------------------------------------

					setup_highlighting(buf)
					setup_codelens(buf)
					setup_folding(buf)

					if vim.lsp.document_color
						and client:supports_method(
							"textDocument/documentColor",
							buf
						)
					then
						vim.lsp.document_color.enable(true, {
							bufnr = buf,
						})
					end
				end,
			})

			----------------------------------------------------------
			-- LSP detachment
			----------------------------------------------------------

			vim.api.nvim_create_autocmd("LspDetach", {
				group = attach_group,

				callback = function(args)
					local buf = args.buf
					local detached_id = args.data.client_id

					if not vim.api.nvim_buf_is_valid(buf) then
						return
					end

					if not supports(
							buf,
							"textDocument/documentHighlight",
							detached_id
						) then
						clear_autocmds(highlight_group, buf)

						vim.api.nvim_buf_call(
							buf,
							vim.lsp.buf.clear_references
						)
					end

					if not supports(
							buf,
							"textDocument/inlayHint",
							detached_id
						) then
						vim.lsp.inlay_hint.enable(false, {
							bufnr = buf,
						})
					end

					if not supports(
							buf,
							"textDocument/codeLens",
							detached_id
						) then
						clear_autocmds(codelens_group, buf)

						if vim.lsp.codelens.enable then
							vim.lsp.codelens.enable(false, {
								bufnr = buf,
							})
						elseif vim.lsp.codelens.clear then
							vim.lsp.codelens.clear(
								detached_id,
								buf
							)
						end
					end

					if vim.lsp.document_color
						and not supports(
							buf,
							"textDocument/documentColor",
							detached_id
						)
					then
						vim.lsp.document_color.enable(false, {
							bufnr = buf,
						})
					end

					vim.schedule(function()
						if not vim.api.nvim_buf_is_valid(buf) then
							return
						end

						if #clients(buf) == 0 then
							clear_autocmds(format_group, buf)
						end
					end)
				end,
			})

			----------------------------------------------------------
			-- ZLS settings
			----------------------------------------------------------

			local zls_settings = {
				zig_exe_path = zig_exe,

				enable_build_on_save = true,
				warn_style = false,
				enable_snippets = true,
			}

			if zig_lib
				and vim.fn.isdirectory(zig_lib) == 1
			then
				zls_settings.zig_lib_path = zig_lib
			end

			local zls_env = {
				PATH = zig_root
					.. ":"
					.. (vim.env.PATH or ""),
			}

			if zls_settings.zig_lib_path then
				zls_env.ZIG_LIB_DIR = zig_lib
			end

			----------------------------------------------------------
			-- Language servers
			----------------------------------------------------------

			local servers = {
				------------------------------------------------------
				-- Lua
				------------------------------------------------------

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
								keywordSnippet = "Replace",
							},

							hint = {
								enable = true,
								arrayIndex = "Disable",
								paramName = "All",
								paramType = true,
								semicolon = "Disable",
								setType = true,
							},

							codeLens = {
								enable = true,
							},

							telemetry = {
								enable = false,
							},
						},
					},
				},

				------------------------------------------------------
				-- C / C++
				------------------------------------------------------

				clangd = {
					cmd = {
						"/usr/bin/clangd",

						"--background-index",
						"--clang-tidy",
						"--completion-style=detailed",
						"--header-insertion=iwyu",
						"--function-arg-placeholders",
					},

					capabilities = {
						offsetEncoding = { "utf-16" },
					},

					init_options = {
						clangdFileStatus = true,
					},
				},
				------------------------------------------------------
				-- Zig
				------------------------------------------------------

				zls = {
					cmd = { "zls" },
					cmd_env = zls_env,

					filetypes = {
						"zig",
						"zir",
					},

					root_markers = {
						"build.zig",
						"build.zig.zon",
						".git",
					},

					settings = {
						zls = zls_settings,
					},
				},

				------------------------------------------------------
				-- Python
				------------------------------------------------------

				basedpyright = {
					settings = {
						basedpyright = {
							analysis = {
								typeCheckingMode = "standard",
								diagnosticMode = "openFilesOnly",

								autoImportCompletions = true,
								autoSearchPaths = true,
								useLibraryCodeForTypes = true,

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

				------------------------------------------------------
				-- Go
				------------------------------------------------------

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

							usePlaceholders = true,
							completeUnimported = true,
						},
					},
				},

				------------------------------------------------------
				-- JavaScript / TypeScript
				------------------------------------------------------

				ts_ls = {
					settings = {
						completions = {
							completeFunctionCalls = true,
						},

						typescript = {
							inlayHints = {
								includeInlayParameterNameHints =
								"all",

								includeInlayParameterNameHintsWhenArgumentMatchesName =
									false,

								includeInlayFunctionParameterTypeHints =
									true,

								includeInlayVariableTypeHints =
									true,

								includeInlayPropertyDeclarationTypeHints =
									true,

								includeInlayFunctionLikeReturnTypeHints =
									true,

								includeInlayEnumMemberValueHints =
									true,
							},
						},

						javascript = {
							inlayHints = {
								includeInlayParameterNameHints =
								"all",

								includeInlayFunctionParameterTypeHints =
									true,

								includeInlayVariableTypeHints =
									true,

								includeInlayFunctionLikeReturnTypeHints =
									true,
							},
						},
					},
				},

				------------------------------------------------------
				-- PHP
				------------------------------------------------------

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

				------------------------------------------------------
				-- Web
				------------------------------------------------------

				html = {},
				cssls = {},
				jsonls = {},

				------------------------------------------------------
				-- Shell
				------------------------------------------------------

				bashls = {},

				------------------------------------------------------
				-- Configuration
				------------------------------------------------------

				yamlls = {},
				taplo = {},

				------------------------------------------------------
				-- Build systems
				------------------------------------------------------

				cmake = {},

				------------------------------------------------------
				-- Documentation
				------------------------------------------------------

				texlab = {},
				marksman = {},

				------------------------------------------------------
				-- Docker
				------------------------------------------------------

				dockerls = {},
				docker_compose_language_service = {},
			}

			----------------------------------------------------------
			-- Optional language servers
			----------------------------------------------------------

			local optional_servers = {
				c3_lsp = {
					cmd = { "c3-lsp" },

					filetypes = { "c3" },

					root_markers = {
						"project.json",
						".git",
					},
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
					cmd = {
						"templ",
						"lsp",
					},
				},
			}

			----------------------------------------------------------
			-- Additional filetypes
			----------------------------------------------------------

			vim.filetype.add({
				extension = {
					c3 = "c3",
					d = "d",
					templ = "templ",
				},
			})

			----------------------------------------------------------
			-- Register server configurations
			----------------------------------------------------------

			for name, config in pairs(servers) do
				vim.lsp.config(name, config)
			end

			for name, config in pairs(optional_servers) do
				vim.lsp.config(name, config)
			end

			----------------------------------------------------------
			-- Mason installation management
			----------------------------------------------------------

			require("mason-lspconfig").setup({
				ensure_installed = {
					"lua_ls",
					"basedpyright",
					"ruff",
					"gopls",
					"ts_ls",
					"intelephense",
					"html",
					"cssls",
					"jsonls",
					"bashls",
					"yamlls",
					"taplo",
					"cmake",
					"texlab",
					"marksman",
					"dockerls",
					"docker_compose_language_service",
				},

				-- Native LSP below owns server activation.
				-- Rustaceanvim exclusively owns Rust Analyzer.
				automatic_enable = false,
			})

			----------------------------------------------------------
			-- Enable language servers
			----------------------------------------------------------

			for name, _ in pairs(servers) do
				if name == "zls" then
					if vim.fn.executable(zig_exe) ~= 1 then
						vim.notify(
							"ZLS: Zig executable not found: "
							.. zig_exe,
							vim.log.levels.WARN
						)
					elseif vim.fn.executable("zls") ~= 1 then
						vim.notify(
							"ZLS: install a version matching Zig",
							vim.log.levels.WARN
						)
					else
						vim.lsp.enable("zls")
					end
				else
					vim.lsp.enable(name)
				end
			end

			for name, config in pairs(optional_servers) do
				if vim.fn.executable(config.cmd[1]) == 1 then
					vim.lsp.enable(name)
				end
			end

			----------------------------------------------------------
			-- Prevent duplicate Rust Analyzer instances
			----------------------------------------------------------

			vim.lsp.enable("rust_analyzer", false)

			----------------------------------------------------------
			-- Custom commands
			----------------------------------------------------------

			local function command(name, callback, desc)
				vim.api.nvim_create_user_command(
					name,
					callback,
					{
						desc = desc,
						force = true,
					}
				)
			end

			command("LspInfo", function()
				vim.cmd("checkhealth vim.lsp")
			end, "Show LSP information")

			command("LspLog", function()
				vim.cmd.edit(
					vim.lsp.log.get_filename()
				)
			end, "Open LSP log")

			command("LspCapabilities", function()
				for _, client in ipairs(clients(0)) do
					vim.print({
						name = client.name,
						capabilities =
							client.server_capabilities,
					})
				end
			end, "Inspect LSP capabilities")

			command("LspSettings", function()
				for _, client in ipairs(clients(0)) do
					vim.print({
						name = client.name,
						cmd = client.config.cmd,
						root_dir = client.config.root_dir,
						settings = client.config.settings,
					})
				end
			end, "Inspect LSP settings")

			command("LspStatus", function()
				local result = {}

				for _, client in ipairs(clients(0)) do
					result[#result + 1] = {
						id = client.id,
						name = client.name,
						initialized = client.initialized,
						root = client.root_dir,

						completion = client:supports_method(
							"textDocument/completion",
							0
						),

						formatting = client:supports_method(
							"textDocument/formatting",
							0
						),

						hover = client:supports_method(
							"textDocument/hover",
							0
						),

						diagnostics = client.server_capabilities
							.diagnosticProvider ~= nil,
					}
				end

				vim.print({
					filetype = vim.bo.filetype,
					clients = result,
					diagnostic_count = #vim.diagnostic.get(0),
					diagnostics_enabled =
						vim.diagnostic.is_enabled({
							bufnr = 0,
						}),
				})
			end, "Inspect current buffer LSP status")

			command("LspFormat", function()
				format(
					vim.api.nvim_get_current_buf(),
					true
				)
			end, "Format current buffer")

			command("FormatDisable", function()
				vim.b.disable_autoformat = true
			end, "Disable buffer autoformat")

			command("FormatEnable", function()
				vim.b.disable_autoformat = false
			end, "Enable buffer autoformat")

			command("ZigInfo", function()
				vim.print({
					configured_executable = zig_exe,
					configured_library = zig_lib,
					path_executable = vim.fn.exepath("zig"),
					zls_executable = vim.fn.exepath("zls"),
				})

				if vim.fn.executable(zig_exe) ~= 1 then
					vim.notify(
						"Configured Zig executable does not exist",
						vim.log.levels.ERROR
					)

					return
				end

				local commands = {
					{ zig_exe, "version" },
					{ zig_exe, "env" },
					{ "zls",   "--version" },
				}

				for _, cmd in ipairs(commands) do
					if vim.fn.executable(cmd[1]) == 1 then
						vim.system(cmd, {
							text = true,
							timeout = 5000,
						}, function(result)
							vim.schedule(function()
								vim.print({
									command = cmd,
									exit_code = result.code,
									stdout = result.stdout,
									stderr = result.stderr,
								})
							end)
						end)
					end
				end
			end, "Inspect Zig and ZLS toolchain")
		end,
	},

	------------------------------------------------------------------
	-- Rustaceanvim
	------------------------------------------------------------------

	{
		"mrcjkb/rustaceanvim",

		lazy = false,

		dependencies = {
			"neovim/nvim-lspconfig",
			"saghen/blink.cmp",
			"mfussenegger/nvim-dap",
		},

		init = function()
			vim.g.rustaceanvim = {
				tools = {
					test_executor = "background",

					code_actions = {
						ui_select_fallback = true,
					},
				},

				server = {
					capabilities = require(
						"blink.cmp"
					).get_lsp_capabilities(),

					-- Use Fedora-managed Rust Analyzer.
					auto_attach = true,

					cmd = { "/usr/bin/rust-analyzer" },

					default_settings = rust_settings,

					on_attach = function(_, buf)
						local function map(lhs, rhs, desc)
							vim.keymap.set("n", lhs, rhs, {
								buffer = buf,
								silent = true,
								desc = "Rust: " .. desc,
							})
						end

						local function rust_cmd(...)
							local args = { ... }

							return function()
								vim.cmd.RustLsp(args)
							end
						end

						----------------------------------------------
						-- Rust documentation
						----------------------------------------------

						-- K is registered by after/ftplugin/rust.lua.

						map(
							"<leader>re",
							rust_cmd("explainError"),
							"Explain error"
						)

						map(
							"<leader>rd",
							rust_cmd("renderDiagnostic"),
							"Render diagnostic"
						)

						----------------------------------------------
						-- Cargo execution
						----------------------------------------------

						map(
							"<leader>rr",
							rust_cmd("runnables"),
							"Cargo runnables"
						)

						map(
							"<leader>rc",
							rust_cmd("run"),
							"Run current target"
						)

						map(
							"<leader>rt",
							rust_cmd("testables"),
							"Run tests"
						)

						map(
							"<leader>rT",
							rust_cmd("relatedTests"),
							"Related tests"
						)

						map("<leader>rR", function()
							vim.cmd.RustLsp({
								"runnables",
								bang = true,
							})
						end, "Repeat last runnable")

						----------------------------------------------
						-- Debugging
						----------------------------------------------

						map(
							"<leader>rb",
							rust_cmd("debuggables"),
							"Debug targets"
						)

						map(
							"<leader>rB",
							rust_cmd("debug"),
							"Debug current target"
						)

						----------------------------------------------
						-- Code actions and macros
						----------------------------------------------

						map(
							"<leader>ra",
							rust_cmd("codeAction"),
							"Rust code actions"
						)

						map(
							"<leader>rm",
							rust_cmd("expandMacro"),
							"Expand macro"
						)

						map(
							"<leader>rp",
							rust_cmd("rebuildProcMacros"),
							"Rebuild procedural macros"
						)

						----------------------------------------------
						-- Compiler internals
						----------------------------------------------

						map(
							"<leader>rh",
							rust_cmd("view", "hir"),
							"View HIR"
						)

						map(
							"<leader>ri",
							rust_cmd("view", "mir"),
							"View MIR"
						)

						map(
							"<leader>rs",
							rust_cmd("syntaxTree"),
							"View syntax tree"
						)

						----------------------------------------------
						-- Navigation
						----------------------------------------------

						map(
							"<leader>ru",
							rust_cmd("moveItem", "up"),
							"Move item up"
						)

						map(
							"<leader>rj",
							rust_cmd("moveItem", "down"),
							"Move item down"
						)

						map("<leader>rl", function()
							vim.cmd("RustAnalyzer restart")
						end, "Restart Rust Analyzer")

						----------------------------------------------
						-- Grouped Rust code actions
						----------------------------------------------

						vim.keymap.set(
							"n",
							"<leader>ca",
							rust_cmd("codeAction"),
							{
								buffer = buf,
								silent = true,
								desc = "Rust: Code actions",
							}
						)
					end,
				},

				dap = {
					autoload_configurations = true,
				},
			}
		end,
	},

	------------------------------------------------------------------
	-- Debug Adapter Protocol
	------------------------------------------------------------------

	{
		"mfussenegger/nvim-dap",

		dependencies = {
			"nvim-neotest/nvim-nio",
			"rcarriga/nvim-dap-ui",
			"theHamsta/nvim-dap-virtual-text",
		},

		config = function()
			local dap = require("dap")
			local dapui = require("dapui")

			dapui.setup({})

			require("nvim-dap-virtual-text").setup({
				enabled = true,
				enabled_commands = true,

				highlight_changed_variables = true,
				highlight_new_as_changed = false,

				show_stop_reason = true,
				commented = false,

				only_first_definition = true,
				all_references = false,

				clear_on_continue = false,
			})

			----------------------------------------------------------
			-- Breakpoint appearance
			----------------------------------------------------------

			vim.fn.sign_define("DapBreakpoint", {
				text = "●",
				texthl = "DiagnosticError",
			})

			vim.fn.sign_define("DapBreakpointCondition", {
				text = "◆",
				texthl = "DiagnosticWarn",
			})

			vim.fn.sign_define("DapBreakpointRejected", {
				text = "✘",
				texthl = "DiagnosticError",
			})

			vim.fn.sign_define("DapStopped", {
				text = "▶",
				texthl = "DiagnosticOk",
				linehl = "Visual",
			})

			----------------------------------------------------------
			-- Automatic debugger UI
			----------------------------------------------------------

			dap.listeners.after.event_initialized[
			"user_dapui"
			] = function()
				dapui.open()
			end

			dap.listeners.before.event_terminated[
			"user_dapui"
			] = function()
				dapui.close()
			end

			dap.listeners.before.event_exited[
			"user_dapui"
			] = function()
				dapui.close()
			end

			----------------------------------------------------------
			-- Debugging keymaps
			----------------------------------------------------------

			local function map(lhs, rhs, desc)
				vim.keymap.set("n", lhs, rhs, {
					silent = true,
					desc = "Debug: " .. desc,
				})
			end

			map("<F5>", dap.continue, "Continue")
			map("<F6>", dap.pause, "Pause")
			map("<F7>", dap.step_into, "Step into")
			map("<F8>", dap.step_over, "Step over")
			map("<F9>", dap.toggle_breakpoint, "Breakpoint")
			map("<F10>", dap.step_out, "Step out")
			map("<F12>", dap.terminate, "Terminate")

			map("<leader>db",
				dap.toggle_breakpoint,
				"Toggle breakpoint")

			map("<leader>dB", function()
				vim.ui.input({
					prompt = "Breakpoint condition: ",
				}, function(condition)
					if condition and condition ~= "" then
						dap.set_breakpoint(condition)
					end
				end)
			end, "Conditional breakpoint")

			map("<leader>dC",
				dap.clear_breakpoints,
				"Clear breakpoints")

			map("<leader>du",
				dapui.toggle,
				"Toggle debugger UI")

			map("<leader>dr",
				dap.repl.toggle,
				"Toggle debugger REPL")

			map("<leader>de", function()
				dapui.eval()
			end, "Evaluate expression")

			map("<leader>dp",
				dap.run_last,
				"Repeat debugging")

			map("<leader>dx",
				dap.terminate,
				"Terminate debugger")
		end,
	},

	------------------------------------------------------------------
	-- Cargo.toml dependency management
	------------------------------------------------------------------

	{
		"saecki/crates.nvim",

		event = {
			"BufRead Cargo.toml",
			"BufNewFile Cargo.toml",
		},

		opts = {
			completion = {
				crates = {
					enabled = true,
				},
			},

			lsp = {
				enabled = true,

				actions = true,
				completion = true,
				hover = true,
			},
		},

		config = function(_, opts)
			local crates = require("crates")

			crates.setup(opts)

			vim.api.nvim_create_autocmd("FileType", {
				pattern = "toml",

				callback = function(args)
					if vim.fn.fnamemodify(
							vim.api.nvim_buf_get_name(args.buf),
							":t"
						) ~= "Cargo.toml" then
						return
					end

					local function map(lhs, rhs, desc)
						vim.keymap.set("n", lhs, rhs, {
							buffer = args.buf,
							silent = true,
							desc = "Cargo: " .. desc,
						})
					end

					map("<leader>ct",
						crates.toggle,
						"Toggle crate information")

					map("<leader>cv",
						crates.show_versions_popup,
						"Available versions")

					map("<leader>cf",
						crates.show_features_popup,
						"Available features")

					map("<leader>cd",
						crates.show_dependencies_popup,
						"Dependencies")

					map("<leader>cu",
						crates.update_crate,
						"Update crate")

					map("<leader>cU",
						crates.upgrade_crate,
						"Upgrade crate")

					map("<leader>cA",
						crates.upgrade_all_crates,
						"Upgrade all crates")

					map("<leader>ch",
						crates.open_homepage,
						"Crate homepage")

					map("<leader>cD",
						crates.open_documentation,
						"Crate documentation")

					map("<leader>cR",
						crates.open_repository,
						"Crate repository")
				end,
			})
		end,
	},
}
