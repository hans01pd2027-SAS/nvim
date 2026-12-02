local function harpoon_picker()
	local harpoon = require("harpoon")
	local conf = require("telescope.config").values
	local actions = require("telescope.actions")
	local action_state = require("telescope.actions.state")
	local previewers = require("telescope.previewers")
	local list = harpoon:list()
	local entries = {}

	local function is_man(path)
		return path:match("^man://") ~= nil
	end

	-- Preserve Harpoon indices, including sparse lists.
	for index, item in pairs(list.items) do
		if item and item.value and item.value ~= "" then
			entries[#entries + 1] = {
				index = index,
				path = item.value,
			}
		end
	end

	table.sort(entries, function(a, b)
		return a.index < b.index
	end)

	local opts = require("telescope.themes").get_ivy({
		prompt_title = "Harpoon",
	})

	require("telescope.pickers").new(opts, {
		finder = require("telescope.finders").new_table({
			results = entries,

			entry_maker = function(entry)
				return {
					value = entry.path,
					ordinal = entry.path,
					display = entry.path,
					index = entry.index,
				}
			end,
		}),

		previewer = previewers.new_buffer_previewer({
			title = "Harpoon Preview",

			define_preview = function(self, entry)
				local path = entry.value
				local bufnr = self.state.bufnr

				if is_man(path) then
					local source = vim.fn.bufnr(path)
					local lines

					-- Reuse the rendered man buffer if available.
					if source ~= -1
						and vim.api.nvim_buf_is_loaded(source)
					then
						lines = vim.api.nvim_buf_get_lines(
							source, 0, -1, false
						)
					else
						-- Render the manual if its buffer was closed.
						local page = path:gsub("^man://", "")
						local name, section =
							page:match("^(.-)%((.-)%)$")

						local cmd = { "man" }

						if name and section then
							cmd[#cmd + 1] = section
							cmd[#cmd + 1] = name
						else
							cmd[#cmd + 1] = page
						end

						lines = vim.fn.systemlist(cmd)
					end

					vim.api.nvim_buf_set_lines(
						bufnr, 0, -1, false, lines
					)

					vim.bo[bufnr].filetype = "man"
				else
					conf.buffer_previewer_maker(
						path,
						bufnr,
						opts
					)
				end
			end,
		}),

		sorter = conf.generic_sorter(opts),

		attach_mappings = function(prompt_bufnr)
			actions.select_default:replace(function()
				local entry =
					action_state.get_selected_entry()

				if not entry then
					return
				end

				actions.close(prompt_bufnr)

				-- Delegate navigation back to Harpoon.
				list:select(entry.index)
			end)

			return true
		end,
	}):find()
end

return {
	"ThePrimeagen/harpoon",
	branch = "harpoon2",

	dependencies = {
		"nvim-lua/plenary.nvim",
		"nvim-telescope/telescope.nvim",
	},

	opts = {},

	config = function(_, opts)
		require("harpoon"):setup(opts)
	end,

	keys = {
		{
			"<leader>a",
			function()
				require("harpoon"):list():add()
			end,
			desc = "Harpoon: Add file",
		},
		{
			"<C-e>",
			function()
				local harpoon = require("harpoon")
				harpoon.ui:toggle_quick_menu(harpoon:list())
			end,
			desc = "Harpoon: Quick menu",
		},
		{
			"<C-p>",
			function()
				require("harpoon"):list():prev()
			end,
			desc = "Harpoon: Previous file",
		},
		{
			"<C-n>",
			function()
				require("harpoon"):list():next()
			end,
			desc = "Harpoon: Next file",
		},
		{
			"<leader>fl",
			harpoon_picker,
			desc = "Harpoon: Find file",
		},
	},
}
