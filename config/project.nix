{ ... }:
{
  # Project root detection by marker files, using Neovim's built-in vim.fs.root().
  # (Replaces project.nvim, whose history file kept breaking and caused a
  # "Press ENTER" prompt on every quit.)
  # The markers are in one nested list, so they have equal priority: the
  # nearest directory containing any of them wins.
  extraConfigLua = ''
    project_markers = {
      "florg_data.folder",
      ".git",
      ".jj",
      ".github",
      ".hg",
      "code",
      "run.py",
      "xinfile.py",
      "anysnake2.toml",
    }

    -- returns the project root of the current buffer (or of cwd for unnamed buffers), or nil
    function project_root()
      local name = vim.api.nvim_buf_get_name(0)
      return vim.fs.root(name ~= "" and name or vim.uv.cwd(), { project_markers })
    end

    -- cd to the current buffer's project root, and turn the automatic cd (below) back on
    function cwd_to_project()
      project_auto_cd = true
      local root = project_root()
      if root then
        vim.cmd.cd(root)
        print("Changed directory to project root: " .. root .. " (auto project cd on)")
      else
        print("Project root not found. (auto project cd on)")
      end
    end

    -- cd to the current file's directory, and stop the automatic cd until cwd_to_project()
    function cwd_to_file()
      local filepath = vim.fn.expand("%:p:h")
      if filepath ~= "" then
        project_auto_cd = false
        vim.cmd.cd(filepath)
        print("Changed directory to file path: " .. filepath .. " (auto project cd off)")
      else
        print("File path not found.")
      end
    end

    -- Like project.nvim did: entering a file (or an oil directory listing)
    -- changes the global cwd to its project root. Outside a project, cwd stays.
    -- The menu's "cwd to file" turns this off, "cwd to project" turns it back on.
    project_auto_cd = true
    vim.api.nvim_create_autocmd("BufEnter", {
      group = vim.api.nvim_create_augroup("project_root_cd", { clear = true }),
      callback = function(ev)
        if not project_auto_cd then
          return
        end
        local path
        if vim.bo[ev.buf].filetype == "oil" then
          local ok, oil = pcall(require, "oil")
          path = ok and oil.get_current_dir(ev.buf) or nil
        elseif vim.bo[ev.buf].buftype == "" then
          path = vim.api.nvim_buf_get_name(ev.buf)
        end
        if not path or path == "" then
          return
        end
        local root = vim.fs.root(path, { project_markers })
        if root and root ~= vim.uv.cwd() then
          vim.cmd.cd({ root, mods = { silent = true } })
        end
      end,
    })
  '';
}
