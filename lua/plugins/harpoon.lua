local function harpoon_picker()
    local harpoon = require("harpoon")
    local conf = require("telescope.config").values
    local paths = {}

    for _, item in ipairs(harpoon:list().items) do
        paths[#paths + 1] = item.value
    end

    require("telescope.pickers").new(
        require("telescope.themes").get_ivy({
            prompt_title = "Harpoon",
        }),
        {
            finder = require("telescope.finders").new_table({
                results = paths,
            }),
            previewer = conf.file_previewer({}),
            sorter = conf.generic_sorter({}),
        }
    ):find()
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
            function() require("harpoon"):list():add() end,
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
            function() require("harpoon"):list():prev() end,
            desc = "Harpoon: Previous file",
        },
        {
            "<C-n>",
            function() require("harpoon"):list():next() end,
            desc = "Harpoon: Next file",
        },
        {
            "<leader>fl",
            harpoon_picker,
            desc = "Harpoon: Find file",
        },
    },
}
