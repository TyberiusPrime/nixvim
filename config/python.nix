{
  extraFiles = {
    "queries/python/injections.scm".text = ''
      ;extends

      ; Inject language based on # <lang> comment immediately before a string literal.
      ; The content is everything between the quotes, interpolations included, so
      ; f/t-strings ({x}) inject as one block instead of one snippet per fragment.
      ; Example:
      ;   # toml
      ;   """[section]
      ;   key = "value"
      ;   """
      ((comment) @injection.language
       .
       (expression_statement
         (string
           (string_start)
           .
           [(string_content) (interpolation)]+ @injection.content
           .
           (string_end)))
       (#gsub! @injection.language "^# ?" ""))

      ; Same, but for a comment directly preceding a string anywhere else
      ; (keyword arguments, call arguments, lists, ...). Example:
      ;   f(script=
      ;       # python
      ;       """..."""
      ;   )
      ((comment) @injection.language
       .
       (string
         (string_start)
         .
         [(string_content) (interpolation)]+ @injection.content
         .
         (string_end))
       (#gsub! @injection.language "^# ?" ""))

      ; Same, but for a comment preceding a whole keyword argument. Example:
      ;   f(
      ;       # python
      ;       script=rt"""..."""
      ;   )
      ((comment) @injection.language
       .
       (keyword_argument
         value: (string
           (string_start)
           .
           [(string_content) (interpolation)]+ @injection.content
           .
           (string_end)))
       (#gsub! @injection.language "^# ?" ""))

      ; Inject language based on shebang on the first line of a multi-line string.
      ; Supports: #!lang  |  #!/path/to/lang  |  #!/usr/bin/env lang
      ; Example:
      ;   """#!/usr/bin/env bash
      ;   echo hello
      ;   """
      ((string
        (string_content) @_shebang @injection.content)
       (#lua-match? @_shebang "^\n?#!")
       (#set-lang-from-shebang! @_shebang))
    '';
  };

  autoCmd = [
    {
      event = "FileType";
      pattern = "python";
      command = "iabbrev impotr import";
    }
  ];

  keymaps = [
    {
      key = "<c-f>";
      action = ":lua toggle_f_string()<cr>";
      mode = "n";
      options.desc = "Toggle f-string";
    }
    {
      key = "<c-f>";
      action = "<esc>:lua toggle_f_string()<cr>";
      mode = "i";
      options.desc = "Toggle f-string";
    }
    {
      key = "<c-t>";
      action = ":lua toggle_t_string()<cr>";
      mode = "n";
      options.desc = "Toggle t-string";
    }
    {
      key = "<c-t>";
      action = "<esc>:lua toggle_t_string()<cr>";
      mode = "i";
      options.desc = "Toggle t-string";
    }
  ];

  extraConfigLua = ''
    -- Neovim auto-sets 'formatexpr' to the LSP formatter on LspAttach whenever the
    -- client advertises range formatting -- ruff does, so gq/gqap got silently routed
    -- through ruff's *code* formatter instead of Vim's builtin paragraph reflow. Ruff
    -- doesn't rewrap comments/strings to 'textwidth', so gq turned into a no-op.
    -- Clear it for python buffers so gq goes back to Vim's internal formatter; explicit
    -- LSP formatting (ruff) is still available via <F12> (vim.lsp.buf.format()).
    vim.api.nvim_create_autocmd("LspAttach", {
      callback = function(args)
        if vim.bo[args.buf].filetype == "python" then
          vim.bo[args.buf].formatexpr = ""
        end
      end,
    })

    -- Register directive to extract injection language from a shebang line.
    -- Handles: #!lang  |  #!/path/to/lang  |  #!/usr/bin/env lang
    vim.treesitter.query.add_directive("set-lang-from-shebang!", function(match, _, bufnr, pred, metadata)
      -- Neovim 0.10+ passes an array of nodes per capture; older versions a single node.
      local nodes = match[pred[2]]
      local node = type(nodes) == "table" and nodes[1] or nodes
      if not node then return end
      local text = vim.treesitter.get_node_text(node, bufnr)
      local first_line = text:match("^%s*([^\n]+)")
      if not first_line then return end
      local lang =
        first_line:match("^#!.*/env%s+(%a[%w_%-]*)") or  -- #!/usr/bin/env bash
        first_line:match("^#!.*/(%a[%w_%-]*)") or         -- #!/bin/bash
        first_line:match("^#!(%a[%w_%-]*)")                -- #!bash
      if lang then
        metadata["injection.language"] = lang:lower()
      end
    end, { force = true, all = false })

    -- Toggle a string prefix letter ("f" or "t") on the string under the cursor.
    -- f and t are mutually exclusive, so toggling one on a string that has the
    -- other swaps them (f"" <-> t""). Other prefix letters (r, b, ...) are kept.
    function toggle_string_prefix(letter)
    	local node = vim.treesitter.get_node()

    	-- Check if we're inside a string
    	while node do
    		if node:type() == "string" then
    			break
    		end
    		node = node:parent()
    	end

    	if not node or node:type() ~= "string" then
    		print("Not inside a string")
    		return
    	end

    	local start_row, start_col = node:range()

    	-- Inspect the string's actual prefix via its node text (position-independent).
    	-- Matches the leading letters before the opening quote, e.g. f"" / rf"" / "".
    	local node_text = vim.treesitter.get_node_text(node, 0)
    	local prefix = (node_text:match("^(%a*)['\"]") or ""):lower()
    	local other = letter == "f" and "t" or "f"

    	local pos = prefix:find(letter, 1, true)
    	local other_pos = prefix:find(other, 1, true)
    	if pos then
    		-- Remove the letter wherever it sits in the prefix (handles rf"" too)
    		local col = start_col + pos - 1
    		vim.api.nvim_buf_set_text(0, start_row, col, start_row, col + 1, { "" })
    	elseif other_pos then
    		-- Swap f <-> t
    		local col = start_col + other_pos - 1
    		vim.api.nvim_buf_set_text(0, start_row, col, start_row, col + 1, { letter })
    	else
    		vim.api.nvim_buf_set_text(0, start_row, start_col, start_row, start_col, { letter })
    	end
    end

    function toggle_f_string() toggle_string_prefix("f") end
    function toggle_t_string() toggle_string_prefix("t") end


  '';

}
