-- Animated start screen: a spinning RGB triangle (port of ~/szpont/1/main.c)
-- rendered with half-blocks, plus the usual Nvim intro text underneath.
-- Shown only when nvim starts with no file arguments.

local M = {}

local api = vim.api
local ns = api.nvim_create_namespace 'custom_intro'

local W, H = 40, 40 -- triangle canvas in pixels (H/2 terminal rows)
local FPS = 30
local SPEED = 0.2 -- revolutions per second
-- Height / width of one half-block pixel on screen (cell_h / 2 / cell_w).
-- 1.0 fits most fonts; tune it if the triangle looks squashed or stretched.
local ASPECT = 1.0
local Q = 8 -- color quantization step, keeps the number of hl groups small

local hl_cache = {}
local function hl(kind, r, g, b)
  r, g, b = math.floor(r / Q) * Q, math.floor(g / Q) * Q, math.floor(b / Q) * Q
  local name = string.format('Intro%s_%02x%02x%02x', kind, r, g, b)
  if not hl_cache[name] then
    local color = string.format('#%02x%02x%02x', r, g, b)
    api.nvim_set_hl(0, name, kind == 'Fg' and { fg = color } or { bg = color })
    hl_cache[name] = true
  end
  return name
end

-- Intro text: list of lines, each a list of { text, hl_group }
local function intro_text()
  local v = vim.version()
  local ver = string.format('NVIM v%d.%d.%d', v.major, v.minor, v.patch)
  local function cmd(c, desc)
    return {
      { 'type  ', 'Normal' },
      { ':', 'Comment' },
      { c, 'Identifier' },
      { '<Enter>', 'Comment' },
      { string.rep(' ', 18 - #c - 7) .. desc, 'Normal' },
    }
  end
  local sep = { { string.rep('─', 44), 'Comment' } }
  return {
    { { ver, 'String' } },
    sep,
    { { 'Nvim is open source and freely distributable', 'Normal' } },
    { { 'https://neovim.io/#chat', 'Normal' } },
    sep,
    cmd('help nvim', 'if you are new!'),
    cmd('checkhealth', 'to optimize Nvim'),
    cmd('q', 'to exit'),
    cmd('help', 'for help'),
    sep,
    cmd('help news', string.format('for v%d.%d notes', v.major, v.minor)),
    sep,
    { { 'Help poor children in Uganda!', 'Normal' } },
    cmd('help Kuwasha', 'for information'),
  }
end

local function draw(buf, win, t)
  local spin = t * SPEED * math.pi * 2
  local step = math.pi * 2 / 3
  -- one radius in horizontal-pixel units; y is scaled by the aspect so the
  -- vertices orbit a circle on screen and the triangle stays equilateral
  local cx, cy = W * 0.5, H * 0.5
  local r = math.min(W * 0.5, H * 0.5 * ASPECT)
  local function vert(k)
    local a = k * step + spin
    return cx + math.cos(a) * r, cy + math.sin(a) * r / ASPECT
  end
  local x1, y1 = vert(0)
  local x2, y2 = vert(1)
  local x3, y3 = vert(2)
  local det = (x1 - x3) * (y2 - y3) - (y1 - y3) * (x2 - x3)

  local function bary(px, py)
    local u1 = ((px - x3) * (y2 - y3) + (py - y3) * (x3 - x2)) / det
    local u2 = ((px - x3) * (y3 - y1) + (py - y3) * (x1 - x3)) / det
    local u3 = 1 - u1 - u2
    if u1 >= 0 and u2 >= 0 and u3 >= 0 then
      return u1 * 255, u2 * 255, u3 * 255 -- vertex colors: red, green, blue
    end
  end

  local text = intro_text()
  local win_w, win_h = api.nvim_win_get_width(win), api.nvim_win_get_height(win)
  local total_h = H / 2 + 1 + #text
  local top = math.max(0, math.floor((win_h - total_h) / 2))
  local tri_left = math.max(0, math.floor((win_w - W) / 2))

  local lines, marks = {}, {}
  for _ = 1, top do
    lines[#lines + 1] = ''
  end

  -- triangle rows
  local pad = string.rep(' ', tri_left)
  for row = 0, H / 2 - 1 do
    local parts, col = { pad }, #pad
    local lnum = #lines
    for x = 0, W - 1 do
      local px = x + 0.5
      local ru, gu, bu = bary(px, 2 * row + 0.5)
      local rd, gd, bd = bary(px, 2 * row + 1.5)
      local ch, groups
      if ru and rd then
        ch, groups = '▀', { hl('Fg', ru, gu, bu), hl('Bg', rd, gd, bd) }
      elseif ru then
        ch, groups = '▀', hl('Fg', ru, gu, bu)
      elseif rd then
        ch, groups = '▄', hl('Fg', rd, gd, bd)
      else
        ch = ' '
      end
      if groups then
        marks[#marks + 1] = { lnum, col, col + #ch, groups }
      end
      parts[#parts + 1] = ch
      col = col + #ch
    end
    lines[#lines + 1] = table.concat(parts)
  end
  lines[#lines + 1] = ''

  -- text rows, each centered on its own display width
  for _, segs in ipairs(text) do
    local s = ''
    for _, seg in ipairs(segs) do
      s = s .. seg[1]
    end
    local left = math.max(0, math.floor((win_w - vim.fn.strdisplaywidth(s)) / 2))
    local lnum, col = #lines, left
    for _, seg in ipairs(segs) do
      marks[#marks + 1] = { lnum, col, col + #seg[1], seg[2] }
      col = col + #seg[1]
    end
    lines[#lines + 1] = string.rep(' ', left) .. s
  end

  vim.bo[buf].modifiable = true
  api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  vim.bo[buf].modified = false
  api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  for _, m in ipairs(marks) do
    api.nvim_buf_set_extmark(buf, ns, m[1], m[2], { end_col = m[3], hl_group = m[4] })
  end
end

function M.open()
  local buf = api.nvim_create_buf(false, true)
  local win = api.nvim_get_current_win()
  api.nvim_win_set_buf(win, buf)
  vim.bo[buf].bufhidden = 'wipe'
  vim.bo[buf].filetype = 'intro'
  for opt, val in pairs {
    number = false,
    relativenumber = false,
    cursorline = false,
    cursorcolumn = false,
    list = false,
    spell = false,
    signcolumn = 'no',
    colorcolumn = '',
    foldcolumn = '0',
  } do
    vim.wo[win][0][opt] = val
  end

  -- start typing like on the real intro screen: i/a/o open an empty buffer
  for _, key in ipairs { 'i', 'a', 'o', 'I', 'A', 'O' } do
    vim.keymap.set('n', key, '<cmd>enew<CR>' .. key, { buffer = buf, nowait = true })
  end

  local timer = vim.uv.new_timer()
  local start = vim.uv.now()
  local function stop()
    if timer and not timer:is_closing() then
      timer:stop()
      timer:close()
    end
  end

  timer:start(0, math.floor(1000 / FPS), vim.schedule_wrap(function()
    if not api.nvim_buf_is_valid(buf) then
      return stop()
    end
    local w = vim.fn.bufwinid(buf)
    if w ~= -1 then
      draw(buf, w, (vim.uv.now() - start) / 1000)
    end
  end))

  api.nvim_create_autocmd('BufWipeout', { buffer = buf, once = true, callback = stop })
end

function M.setup()
  vim.opt.shortmess:append 'I' -- hide the built-in intro
  api.nvim_create_autocmd('ColorScheme', { callback = function() hl_cache = {} end })
  api.nvim_create_autocmd('VimEnter', {
    once = true,
    callback = function()
      local buf = api.nvim_get_current_buf()
      if vim.fn.argc() == 0 and api.nvim_buf_get_name(buf) == '' and api.nvim_buf_line_count(buf) == 1
        and api.nvim_buf_get_lines(buf, 0, 1, false)[1] == '' and not vim.bo[buf].modified then
        M.open()
      end
    end,
  })
end

return M
