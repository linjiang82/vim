return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        sourcekit = {
          mason = false, -- comes with Xcode, not Mason
          cmd = { "xcrun", "sourcekit-lsp" }, -- follows the active Xcode toolchain
          -- Leave out c/cpp so it doesn't compete with clangd in other projects.
          -- root_dir and capabilities come from lspconfig's defaults
          -- (buildServer.json > *.xcodeproj > Package.swift > .git).
          filetypes = { "swift", "objc", "objcpp" },
        },
      },
    },
  },
  {
    "nvim-treesitter/nvim-treesitter",
    opts = { ensure_installed = { "swift" } },
  },
  {
    "wojciech-kulik/xcodebuild.nvim",
    ft = { "swift", "objc", "objcpp" },
    cmd = { "XcodebuildSetup", "XcodebuildPicker" },
    dependencies = { "folke/snacks.nvim", "MunifTanjim/nui.nvim" },
    opts = {
      integrations = { pymobiledevice = { enabled = false } }, -- simulator only
    },
    keys = {
      { "<leader>X", "", desc = "+xcode", ft = "swift" },
      { "<leader>Xb", "<cmd>XcodebuildBuild<cr>", desc = "Build" },
      { "<leader>Xr", "<cmd>XcodebuildBuildRun<cr>", desc = "Build & Run" },
      { "<leader>Xt", "<cmd>XcodebuildTest<cr>", desc = "Run Tests" },
      { "<leader>Xd", "<cmd>XcodebuildSelectDevice<cr>", desc = "Select Simulator" },
      { "<leader>Xs", "<cmd>XcodebuildSelectScheme<cr>", desc = "Select Scheme" },
      { "<leader>Xl", "<cmd>XcodebuildToggleLogs<cr>", desc = "Toggle Logs" },
      { "<leader>XX", "<cmd>XcodebuildPicker<cr>", desc = "All Actions" },
    },
  },
}
