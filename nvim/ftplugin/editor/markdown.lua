-- Validar si ya se esta cargando o se cargo
if vim.b.ftplg_markdown_loaded then
    -- Si ya lo cargamos o esta en proceso de carge en este buffer, salimos
    return
end

-- Validar si ya se esta cargando o se cargo
if vim.b.ftplg_markdown_loaded then
    -- Si ya lo cargamos o esta en proceso de carge en este buffer, salimos
    return
end

-- Se inicia la carga del plugin
vim.b.ftplg_markdown_loaded = true


-- Usar el parser de Tree-sitter para Markdown
-- > Requiere los parser treesitter 'markdown' y 'markdown_inline' (incluidos nativamente en NeoVIM >= 0.12)
vim.opt_local.foldmethod = "expr"
vim.opt_local.foldexpr = "v:lua.vim.treesitter.foldexpr()"

-- Evitar que los archivos se abran plegados por defecto
vim.opt_local.foldlevel = 99
vim.opt_local.foldlevelstart = 99
vim.opt_local.foldenable = true

-- No modificar el titulo de las línea plegada (no muesta guiones y conteo de líneas durante pliegue)
vim.opt_local.foldtext = ""

-- Keymappings generales
local utils = require("utils.markdown")

vim.keymap.set("n", "z1", function() utils.fold_headings_level(1) end, { buffer = true, silent = true, desc = "Fold Markdown H1" })
vim.keymap.set("n", "z2", function() utils.fold_headings_level(2) end, { buffer = true, silent = true,desc = "Fold Markdown H2" })
vim.keymap.set("n", "z3", function() utils.fold_headings_level(3) end, { buffer = true, silent = true, desc = "Fold Markdown H3" })
vim.keymap.set("n", "z4", function() utils.fold_headings_level(4) end, { buffer = true, silent = true, desc = "Fold Markdown H4" })
vim.keymap.set("n", "zi", utils.fold_parent_heading, { buffer = true, silent = true, desc = "Jump to parent heading and fold" })
vim.keymap.set("n", "<leader>mc", utils.check_markdown_fold_gaps, { buffer = true, silent = true, desc = "Check Markdown fold gaps" })


-- Keymapping exclusivos de plugin 'iamcco/markdown-preview.nvim' (mostrar .md en el browser)
if vim.env.MY_ENV_TYPE ~= nil and vim.env.MY_ENV_TYPE == "1" then

    -- Solo se debe usar si la pesudo-terminal donde se ejecuta es local y usa un 'desktop' (tiene GUI).
    vim.keymap.set("n", "<leader>mp", "<Plug>MarkdownPreview"      , { buffer = true, silent = false, desc = "Markdown: Open preview" })
    vim.keymap.set("n", "<leader>ms", "<Plug>MarkdownPreviewStop"  , { buffer = true, silent = false, desc = "Markdown: Stop preview" })
    vim.keymap.set("n", "<leader>mt", "<Plug>MarkdownPreviewToggle", { buffer = true, silent = false, desc = "Markdown: Toggle preview" })

end
