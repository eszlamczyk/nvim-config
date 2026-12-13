-- Git blame without the clutter: a quiet, right-aligned annotation on the cursor line only,
-- plus on-demand popups/splits for when you actually want the details.
-- Extends the gitsigns spec in init.lua (lazy.nvim merges `opts`).

---@module 'lazy'
---@type LazySpec
return {
  {
    'lewis6991/gitsigns.nvim',
    ---@module 'gitsigns'
    ---@type Gitsigns.Config
    ---@diagnostic disable-next-line: missing-fields
    opts = {
      current_line_blame = true,
      current_line_blame_opts = {
        virt_text_pos = 'eol', -- right_align draws over long lines; eol always starts after the code
        delay = 800, -- only show up once the cursor rests, not while scrolling/moving
        ignore_whitespace = true,
      },
      current_line_blame_formatter = '<author>, <author_time:%R> · <summary>',
      current_line_blame_formatter_nc = '', -- nothing on uncommitted lines
      on_attach = function(bufnr)
        local gitsigns = require 'gitsigns'

        local function map(mode, l, r, desc) vim.keymap.set(mode, l, r, { buffer = bufnr, desc = desc }) end

        map('n', '<leader>gb', function() gitsigns.blame_line { full = true } end, '[G]it [b]lame line (popup)')
        map('n', '<leader>gB', gitsigns.blame, '[G]it [B]lame file (split)')
        map('n', '<leader>gt', gitsigns.toggle_current_line_blame, '[G]it [t]oggle inline blame')
        map('n', '<leader>gl', '<cmd>Telescope git_bcommits<CR>', '[G]it [l]og for file')
        map({ 'n', 'x' }, '<leader>go', function() require('snacks').gitbrowse() end, '[G]it [o]pen on GitHub')
      end,
    },
  },
  {
    'folke/which-key.nvim',
    opts = function(_, opts)
      opts.spec = opts.spec or {}
      table.insert(opts.spec, { '<leader>g', group = '[G]it' })
    end,
  },
}
