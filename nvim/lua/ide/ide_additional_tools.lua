-----------------------------------------------------------------------------------------------
-- Tool> Git> Signs de cambios del staging area (similar a coc-git)
-----------------------------------------------------------------------------------------------
--
-- URL: https://github.com/lewis6991/gitsigns.nvim
-- Muestra signgs de los cambios del staging area
-- Muesta infromacion del ultimo commit realizado para la linea de codigo ('git blame')
--

--Si se no usas COC
if vim.g.use_coc == false then

    require('gitsigns').setup({

        -- Keymappings
        on_attach = function(bufnr)

            local gitsigns = require('gitsigns')

            -- Navigation
            vim.keymap.set('n', ']c',
                function()
                    if vim.wo.diff then
                        vim.cmd.normal({']c', bang = true})
                    else
                        gitsigns.nav_hunk('next')
                    end
                end,
                { noremap = true, buffer = bufnr, desc = 'GIT Next stage hunks' })

            vim.keymap.set('n', '[c',
                function()
                    if vim.wo.diff then
                        vim.cmd.normal({'[c', bang = true})
                    else
                        gitsigns.nav_hunk('prev')
                    end
                end,
                { noremap = true, buffer = bufnr, desc = 'GIT Previous stage hunks' })

            -- Actions
            vim.keymap.set('n', '<leader>hs', gitsigns.stage_hunk, { noremap = true, buffer = bufnr, desc = 'GIT Stage hunk' })
            vim.keymap.set('n', '<leader>hr', gitsigns.reset_hunk, { noremap = true, buffer = bufnr, desc = 'GIT Reset hunk' })

            vim.keymap.set('v', '<leader>hs',
                function()
                    gitsigns.stage_hunk({ vim.fn.line('.'), vim.fn.line('v') })
                end,
                { noremap = true, buffer = bufnr, desc = 'GIT Stage hunks' })

            vim.keymap.set('v', '<leader>hr',
                function()
                    gitsigns.reset_hunk({ vim.fn.line('.'), vim.fn.line('v') })
                end,
                { noremap = true, buffer = bufnr, desc = 'GIT Stage hunks' })

            vim.keymap.set('n', '<leader>hS', gitsigns.stage_buffer, { noremap = true, buffer = bufnr, desc = 'GIT Stage hunks all buffer' })
            vim.keymap.set('n', '<leader>hR', gitsigns.reset_buffer, { noremap = true, buffer = bufnr, desc = 'GIT Reset hunks all buffer' })
            vim.keymap.set('n', '<leader>hp', gitsigns.preview_hunk, { noremap = true, buffer = bufnr, desc = 'GIT Preview hunks' })
            vim.keymap.set('n', '<leader>hi', gitsigns.preview_hunk_inline, { noremap = true, buffer = bufnr, desc = 'GIT Preview hunks inline' })

            vim.keymap.set('n', '<leader>hb',
                function()
                    gitsigns.blame_line({ full = true })
                end,
                { noremap = true, buffer = bufnr, desc = 'GIT Blame line' })

            vim.keymap.set('n', '<leader>hd', gitsigns.diffthis, { noremap = true, buffer = bufnr, desc = 'GIT Diff this' })

            vim.keymap.set('n', '<leader>hD',
                function()
                    gitsigns.diffthis('~')
                end,
                { noremap = true, buffer = bufnr, desc = 'GIT Diff this' })

            vim.keymap.set('n', '<leader>hQ', function() gitsigns.setqflist('all') end, { noremap = true, buffer = bufnr, desc = 'GIT Show hunks Quickfix/Location List' })
            vim.keymap.set('n', '<leader>hq', gitsigns.setqflist, { noremap = true, buffer = bufnr, desc = 'GIT Show hunks Quickfix/Location List' })

            -- Toggles
            vim.keymap.set('n', '<leader>tb', gitsigns.toggle_current_line_blame, { noremap = true, buffer = bufnr, desc = 'GIT Stage hunks' })
            vim.keymap.set('n', '<leader>tw', gitsigns.toggle_word_diff, { noremap = true, buffer = bufnr, desc = 'GIT Stage hunks' })

            -- Text object
            vim.keymap.set({'o', 'x'}, 'ih', gitsigns.select_hunk, { noremap = true, buffer = bufnr, desc = 'GIT Select hunks' })

        end
    })
end

--------------------------------------------------------------------------------------------------
-- Tool> Merge Tool y File History for Git
--------------------------------------------------------------------------------------------------
--
-- URL: https://github.com/sindrets/diffview.nvim
-- Usar el modo diff de vim para mostrar diferencias entre commit Git

--------------------------------------------------------------------------------------------------
-- Tool> REST Client 'Rest.nvim'
--------------------------------------------------------------------------------------------------
--
-- > URL: https://github.com/rest-nvim/rest.nvim
--
