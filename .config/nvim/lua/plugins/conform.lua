return {
  "stevearc/conform.nvim",
  opts = function(_, opts)
    -- Define formatters with custom stop conditions
    opts.formatters = {
      oxfmt = {
        condition = function(ctx)
          -- Only run oxfmt if an oxfmt config file exists in the project root
          return vim.fs.find({ ".oxfmtrc.json", ".oxfmtrc.jsonc" }, { path = ctx.filename, upward = true })[1] ~= nil
        end,
      },
      prettier = {
        condition = function(ctx)
          -- Fallback to prettier if prettier config exists
          return vim.fs.find(
            { ".prettierrc", ".prettierrc.json", "prettier.config.js", ".prettierrc.js" },
            { path = ctx.filename, upward = true }
          )[1] ~= nil
        end,
      },
      swiftformat = {
        -- Use the SwiftFormat version the Xcode project pins (HouseRulesPlugin), downloaded into DerivedData
        command = function()
          local bin = vim.fn.glob(
            vim.fn.expand("~/Library/Developer/Xcode/DerivedData")
              .. "/*/SourcePackages/artifacts/houserulesplugin/swiftformat/swiftformat.artifactbundle/*/bin/swiftformat",
            false,
            true
          )[1]
          return bin or "swiftformat"
        end,
        condition = function(ctx)
          return vim.fs.find(".swiftformat", { path = ctx.filename, upward = true })[1] ~= nil
        end,
      },
      -- Applies SwiftLint's correctable rules (e.g. sorted_imports), which SwiftFormat doesn't cover
      swiftlint_fix = {
        command = function()
          local bin = vim.fn.glob(
            vim.fn.expand("~/Library/Developer/Xcode/DerivedData")
              .. "/*/SourcePackages/artifacts/houserulesplugin/swiftlint/SwiftLintBinary.artifactbundle/macos/swiftlint",
            false,
            true
          )[1]
          return bin or "swiftlint"
        end,
        -- `--fix --use-stdin` prints nothing, so SwiftLint has to fix a temp file in place
        stdin = false,
        args = function(_, ctx)
          local config = vim.fs.find({ ".swiftlint-cli.yml", ".swiftlint.yml" }, { path = ctx.filename, upward = true })[1]
          return { "lint", "--fix", "--quiet", "--config", config, "$FILENAME" }
        end,
        condition = function(ctx)
          return vim.fs.find({ ".swiftlint-cli.yml", ".swiftlint.yml" }, { path = ctx.filename, upward = true })[1] ~= nil
        end,
      },
    }

    -- Try oxfmt first; if its condition fails, fallback to prettier
    opts.formatters_by_ft = opts.formatters_by_ft or {}
    opts.formatters_by_ft.javascript = { "oxfmt", "prettier", stop_after_first = true }
    opts.formatters_by_ft.typescript = { "oxfmt", "prettier", stop_after_first = true }
    opts.formatters_by_ft.javascriptreact = { "oxfmt", "prettier", stop_after_first = true }
    opts.formatters_by_ft.typescriptreact = { "oxfmt", "prettier", stop_after_first = true }
    -- Without a .swiftformat, fall back to sourcekit-lsp (Apple swift-format)
    opts.formatters_by_ft.swift = { "swiftformat", "swiftlint_fix", lsp_format = "fallback" }
  end,
}
-- local formatterSelector = function(bufnr)
--   if require("conform").get_formatter_info("prettier", bufnr).available then
--     return { "prettier", lsp_format = "never" }
--   else
--     return { "eslint_d", lsp_format = "first" }
--   end
-- end
--
-- return {
--   "stevearc/conform.nvim",
--   opts = {
--     formatters_by_ft = {
--       swift = { "swift_format", lsp_format = "first" },
--       vue = formatterSelector,
--       typescript = formatterSelector,
--     },
-- formatters = {
--   swift_format = {
--     prepend_args = { "--configuration", ".swiftformat" },
--   },
-- },
--   },
-- }
