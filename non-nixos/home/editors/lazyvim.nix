# Shared editor packages and configuration for NixOS and standalone Home Manager.
{ pkgs, ... }:
let
  jupyterPython = pkgs.python3.withPackages (
    ps: with ps; [
      ipykernel
      jupyter-client
      jupytext
      nbformat
    ]
  );
in
{
  programs.neovim = {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;
    # Python3 provider powers Molten Jupyter kernels directly inside Neovim.
    withPython3 = true;
    withRuby = false;
    withNodeJs = false;
    withPerl = false;
    initLua = "";
    extraPython3Packages =
      ps: with ps; [
        pynvim
        jupyter-client
        ipykernel
        nbformat
        jupytext
        cairosvg
        pillow
      ];
    extraPackages = with pkgs; [
      gcc
      tree-sitter
      imagemagick
      wl-clipboard
      ripgrep
      fd
      nixd
      nixfmt
      lua-language-server
      stylua
      bash-language-server
      shfmt
      shellcheck
      basedpyright
      ruff
      taplo
      marksman
      jupyterPython
    ];
  };
  # Keep nixd and nixfmt on user PATH so Zed also picks them up.
  home.packages = [
    pkgs.nixd
    pkgs.nixfmt
  ];
  xdg.configFile = {
    "nvim/init.lua".source = ../../dotfiles/nvim/init.lua;
    "nvim/lua/config/options.lua".source = ../../dotfiles/nvim/lua/config/options.lua;
    "nvim/lua/config/keymaps.lua".source = ../../dotfiles/nvim/lua/config/keymaps.lua;
    "nvim/lua/plugins/tools.lua".source = ../../dotfiles/nvim/lua/plugins/tools.lua;
    "nvim/lua/plugins/nix.lua".text = ''
      return {
        {
          "neovim/nvim-lspconfig",
          opts = {
            servers = {
              nixd = { cmd = { "nixd" } },
              basedpyright = {},
              ruff = {},
              lua_ls = {},
              bashls = {},
              taplo = {},
              marksman = {},
            },
          },
        },
        {
          "stevearc/conform.nvim",
          opts = {
            formatters_by_ft = {
              nix = { "nixfmt" },
              python = { "ruff_organize_imports", "ruff_format" },
              lua = { "stylua" },
              sh = { "shfmt" },
              bash = { "shfmt" },
              toml = { "taplo" },
            },
            formatters = {
              nixfmt = { command = "nixfmt" },
            },
          },
        },
      }
    '';
    "nvim/lua/plugins/jupyter.lua".text = ''
      -- Jupyter Notebook workflow: open .ipynb directly as # %% Python cells
      -- via jupytext.nvim, execute with molten-nvim, and render plots inline
      -- in Kitty via image.nvim (using ImageMagick CLI, no LuaRocks needed).
      local in_kitty = vim.env.KITTY_WINDOW_ID ~= nil

      local function run_percent_cell()
        local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
        local cur = vim.api.nvim_win_get_cursor(0)[1]
        local start_line = 1
        for i = cur, 1, -1 do
          if lines[i]:match("^%s*#%s*%%%%") then
            start_line = i + 1
            break
          end
        end
        local end_line = #lines
        for i = cur + 1, #lines do
          if lines[i]:match("^%s*#%s*%%%%") then
            end_line = i - 1
            break
          end
        end
        if start_line <= end_line then
          vim.fn.MoltenEvaluateRange(start_line, end_line)
        end
      end

      local function jump_percent_cell(direction)
        local flags = direction > 0 and "W" or "bW"
        vim.fn.search("^\\s*#\\s*%%", flags)
      end

      return {
        {
          "folke/which-key.nvim",
          opts = {
            spec = {
              { "<leader>j", group = "jupyter" },
            },
          },
        },
        {
          "3rd/image.nvim",
          cond = in_kitty,
          opts = {
            backend = "kitty",
            processor = "magick_cli",
            max_width = 100,
            max_height = 18,
            max_width_window_percentage = math.huge,
            max_height_window_percentage = math.huge,
            window_overlap_clear_enabled = true,
            window_overlap_clear_ft_ignore = { "cmp_menu", "cmp_docs", "" },
          },
        },
        {
          "GCBallesteros/jupytext.nvim",
          lazy = false,
          opts = {
            style = "hydrogen",
            output_extension = "auto",
            force_ft = nil,
          },
        },
        {
          "benlubas/molten-nvim",
          version = "^1.0.0",
          dependencies = in_kitty and { "3rd/image.nvim" } or {},
          build = ":UpdateRemotePlugins",
          init = function()
            vim.g.molten_image_provider = in_kitty and "image.nvim" or "none"
            vim.g.molten_output_win_max_height = 20
            vim.g.molten_auto_open_output = false
            vim.g.molten_wrap_output = true
            vim.g.molten_virt_text_output = true
            vim.g.molten_virt_lines_off_by_1 = true
          end,
          keys = {
            { "<leader>ji", "<cmd>MoltenInit<cr>", desc = "Init Jupyter kernel" },
            { "<leader>jc", run_percent_cell, desc = "Run # %% cell" },
            { "<leader>jl", "<cmd>MoltenEvaluateLine<cr>", desc = "Run current line" },
            { "<leader>jv", ":<C-u>MoltenEvaluateVisual<cr>gv", mode = "v", desc = "Run visual selection" },
            { "<leader>jr", "<cmd>MoltenReevaluateCell<cr>", desc = "Re-run cell" },
            { "<leader>jR", "<cmd>MoltenReevaluateAll<cr>", desc = "Re-run all cells" },
            { "<leader>jd", "<cmd>MoltenDelete<cr>", desc = "Delete cell output" },
            { "<leader>jo", "<cmd>noautocmd MoltenEnterOutput<cr>", desc = "Focus output popup" },
            { "<leader>jh", "<cmd>MoltenHideOutput<cr>", desc = "Hide output popup" },
            { "<leader>js", "<cmd>MoltenShowOutput<cr>", desc = "Show output popup" },
            { "<leader>jx", "<cmd>MoltenInterrupt<cr>", desc = "Interrupt kernel" },
            { "<leader>jS", "<cmd>MoltenDeinit<cr>", desc = "Stop kernel" },
            { "]j", function() jump_percent_cell(1) end, desc = "Next # %% cell" },
            { "[j", function() jump_percent_cell(-1) end, desc = "Previous # %% cell" },
          },
        },
      }
    '';
  };
}
