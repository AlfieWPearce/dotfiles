-- Rust-specific settings

vim.opt_local.tabstop = 4
vim.opt_local.shiftwidth = 4
vim.opt_local.softtabstop = 4
vim.opt_local.expandtab = true

vim.opt_local.colorcolumn = "100"
vim.opt_local.textwidth = 100

-- Rust-specific keybindings
-- local map = function(lhs, rhs, desc)
--   vim.keymap.set("n", lhs, rhs, {
--     buffer = true,
--     desc = desc,
--   })
-- end
--
-- map("<leader>rr", function()
--   vim.cmd("write")
--   vim.cmd("terminal cargo run")
-- end, "Rust: Run project")
--
-- map("<leader>rc", function()
--   vim.cmd("terminal cargo check")
-- end, "Rust: Check project")
--
-- map("<leader>rt", function()
--   vim.cmd("terminal cargo test")
-- end, "Rust: Run tests")
--
-- map("<leader>rl", function()
--   vim.cmd("terminal cargo clippy")
-- end, "Rust: Run Clippy")
--
-- map("<leader>rf", function()
--   vim.cmd("terminal cargo fmt")
-- end, "Rust: Format project")
--
-- map("<leader>rd", function()
--   vim.cmd("terminal cargo doc --open")
-- end, "Rust: Generate documentation")
--
-- map("<leader>re", function()
--   vim.cmd("terminal cargo run --example ")
-- end, "Rust: Run example")
