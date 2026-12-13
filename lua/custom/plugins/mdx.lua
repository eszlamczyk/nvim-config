---@module 'lazy'
---@type LazySpec
return {
  {
    -- Syntax highlighting for MDX (markdown + embedded TypeScript/JSX components).
    --
    -- How it works: mdx.nvim registers the `.mdx` extension as the `mdx` filetype,
    -- reuses the `markdown` treesitter parser as the base, and ships injection
    -- queries that highlight the embedded components using the `tsx`/`typescript`
    -- parsers. Those parsers are installed via the treesitter config in init.lua.
    --
    -- Compatible with the nvim-treesitter `main` branch used in this config: the
    -- plugin starts the markdown parser itself on the `mdx` FileType event.
    'davidmh/mdx.nvim',
    ft = 'mdx',
    dependencies = { 'nvim-treesitter/nvim-treesitter' },
    -- Register the filetype at startup so that opening a `.mdx` file triggers the
    -- `ft = 'mdx'` lazy-load above (the plugin's own detection only runs once loaded).
    init = function()
      vim.filetype.add { extension = { mdx = 'mdx' } }
    end,
  },
}
