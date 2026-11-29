-- Trouble diagnostics list
local function gh(repo) return 'https://github.com/' .. repo end

vim.pack.add { gh 'folke/trouble.nvim' }

require('trouble').setup {
  -- `j`/`k` aren't bound by default (upstream uses `]]`/`[[`); make them work as
  -- people expect in the list.
  keys = {
    j = 'next',
    k = 'prev',
  },

  modes = {
    -- Errors for the file you're editing, as a split at the bottom.
    -- `size` is a fraction of the editor height: 0.4 = 40%, 0.5 = exactly half.
    diagnostics_buffer = {
      mode = 'diagnostics',
      filter = { buf = 0 },
      win = { position = 'bottom', size = 0.4 },
    },
    -- Same thing, but for every buffer/diagnostic in the workspace.
    diagnostics_bottom = {
      mode = 'diagnostics',
      win = { position = 'bottom', size = 0.4 },
    },
  },
}

require('which-key').add { { '<leader>x', group = 'Trouble' } }

-- <leader>se  open/focus the current file's errors in a bottom split
-- <leader>sE  open/focus workspace errors in a bottom split
-- <leader>sx  close whichever of those panels is open
--
-- Inside the panel:
--   j / k (or ]] / [[)  move between errors (the code window previews each one)
--   <CR>                jump to the error's line
--   q / <Esc>           close the panel
vim.keymap.set('n', '<leader>se', function()
  require('trouble').open { mode = 'diagnostics_buffer', focus = true }
end, { desc = 'Diagnostics: current file (bottom split)' })

vim.keymap.set('n', '<leader>sE', function()
  require('trouble').open { mode = 'diagnostics_bottom', focus = true }
end, { desc = 'Diagnostics: entire workspace (bottom split)' })

vim.keymap.set('n', '<leader>sx', function()
  local trouble = require 'trouble'
  trouble.close { mode = 'diagnostics_buffer' }
  trouble.close { mode = 'diagnostics_bottom' }
end, { desc = 'Diagnostics: e[X]it the bottom split' })

-- Existing toggles, kept for reference:
-- <leader>xx  workspace diagnostics (default sidebar position)
-- <leader>xX  current buffer diagnostics (default sidebar position)
vim.keymap.set('n', '<leader>xx', '<cmd>Trouble diagnostics toggle<CR>', { desc = 'Trouble: workspace diagnostics' })
vim.keymap.set('n', '<leader>xX', '<cmd>Trouble diagnostics toggle filter.buf=0<CR>', { desc = 'Trouble: buffer diagnostics' })
