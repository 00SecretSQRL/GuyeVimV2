let
  # mini.pick/mini.extra are set up on first use so startup stays cheap.
  ensurePick = ''
    if not _G.MiniPick then require('mini.pick').setup() end
    if not _G.MiniExtra then require('mini.extra').setup() end
  '';
  picker = key: desc: body: {
    mode = "n";
    inherit key;
    action.__raw = ''
      function()
        ${ensurePick}
        ${body}
      end
    '';
    options.desc = desc;
  };
in
{
  plugins.mini = {
    enable = true;
    modules = {
      clue = {
        triggers = [
          {
            mode = "n";
            keys = "<Leader>";
          }
          {
            mode = "x";
            keys = "<Leader>";
          }
          {
            mode = "n";
            keys = "g";
          }
          {
            mode = "x";
            keys = "g";
          }
          {
            mode = "n";
            keys = "z";
          }
          {
            mode = "n";
            keys = "<C-w>";
          }
          {
            mode = "n";
            keys = "'";
          }
          {
            mode = "n";
            keys = "`";
          }
          {
            mode = "n";
            keys = "\"";
          }
          {
            mode = "x";
            keys = "\"";
          }
        ];
        clues = [
          { __raw = "require('mini.clue').gen_clues.g()"; }
          { __raw = "require('mini.clue').gen_clues.marks()"; }
          { __raw = "require('mini.clue').gen_clues.registers()"; }
          { __raw = "require('mini.clue').gen_clues.windows()"; }
          { __raw = "require('mini.clue').gen_clues.z()"; }
          {
            mode = "n";
            keys = "<Leader>c";
            desc = "Code";
          }
          {
            mode = "n";
            keys = "<Leader>d";
            desc = "Debug";
          }
          {
            mode = "n";
            keys = "<Leader>f";
            desc = "Find";
          }
          {
            mode = "n";
            keys = "<Leader>h";
            desc = "Git hunks";
          }
          {
            mode = "n";
            keys = "<Leader>r";
            desc = "Refactor";
          }
          {
            mode = "n";
            keys = "<Leader>u";
            desc = "UI toggles";
          }
          {
            mode = "n";
            keys = "<Leader>x";
            desc = "Diagnostics";
          }
          {
            mode = "n";
            keys = "<Leader>y";
            desc = "Copy";
          }
          {
            mode = "x";
            keys = "<Leader>y";
            desc = "Copy";
          }
        ];
      };
      starter.items = [
        {
          name = "Find files";
          section = "Search";
          action.__raw = "function() require('lz.n').trigger_load('fff.nvim'); require('fff').find_files() end";
        }
        {
          name = "Live grep";
          section = "Search";
          action.__raw = "function() require('lz.n').trigger_load('fff.nvim'); require('fff').live_grep() end";
        }
        { __raw = "require('mini.starter').sections.recent_files()"; }
        { __raw = "require('mini.starter').sections.builtin_actions()"; }
      ];
      tabline.show_icons = false;
      # `s` stays native (substitute char), so surround lives under `gs`.
      surround.mappings = {
        add = "gsa";
        delete = "gsd";
        find = "gsf";
        find_left = "gsF";
        highlight = "gsh";
        replace = "gsr";
        update_n_lines = "gsn";
      };
      ai = { };
      statusline.use_icons = false;
    };
  };

  # Plain `s` stays native (substitute char); flash lives on <leader>s.
  plugins.flash = {
    enable = true;
    lazyLoad.settings.keys = [
      {
        __unkeyed-1 = "<leader>s";
        __unkeyed-2.__raw = "function() require('flash').jump() end";
        mode = [
          "n"
          "x"
          "o"
        ];
        desc = "Flash jump";
      }
    ];
  };

  # Loaded on first keypress; nothing runs at startup.
  extraFiles."lua/nvim_rust/yank.lua".text = ''
    local M = {}

    local function name()
      local n = vim.fn.expand("%:.")
      if n == "" then
        vim.notify("Buffer has no file name", vim.log.levels.WARN)
      end
      return n
    end

    -- Copy "relative/path#L<line>" for pasting into chats and agents.
    function M.path()
      local n = name()
      if n == "" then
        return
      end
      local ref = n .. "#L" .. vim.fn.line(".")
      vim.fn.setreg("+", ref)
      vim.notify("Copied " .. ref)
    end

    -- Copy the last visual selection as a fenced block tagged with file and line.
    -- shortcut: a selection containing ``` breaks the fence; switch to a longer fence if that bites.
    function M.codeblock()
      local n = name()
      if n == "" then
        return
      end
      local s, e = vim.fn.line("'<"), vim.fn.line("'>")
      local out = { ('```%s filename="%s" line=%d'):format(vim.bo.filetype, n, s) }
      vim.list_extend(out, vim.api.nvim_buf_get_lines(0, s - 1, e, false))
      table.insert(out, "```")
      vim.fn.setreg("+", table.concat(out, "\n"))
      vim.notify(("Copied %d lines as code block"):format(e - s + 1))
    end

    return M
  '';

  keymaps = [
    {
      mode = "n";
      key = "<leader>yf";
      action.__raw = "function() require('nvim_rust.yank').path() end";
      options.desc = "Copy path#Lline";
    }
    {
      mode = "x";
      key = "<leader>yc";
      action = ":<C-u>lua require('nvim_rust.yank').codeblock()<CR>";
      options = {
        desc = "Copy selection as code block";
        silent = true;
      };
    }
    (picker "<leader>o" "Document symbols" "MiniExtra.pickers.lsp({ scope = 'document_symbol' })")
    (picker "<leader>O" "Workspace symbols" "MiniExtra.pickers.lsp({ scope = 'workspace_symbol' })")
    (picker "<leader>fb" "Buffers" "MiniPick.builtin.buffers()")
    (picker "<leader>fr" "Recent files" "MiniExtra.pickers.oldfiles()")
    (picker "<leader>fh" "Help tags" "MiniPick.builtin.help()")
    (picker "<leader>fk" "Keymaps" "MiniExtra.pickers.keymaps()")
    (picker "<leader>fd" "Diagnostics" "MiniExtra.pickers.diagnostic()")
    {
      mode = "i";
      key = "jj";
      action = "<Esc>";
      options.desc = "Leave insert mode";
    }
  ];
}
