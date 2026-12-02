-- ~/.config/nvim/after/ftplugin/rust.lua
-- Keep Rust hover independent of LSP attachment order.

local buf = vim.api.nvim_get_current_buf()

vim.keymap.set("n", "K", function()
	local has_hover = false

	for _, client in ipairs(vim.lsp.get_clients({ bufnr = buf })) do
		if client:supports_method("textDocument/hover", buf) then
			has_hover = true
			break
		end
	end

	if not has_hover then
		vim.notify(
			"Rust Analyzer is not attached or ready.",
			vim.log.levels.WARN
		)
		return
	end

	if vim.fn.exists(":RustLsp") == 2 then
		vim.cmd.RustLsp({ "hover", "actions" })
	else
		vim.lsp.buf.hover({
			border = "rounded",
			max_width = 90,
			max_height = 30,
		})
	end
end, {
	buffer = buf,
	silent = true,
	desc = "Rust: Hover documentation",
})
