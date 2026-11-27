return {
	"mason-org/mason-lspconfig.nvim",

	lazy = false,

	dependencies = {
		{
			"mason-org/mason.nvim",

			opts = {
				PATH = "prepend",

				ui = {
					border = "rounded",

					icons = {
						package_installed = "✓",
						package_pending = "➜",
						package_uninstalled = "✗",
					},
				},
			},
		},

		"neovim/nvim-lspconfig",
	},

	opts = {
		ensure_installed = {
			-- Systems programming
			"rust_analyzer",
			"zls",

			-- Scripting
			"lua_ls",
			"basedpyright",
			"ruff",
			"bashls",

			-- Web development
			"ts_ls",
			"html",
			"cssls",
			"jsonls",
			"intelephense",

			-- Go
			"gopls",

			-- Configuration
			"yamlls",
			"taplo",

			-- Build systems
			"cmake",

			-- Documentation
			"texlab",
			"marksman",
		},

		automatic_enable = false,
	},
}
