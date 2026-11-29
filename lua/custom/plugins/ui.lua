-- LazyVim-style UI bits from folke/snacks.nvim:
--   indent: indent guides on every level, plus a highlighted "scope" line
--           showing where the block your cursor is in (if/for/function...) starts and stops
--   words:  highlights every reference to the variable/function under the cursor (via LSP)
-- See `:help snacks-indent` and `:help snacks-words`
vim.pack.add { 'https://github.com/folke/snacks.nvim' }

require('snacks').setup {
  indent = {
    enabled = true,
    scope = { enabled = true }, -- the brighter line for the current block
    animate = { enabled = true }, -- set false if you don't want the line to "draw" itself
  },
  words = {
    enabled = true,
    debounce = 100, -- ms before highlighting after the cursor stops
  },
}

-- Jump between highlighted references (same keys as LazyVim)
vim.keymap.set({ 'n', 't' }, ']]', function() Snacks.words.jump(vim.v.count1) end, { desc = 'Next Reference' })
vim.keymap.set({ 'n', 't' }, '[[', function() Snacks.words.jump(-vim.v.count1) end, { desc = 'Prev Reference' })
