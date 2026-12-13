---@module 'lazy'
---@type LazySpec
return {
  {
    -- Cargo.toml helper: shows latest crate versions inline, completion for
    -- versions/features, hover docs, and code actions (update, open docs.rs, ...).
    -- Runs as an in-process LSP so it works with blink.cmp out of the box.
    'saecki/crates.nvim',
    tag = 'stable',
    event = { 'BufRead Cargo.toml' },
    opts = {
      lsp = {
        enabled = true,
        actions = true,
        completion = true,
        hover = true,
      },
    },
  },
}
