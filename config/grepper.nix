{ pkgs, ... }:
{
  # vim-grepper: async ripgrep into the quickfix window.
  #   :Grepper         prompt for a pattern, results land in quickfix
  #   <leader>g        same, as a keymap
  #   gs{motion} / v_gs  grep for the text covered by a motion / the visual selection
  #   :GrepperRg foo   run rg directly with arguments
  # No nixvim module exists for it, so it's added as an extra plugin.
  extraPlugins = [ pkgs.vimPlugins.vim-grepper ];
  extraPackages = [ pkgs.ripgrep ];

  globals.grepper = {
    tools = [ "rg" ];
    quickfix = 1; # quickfix, not the location list
    open = 1; # open the quickfix window when there are results
    jump = 0; # don't jump to the first match
    switch = 1; # move the cursor into the quickfix window
    searchreg = 1; # put the pattern into the search register, so n/N work
    dir = "repo,cwd"; # search from the repo root, falling back to cwd
  };

  keymaps = [
    {
      key = "<leader>g";
      action = "<cmd>Grepper<cr>";
      mode = "n";
      options.desc = "Grepper: rg into quickfix";
    }
    {
      key = "gs";
      action = "<plug>(GrepperOperator)";
      mode = [
        "n"
        "x"
      ];
      options.desc = "Grepper: rg for motion/selection";
    }
  ];
}
