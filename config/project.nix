{ ... }:
{
  # project.nvim writes its history on VimLeavePre, and if this session never
  # entered a project it calls vim.notify("No data available to write!", ERROR).
  # That message lands right after ':w' printed '"file" written', so the two
  # together trigger a "Press ENTER" prompt on <c-c><c-c> (write_and_close).
  # The plugin only sends that notification while this flag isn't set, so
  # setting it at startup turns it off.
  globals.project_history_no_data_notified = 1;

  plugins.project-nvim = {
    enable = true;
    settings = {
      patterns = [
        "florg_data.folder"
        ".git"
        ".github"
        "code"
        ".hg"
      ];
      different_owners = {
        allow = true;
        notify = false;
      };
    };
  };
}
