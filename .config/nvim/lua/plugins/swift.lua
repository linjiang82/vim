-- Swift / iOS development: sourcekit-lsp + xcodebuild.nvim
--
-- ONE-TIME MACHINE SETUP
--   1. Install Xcode (App Store), open it once, then:
--        sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
--      sourcekit-lsp ships with Xcode and is run through `xcrun` (not Mason).
--   2. brew install xcode-build-server   # lets sourcekit-lsp understand .xcodeproj projects
--      brew install xcbeautify           # pretty build logs for xcodebuild.nvim
--   3. Restart Neovim and run :Lazy sync (installs xcodebuild.nvim, nui.nvim, swift parser).
--
-- PER-PROJECT SETUP (once per Xcode project, from the folder holding the .xcodeproj)
--   1. Generate buildServer.json so the LSP knows the project's build settings:
--        xcode-build-server config -project MyApp.xcodeproj -scheme MyApp
--      (with a workspace: -workspace MyApp.xcworkspace -scheme MyApp)
--      It holds absolute paths, so add buildServer.json and .nvim/ to .gitignore.
--   2. Open nvim in that folder and run :XcodebuildSetup to pick the scheme and simulator.
--   3. Build once (<leader>Xb). sourcekit-lsp reads Xcode's index, so go-to-definition
--      across files only works after a build.
--
-- KEYMAPS (<leader> is Space)
--   <leader>Xb  build only (does NOT install)    <leader>Xr  build, install and launch
--   <leader>Xt  run tests                        <leader>Xd  select simulator
--   <leader>Xs  select scheme                    <leader>Xl  toggle build logs
--   <leader>XX  picker with every action (install, run without building, clean, ...)
--   Without a key: :XcodebuildInstallApp, :XcodebuildRun, :XcodebuildCleanBuild
--   LSP (LazyVim defaults): gd definition, gr references, K docs, <leader>ca code action,
--   <leader>cr rename, ]d / [d next / previous diagnostic.
--
-- TROUBLESHOOTING
--   No errors or warnings at all in a Swift file: sourcekit-lsp has no build settings for it
--   yet and only reports syntax errors. Build once; it restarts itself after each build
--   (autocmd below). By hand: :lsp restart sourcekit
--   New file not recognised: add it to the target in Xcode, rebuild.
--   Scheme or project path changed: rerun `xcode-build-server config ...`.
--   Check the LSP: :checkhealth vim.lsp. Check the plugin: :checkhealth xcodebuild.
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
    init = function()
      -- sourcekit-lsp gets build settings from xcode-build-server, which reads Xcode's last
      -- build. Files opened before a build stay without diagnostics until it restarts.
      vim.api.nvim_create_autocmd("User", {
        pattern = "XcodebuildBuildFinished",
        desc = "Restart sourcekit-lsp so open buffers use the new build settings",
        callback = function(event)
          if event.data and event.data.cancelled then
            return
          end
          if #vim.lsp.get_clients({ name = "sourcekit" }) > 0 then
            vim.cmd("lsp restart sourcekit")
          end
        end,
      })
    end,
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
