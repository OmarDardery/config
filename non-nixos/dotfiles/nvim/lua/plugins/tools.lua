local has_treesitter_tools = vim.fn.executable("tree-sitter") == 1
  and (vim.fn.executable("gcc") == 1 or vim.fn.executable("cc") == 1)

return {
  -- Nix or the host distro supplies language servers, formatters and compilers.
  { "mason-org/mason.nvim", enabled = false },
  { "mason-org/mason-lspconfig.nvim", enabled = false },
  { "jay-babu/mason-nvim-dap.nvim", enabled = false },
  {
    "folke/tokyonight.nvim",
    opts = {
      style = "night",
      transparent = true,
      styles = {
        sidebars = "transparent",
        floats = "transparent",
      },
    },
  },
  {
    "nvim-treesitter/nvim-treesitter",
    enabled = has_treesitter_tools,
    opts = {
      ensure_installed = {
        "bash",
        "c",
        "cpp",
        "css",
        "diff",
        "gitcommit",
        "html",
        "javascript",
        "json",
        "lua",
        "markdown",
        "markdown_inline",
        "nix",
        "python",
        "regex",
        "rust",
        "toml",
        "typescript",
        "vim",
        "vimdoc",
        "yaml",
      },
    },
  },
  { "nvim-treesitter/nvim-treesitter-textobjects", enabled = has_treesitter_tools },
  { "windwp/nvim-ts-autotag", enabled = has_treesitter_tools },
  { "saghen/blink.cmp", opts = { fuzzy = { implementation = "lua" } } },
}
