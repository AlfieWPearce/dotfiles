
-- Rust development plugins

-- Cargo dependency management
local crates = require("crates")

crates.setup({
  lsp = {
    enabled = true,
    actions = true,
    completion = true,
    hover = true,
  },
})

-- Cargo.toml shortcuts
vim.keymap.set("n", "<leader>cv",
  crates.show_versions_popup,
  { desc = "Crates: Show versions" }
)

vim.keymap.set("n", "<leader>cf",
  crates.show_features_popup,
  { desc = "Crates: Show features" }
)

vim.keymap.set("n", "<leader>cd",
  crates.show_dependencies_popup,
  { desc = "Crates: Show dependencies" }
)

vim.keymap.set("n", "<leader>cu",
  crates.update_crate,
  { desc = "Crates: Update dependency" }
)

vim.keymap.set("n", "<leader>cU",
  crates.upgrade_crate,
  { desc = "Crates: Upgrade dependency" }
)

-- Formatting
require("conform").setup({
  formatters_by_ft = {
    rust = { "rustfmt" },
  },

  -- Automatically format Rust files when saved
  format_on_save = function(bufnr)
    if vim.bo[bufnr].filetype == "rust" then
      return {
        timeout_ms = 1000,
        lsp_format = "fallback",
      }
    end
  end,
})

