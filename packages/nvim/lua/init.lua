vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- User commands
vim.api.nvim_create_user_command("TestKeybind", function()
  print(vim.fn.keytrans(vim.fn.getcharstr()))
end, {})


-- Set colorscheme that supports treesitter
require("kanagawa").setup({
    theme = "wave",
    colors = {
        palette = {
            sumiInk3 = "#0D0D12",
            sumiInk4 = "#0D0D12",
        },
    },
})

vim.cmd("colorscheme kanagawa")

-- Exit terminal modewith Escape
-- vim.keymap.set('t', '<Esc>', '<C-\\><C-n>', { silent = true })

-- Enable filetype plugins and indent
vim.cmd("filetype plugin indent on")

-- Editor options
vim.opt.tabstop = 2
vim.opt.shiftwidth = 2
vim.opt.expandtab = true
vim.opt.number = true
vim.opt.clipboard = "unnamedplus"

-- Tab configuration
vim.opt.showtabline = 2  -- Always show tabline

-- Scroll configuration
vim.opt.scrolloff = 5

-- Commenting keymaps
vim.keymap.set('v', '<C-">', "gc", { desc = 'Comment selection', remap = true })
vim.keymap.set('v', '<C-S-">', "gc", { desc = 'Comment selection', remap = true })
vim.keymap.set('n', '<C-">', "gcc", { desc = 'Comment line', remap = true })
vim.keymap.set('n', '<C-S-">', "gcc", { desc = 'Comment line', remap = true })

-- Keymaps for moving by visual lines instead of logical lines (global)
-- Override j/k globally to use displayed line movement
vim.keymap.set("", "j", "gj", { noremap = true, silent = true })
vim.keymap.set("", "k", "gk", { noremap = true, silent = true })
-- Reciprocal mappings for gj/gk to use logical line movement
vim.keymap.set("", "gj", "j", { noremap = true, silent = true })
vim.keymap.set("", "gk", "k", { noremap = true, silent = true })
-- Début et fin des lignes visuelles
vim.keymap.set("", "0", "g0", { noremap = true, silent = true })
vim.keymap.set("", "$", "g$", { noremap = true, silent = true })
-- Début et fin des lignes logiques
vim.keymap.set("", "g0", "0", { noremap = true, silent = true })
vim.keymap.set("", "g$", "$", { noremap = true, silent = true })

vim.opt.wrap = true
vim.opt.linebreak = true


vim.keymap.set('n', '<leader>wk', function()
  print("Prochaine touche pressée:")
  local key = vim.fn.getcharstr()
  local map = vim.fn.maparg(key, 'n', false, true)
  if vim.tbl_isempty(map) then
    print('Pas de mapping pour: ' .. vim.fn.keytrans(key))
  else
    print(vim.inspect(map))
  end
end, { desc = 'Inspecter la prochaine touche pressée' })


-- copy all
vim.keymap.set('n', '<C-a>y', ':%y<CR>', { desc = 'Yank all' })

-- delete all
vim.keymap.set('n', '<C-a>d', ':%d<CR>', { desc = 'Delete all' })

-- select all
vim.keymap.set('n', '<C-a>a', 'ggVG', { desc = 'Select all' })

-- auto save on insert leave and text changed
vim.api.nvim_create_autocmd({ "InsertLeave", "TextChanged" }, {
  pattern = "*",
  callback = function()
    if vim.bo.modified then
      vim.cmd("silent! write")
    end
  end,
})


-- LSP diagnostics configuration
vim.diagnostic.config({
  virtual_text = true,   -- affiche les erreurs à droite de la ligne
  signs = true,
  underline = true,
  update_in_insert = false,
  })

vim.keymap.set("n", "gd", vim.lsp.buf.definition, { desc = "Aller à la définition" }) 
vim.keymap.set("n", "gr", vim.lsp.buf.references, { desc = "Voir les références" }) 
vim.keymap.set("n", "gi", vim.lsp.buf.implementation, { desc = "Voir l'implémentation" }) 
vim.keymap.set("n", "gk", vim.lsp.buf.hover, { desc = "Afficher la documentation (hover)" })-- doing it the hard way 

vim.api.nvim_create_autocmd("BufEnter", {
    callback = function()
        vim.cmd("lsp restart")
    end,
})

vim.keymap.set('', '<Up>', '<Nop>', { noremap = true, silent = true })
vim.keymap.set('', '<Down>', '<Nop>', { noremap = true, silent = true })
vim.keymap.set('', '<Left>', '<Nop>', { noremap = true, silent = true })
vim.keymap.set('', '<Right>', '<Nop>', { noremap = true, silent = true })

-- removing the J thing
vim.keymap.set("n", "J", "<Nop>")
vim.keymap.set("n", "K", "<Nop>")

-- easy indenting
vim.keymap.set("v", "<Tab>", ">gv", { desc = "Indent and keep selection" })
vim.keymap.set("v", "<S-Tab>", "<gv", { desc = "Unindent and keep selection" })

vim.opt.number = true
vim.opt.relativenumber = true


-------------- imports -----------------
require("plugins.sidekick")
require("plugins.lsp")
require("plugins.treesitter")
require("plugins.lualine")
require("plugins.nvim-tree")
require("plugins.bufferline")
require("plugins.snacks")
require("plugins.visual-multi")
require("plugins.flash")
require("plugins.mini-surround")
