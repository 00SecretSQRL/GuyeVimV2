{ config, ... }:
{
  plugins.oil = {
    enable = true;
    settings.default_file_explorer = false;
    lazyLoad.settings.keys = [
      {
        __unkeyed-1 = "<leader>-";
        __unkeyed-2.__raw = "function() require('oil').open() end";
        desc = "Open Oil file explorer";
      }
    ];
  };

  plugins.fff = {
    enable = true;
    package = config.nvimRust.unstable.vimPlugins.fff-nvim;
    lazyLoad.settings.keys = [
      {
        __unkeyed-1 = "<leader>ff";
        __unkeyed-2.__raw = "function() require('fff').find_files() end";
        desc = "Find files";
      }
      {
        __unkeyed-1 = "<leader>fg";
        __unkeyed-2.__raw = "function() require('fff').live_grep() end";
        desc = "Live grep";
      }
    ];
  };
}
