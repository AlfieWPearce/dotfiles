
local dap = require("dap")
local dapui = require("dapui")

-- Visual debugging interface
dapui.setup()

-- CodeLLDB adapter
dap.adapters.codelldb = {
  type = "executable",
  command = "codelldb",
}

-- Rust debugging configuration
dap.configurations.rust = {
  {
    name = "Launch Rust project",
    type = "codelldb",
    request = "launch",

    program = function()
      local root = vim.fs.root(0, { "Cargo.toml" })

      if not root then
        error("No Cargo.toml found")
      end

      vim.fn.system({
        "cargo",
        "build",
      })

      local target = root .. "/target/debug"

      local name = vim.fn.fnamemodify(root, ":t")

      local executable = target .. "/" .. name

      if vim.fn.executable(executable) == 0 then
        error("Executable not found: " .. executable)
      end

      return executable
    end,

    cwd = "${workspaceFolder}",
    stopOnEntry = false,
  },
}

-- Automatically open and close UI
dap.listeners.after.event_initialized["dapui_config"] = function()
  dapui.open()
end

dap.listeners.before.event_terminated["dapui_config"] = function()
  dapui.close()
end

dap.listeners.before.event_exited["dapui_config"] = function()
  dapui.close()
end

-- Debugging keybindings
local map = vim.keymap.set

map("n", "<leader>db", dap.toggle_breakpoint,
  { desc = "Debug: Toggle breakpoint" })

map("n", "<leader>dc", dap.continue,
  { desc = "Debug: Continue" })

map("n", "<leader>do", dap.step_over,
  { desc = "Debug: Step over" })

map("n", "<leader>di", dap.step_into,
  { desc = "Debug: Step into" })

map("n", "<leader>du", dap.step_out,
  { desc = "Debug: Step out" })

map("n", "<leader>dx", dap.terminate,
  { desc = "Debug: Terminate" })

map("n", "<leader>dr", dap.repl.open,
  { desc = "Debug: Open REPL" })

map("n", "<leader>dt", dapui.toggle,
  { desc = "Debug: Toggle UI" })

