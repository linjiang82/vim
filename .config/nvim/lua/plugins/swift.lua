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
--   A warning you fixed in another file is still shown: save that file; every open Swift
--   file is re-checked on save (autocmd below).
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
      local group = vim.api.nvim_create_augroup("swift_sourcekit_refresh", { clear = true })

      -- Neovim re-checks a file only when that file changes, so a fix in one file (e.g. adding
      -- `nonisolated` to a type) left stale diagnostics in the files that use it. On saving a
      -- Swift file, ask sourcekit-lsp to re-check every other open Swift file.
      vim.api.nvim_create_autocmd("BufWritePost", {
        group = group,
        pattern = { "*.swift" },
        desc = "Re-check other open Swift files after a save",
        callback = function(event)
          for _, client in ipairs(vim.lsp.get_clients({ name = "sourcekit" })) do
            -- Neovim sends edits after a short debounce; wait past it so the server has the
            -- saved file's final text (format-on-save edits it just before the write).
            local delay = (client.flags.debounce_text_changes or 150) + 100
            vim.defer_fn(function()
              if client:is_stopped() then
                return
              end
              for bufnr in pairs(client.attached_buffers) do
                if bufnr ~= event.buf and vim.api.nvim_buf_is_loaded(bufnr) then
                  client:request("textDocument/diagnostic", {
                    textDocument = vim.lsp.util.make_text_document_params(bufnr),
                  }, nil, bufnr)
                end
              end
            end, delay)
          end
        end,
      })

      -- sourcekit-lsp gets build settings from xcode-build-server, which reads Xcode's last
      -- build. Files opened before a build stay without diagnostics until it restarts.
      vim.api.nvim_create_autocmd("User", {
        group = group,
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
