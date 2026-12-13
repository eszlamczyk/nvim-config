-- lua/custom/mobile_arch.lua

local M = {}

print 'Teleporter Mobile Dev Mode Active (Arch -> Mac)'

-- ==========================================
-- ANDROID (Remote via Teleport)
-- ==========================================

-- [A]ndroid [S]etup Emulator
vim.keymap.set('n', '<leader>mas', function()
  print 'Fetching AVDs from Mac...'
  -- Synchronously fetch the list of emulators from the Mac
  local handle = io.popen "teleport -c 'export PATH=$PATH:$HOME/Library/Android/sdk/emulator:$HOME/Library/Android/sdk/platform-tools:/opt/homebrew/bin && emulator -list-avds'"
  if not handle then return print 'Error communicating with Teleport CLI' end

  local result = handle:read '*a'
  handle:close()

  -- Parse the output into a Lua table
  local avds = {}
  for line in result:gmatch '[^\r\n]+' do
    if line ~= '' and not string.match(line, 'Warning') then table.insert(avds, line) end
  end

  if #avds == 0 then return print 'No Android Emulators found on the Mac.' end

  -- Prompt on Arch using your native UI
  vim.ui.select(avds, { prompt = 'Select Mac AVD to Boot:' }, function(choice)
    if choice then
      print('Booting ' .. choice .. ' on Mac...')
      -- Fire asynchronously so Neovim doesn't hang
      local cmd = string.format("teleport -c 'export PATH=$PATH:$HOME/Library/Android/sdk/emulator:$HOME/Library/Android/sdk/platform-tools:/opt/homebrew/bin && emulator -avd %s > /dev/null 2>&1 &'", choice)
      vim.fn.jobstart(cmd)
    end
  end)
end, { desc = '[A]ndroid [S]etup Emulator (Remote)' })

-- [A]ndroid [R]un
vim.keymap.set('n', '<leader>mar', function() vim.cmd 'split | term teleport -c "export PATH=$PATH:$HOME/Library/Android/sdk/emulator:$HOME/Library/Android/sdk/platform-tools:/opt/homebrew/bin && ./gradlew installDebug"' end, { desc = '[A]ndroid [R]un (Remote)' })

-- ==========================================
-- XCODE / SWIFT (Remote via Teleport)
-- ==========================================

-- Since xcodebuild.nvim doesn't work on Linux, we mock its keybinds
-- and map them to our teleporter hooks.

-- [X]code [B]uild
vim.keymap.set(
  'n',
  '<leader>mxb',
  function() vim.cmd 'split | term teleport -c "~/teleporter-hooks/run_ios.sh build"' end,
  { desc = '[X]code [B]uild (Remote)' }
)

-- [X]code [R]un
vim.keymap.set('n', '<leader>mxr', function() vim.cmd 'split | term teleport -c "~/teleporter-hooks/run_ios.sh run"' end, { desc = '[X]code [R]un (Remote)' })

-- [X]code [T]ests
vim.keymap.set(
  'n',
  '<leader>mxt',
  function() vim.cmd 'split | term teleport -c "~/teleporter-hooks/run_ios.sh test"' end,
  { desc = '[X]code [T]ests (Remote)' }
)

-- [X]code [L]ogs
vim.keymap.set(
  'n',
  '<leader>mxl',
  function() vim.cmd 'split | term teleport -c "xcrun simctl spawn booted log stream --level debug"' end,
  { desc = '[X]code [L]ogs (Remote Stream)' }
)

-- [X]code [D]evice & [S]cheme
vim.keymap.set(
  'n',
  '<leader>mxd',
  function() print 'Device selection is handled automatically by run_ios.sh hook.' end,
  { desc = '[X]code [D]evice (Handled by Hook)' }
)

return M
