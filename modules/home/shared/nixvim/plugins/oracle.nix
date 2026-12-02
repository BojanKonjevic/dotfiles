{...}: {
  programs.nixvim.extraConfigLua = ''
    local M = {}

    local function get_visual_selection()
      local s_start = vim.fn.getpos("'<")
      local s_end = vim.fn.getpos("'>")
      local lines = vim.api.nvim_buf_get_lines(0, s_start[2] - 1, s_end[2], false)
      if #lines == 0 then return "" end
      if #lines == 1 then
        lines[1] = string.sub(lines[1], s_start[3], s_end[3])
      else
        lines[1] = string.sub(lines[1], s_start[3])
        lines[#lines] = string.sub(lines[#lines], 1, s_end[3])
      end
      return table.concat(lines, "\n")
    end

    local function get_current_query()
      local start_line = vim.fn.search([[^\s*$]], "bnW") + 1
      local end_line = vim.fn.search([[^\s*$]], "nW")
      if end_line == 0 then
        end_line = vim.api.nvim_buf_line_count(0)
      else
        end_line = end_line - 1
      end
      local lines = vim.api.nvim_buf_get_lines(0, math.max(0, start_line - 1), end_line, false)
      return table.concat(lines, "\n")
    end

    local function display_results(output_lines)
      -- Create an unlisted, throwaway scratch buffer
      local bufnr = vim.api.nvim_create_buf(false, true)
      vim.bo[bufnr].buftype = "nofile"
      vim.bo[bufnr].bufhidden = "wipe"
      vim.bo[bufnr].swapfile = false
      vim.bo[bufnr].filetype = "sql"

      -- Populate the scratch buffer
      vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, output_lines)
      vim.bo[bufnr].modifiable = false

      -- Calculate centered dimensions
      local width = math.floor(vim.o.columns * 0.88)
      local height = math.floor(vim.o.lines * 0.82)
      local row = math.floor((vim.o.lines - height) / 2)
      local col = math.floor((vim.o.columns - width) / 2)

      local opts = {
        relative = "editor",
        width = width,
        height = height,
        row = row,
        col = col,
        style = "minimal",
        border = "rounded",
        title = " Oracle Result (press 'q' or '<Esc>' to close) ",
        title_pos = "center",
      }

      local winid = vim.api.nvim_open_win(bufnr, true, opts)

      -- Quick close mappings: 'q' and '<Esc>' close popup and return to code
      local function close_popup()
        if vim.api.nvim_win_is_valid(winid) then
          vim.api.nvim_win_close(winid, true)
        end
      end

      vim.keymap.set("n", "q", close_popup, { buffer = bufnr, nowait = true, silent = true })
      vim.keymap.set("n", "<Esc>", close_popup, { buffer = bufnr, nowait = true, silent = true })
    end

    function M.run_sql(mode)
      local query = ""
      if mode == "visual" then
        query = get_visual_selection()
      elseif mode == "all" then
        local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
        query = table.concat(lines, "\n")
      else
        query = get_current_query()
      end

      if query:match("^%s*$") then
        vim.notify("No SQL query found to run", vim.log.levels.WARN)
        return
      end

      local payload = table.concat({
        "SET PAGESIZE 5000;",
        "SET LINESIZE 300;",
        "SET TRIMSPOOL ON;",
        "SET TAB OFF;",
        "SET FEEDBACK ON;",
        "SET HEADING ON;",
        query,
        query:sub(-1) ~= ";" and ";" or "",
        "EXIT;"
      }, "\n")

      local stdout_data = {}
      local stderr_data = {}

      local cmd = {
        "docker", "exec", "-i", "oracle-bp1",
        "sqlplus", "-S", "bp1/ftn@localhost:1521/FREEPDB1"
      }

      local job_id = vim.fn.jobstart(cmd, {
        on_stdout = function(_, data)
          if data then
            for _, line in ipairs(data) do
              if line ~= "" then table.insert(stdout_data, line) end
            end
          end
        end,
        on_stderr = function(_, data)
          if data then
            for _, line in ipairs(data) do
              if line ~= "" then table.insert(stderr_data, line) end
            end
          end
        end,
        on_exit = function(_, code)
          vim.schedule(function()
            if code ~= 0 and #stdout_data == 0 then
              table.insert(stderr_data, 1, "Error: Is container 'oracle-bp1' running?")
              display_results(stderr_data)
            else
              local out = #stdout_data > 0 and stdout_data or stderr_data
              display_results(out)
            end
          end)
        end,
      })

      if job_id <= 0 then
        vim.notify("Failed to start docker job", vim.log.levels.ERROR)
        return
      end

      vim.fn.chansend(job_id, payload)
      vim.fn.chanclose(job_id, "stdin")
    end

    _G.OracleRunner = M
  '';

  programs.nixvim.keymaps = [
    {
      mode = "n";
      key = "<leader>ra";
      action = "<cmd>lua _G.OracleRunner.run_sql('all')<cr>";
      options.desc = "Run entire SQL buffer";
    }
  ];
}
