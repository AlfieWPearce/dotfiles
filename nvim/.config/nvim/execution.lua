-- Cargo helper
local function run_cargo(args)
  local root = vim.fs.root(0, { "Cargo.toml" })

  if not root then
    vim.notify("No Cargo.toml found!", vim.log.levels.ERROR)
    return
  end

  vim.cmd("silent! write")

  vim.cmd("botright 12new")

  vim.bo.swapfile = false

  local command = vim.list_extend({ "cargo" }, args)

  local job = vim.fn.termopen(command, {
    cwd = root,

    on_exit = function(_, code)
      vim.schedule(function()
        vim.notify(
          "Cargo finished with exit code " .. code,
          code == 0 and vim.log.levels.INFO or vim.log.levels.ERROR
        )
      end)
    end,
  })
  vim.bo.bufhidden = "hide"

  if job <= 0 then
    vim.notify("Failed to start Cargo!", vim.log.levels.ERROR)
    return
  end

  vim.cmd("startinsert")
end

vim.keymap.set("n", "<leader>r", function()
  vim.cmd("write")
  local ft = vim.bo.filetype
  local file = vim.fn.shellescape(vim.fn.expand("%"))
  local output = vim.fn.expand("%:p:r")
  local hasMakeFile = vim.fn.filereadable("makefile") == 1

  if hasMakeFile then
    vim.cmd("split | terminal make run")
  elseif ft == "cpp" then
    vim.cmd(
      'split | terminal bash -c "clang++ -std=c++23 -Wall -Wextra '
      .. file
      .. " -o "
      .. output
      .. " $(pkg-config --cflags --libs raylib)" --Use if using raylib.h on c++
      .. " && "
      .. output
      .. '"'
    )
  elseif ft == "c" then
    vim.cmd(
      "split | terminal clang -Wall -Wextra "
      .. file
      .. " -o "
      .. output
      .. " && "
      .. output
    )
  elseif ft == "python" then
    vim.cmd("botright split")
    vim.cmd("resize 12")
    local venv = vim.fn.getcwd() .. "/.venv/bin/python"
    local python = vim.fn.executable(venv) == 1 and venv or "python3"
    vim.cmd("terminal " .. python .. " " .. file)
  elseif ft == "cs" then
    vim.cmd("split | terminal dotnet run")
  elseif ft == "html" then
    vim.cmd("botright split")
    vim.cmd("resize 10")
    vim.cmd('terminal bash -c "python3 -m http.server 8000 & sleep 1 && xdg-open http://localhost:8000/'
      .. file
      .. '"'
    )
  elseif ft == "rust" then
    run_cargo({ "run" })
  else
    vim.notify("THERE IS NO RUNNER FOR THIS FILE TYPE YOU DONKEY", vim.log.levels.ERROR)
  end
end)

-- Cargo shortcuts
vim.keymap.set("n", "<leader>rc", function()
  run_cargo({ "check" })
end, { desc = "Cargo: Check" })

vim.keymap.set("n", "<leader>rb", function()
  run_cargo({ "build" })
end, { desc = "Cargo: Build" })

vim.keymap.set("n", "<leader>rt", function()
  run_cargo({ "test" })
end, { desc = "Cargo: Test" })

vim.keymap.set("n", "<leader>rl", function()
  run_cargo({ "clippy" })
end, { desc = "Cargo: Clippy" })

vim.keymap.set("n", "<leader>rf", function()
  run_cargo({ "fmt" })
end, { desc = "Cargo: Format" })

-- Testing
vim.keymap.set("n", "<leader>rt", function()
  run_cargo({ "test" })
end, { desc = "Cargo: Run all tests" })

vim.keymap.set("n", "<leader>rT", function()
  local filter = vim.fn.input("Test name: ")

  if filter == "" then
    return
  end

  run_cargo({ "test", filter })
end, { desc = "Cargo: Run specific test" })
