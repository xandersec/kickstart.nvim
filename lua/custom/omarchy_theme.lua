-- Follow the Omarchy desktop theme.
--
-- Omarchy writes a LazyVim-style spec for the current theme to
-- ~/.local/state/omarchy/current/theme/neovim.lua on every `omarchy theme set`.
-- This reads that spec, installs the colorscheme plugin it names with vim.pack,
-- applies it, and watches for theme changes so running Neovims switch live.
-- Falls back to tokyonight when Omarchy's file is missing.

local M = {}

local state_dir = vim.fn.expand '~/.local/state/omarchy/current'
local theme_file = state_dir .. '/theme/neovim.lua'

-- Match Omarchy's LazyVim look: let the terminal's background show through.
M.transparent = true

local function gh(repo) return 'https://github.com/' .. repo end

-- Guess the Lua module a colorscheme plugin exposes for setup().
local function main_module(name)
  return (name:gsub('^n?vim%-', ''):gsub('%.n?vim$', ''):gsub('%-n?vim$', ''):gsub('%-neovim$', ''))
end

-- Turn Omarchy's lazy.nvim-style spec into { plugins = {...}, colorscheme = '...' }.
local function read_theme()
  if vim.fn.filereadable(theme_file) == 0 then return nil end
  local ok, specs = pcall(dofile, theme_file)
  if not ok or type(specs) ~= 'table' then return nil end

  local theme = { plugins = {} }
  for _, spec in ipairs(specs) do
    if type(spec) == 'table' and type(spec[1]) == 'string' then
      if spec[1] == 'LazyVim/LazyVim' then
        theme.colorscheme = spec.opts and spec.opts.colorscheme
      elseif spec[1]:find '/' then
        local name = spec.name or spec[1]:match '[^/]+$'
        table.insert(theme.plugins, {
          pack = { src = gh(spec[1]), name = name, version = spec.branch or spec.tag },
          main = main_module(name),
          opts = spec.opts,
        })
      end
    end
  end
  if not theme.colorscheme then return nil end
  return theme
end

local transparent_groups = {
  'Normal', 'NormalNC', 'NormalFloat', 'FloatBorder', 'Pmenu', 'Terminal', 'EndOfBuffer',
  'FoldColumn', 'Folded', 'SignColumn', 'LineNr', 'CursorLineNr', 'StatusLine', 'StatusLineNC',
  'WhichKeyFloat', 'TelescopeBorder', 'TelescopeNormal', 'TelescopePromptBorder', 'TelescopePromptTitle',
  'NeoTreeNormal', 'NeoTreeNormalNC', 'NeoTreeVertSplit', 'NeoTreeWinSeparator', 'NeoTreeEndOfBuffer',
}

local function make_transparent()
  for _, name in ipairs(transparent_groups) do
    local ok, hl = pcall(vim.api.nvim_get_hl, 0, { name = name, link = false })
    if ok then
      hl.bg = nil
      vim.api.nvim_set_hl(0, name, hl)
    end
  end
end

local function apply_fallback()
  vim.pack.add { gh 'folke/tokyonight.nvim' }
  require('tokyonight').setup { styles = { comments = { italic = false } } }
  vim.cmd.colorscheme 'tokyonight-night'
end

function M.apply()
  local theme = read_theme()
  if not theme then return apply_fallback() end

  local packs = vim.tbl_map(function(p) return p.pack end, theme.plugins)
  if #packs > 0 then
    -- Installs a theme plugin the first time a theme needs it, without a prompt.
    local ok, err = pcall(vim.pack.add, packs, { confirm = false })
    if not ok then vim.notify('Omarchy theme: ' .. tostring(err), vim.log.levels.WARN) end
  end

  for _, plugin in ipairs(theme.plugins) do
    if plugin.opts then
      -- Generated themes share one plugin (aether) with different colours, so
      -- drop its cached modules to make setup() take the new palette.
      for mod in pairs(package.loaded) do
        if mod == plugin.main or vim.startswith(mod, plugin.main .. '.') then package.loaded[mod] = nil end
      end
      local ok, mod = pcall(require, plugin.main)
      if ok and type(mod) == 'table' and mod.setup then pcall(mod.setup, plugin.opts) end
    end
  end

  vim.cmd 'highlight clear'
  vim.o.background = 'dark' -- light themes switch this themselves
  local ok, err = pcall(vim.cmd.colorscheme, theme.colorscheme)
  if not ok then
    vim.notify('Omarchy theme: ' .. tostring(err), vim.log.levels.WARN)
    apply_fallback()
  end
end

-- Re-apply whenever `omarchy theme set` swaps the current theme.
local function watch()
  local uv = vim.uv
  local handle = uv.new_fs_event()
  local timer = uv.new_timer()
  if not handle or not timer then return end

  local function reload()
    timer:stop()
    -- theme-set renames directories in several steps; wait for it to settle.
    timer:start(300, 0, vim.schedule_wrap(function()
      M.apply()
      vim.cmd 'redraw!'
    end))
  end

  handle:start(state_dir, {}, function(err, filename)
    if not err and (filename == 'theme.name' or filename == 'theme') then reload() end
  end)
end

function M.setup()
  -- aether.nvim (used by Omarchy's generated themes) runs its own watcher on
  -- the same file, which races this one and fails on non-aether themes that
  -- aren't installed yet. Mark its watcher as already set up so it stays off.
  _G.__aether_hotreload_state = _G.__aether_hotreload_state
    or { did_setup = true, fs_event_handles = {}, pending_reload_timers = {} }

  if M.transparent then
    vim.api.nvim_create_autocmd('ColorScheme', {
      group = vim.api.nvim_create_augroup('omarchy-theme-transparent', { clear = true }),
      callback = make_transparent,
    })
  end
  M.apply()
  if vim.fn.isdirectory(state_dir) == 1 then watch() end
end

return M
