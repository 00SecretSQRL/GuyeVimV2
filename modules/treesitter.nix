{ pkgs, ... }:
let
  # One rtp directory holding every parser and query. nvim-treesitter's own
  # withPlugins adds each grammar as a separate pack dir (326 entries), which
  # dominates startup time. On nvim-treesitter's main branch the queries live
  # in its runtime/ dir, which is not on the rtp, so link them in here.
  parsers = pkgs.symlinkJoin {
    name = "treesitter-parsers";
    paths = [
      "${pkgs.vimPlugins.nvim-treesitter}/runtime"
    ]
    ++ map pkgs.neovimUtils.grammarToPlugin pkgs.vimPlugins.nvim-treesitter.allGrammars;
  };
in
{
  plugins.treesitter = {
    enable = true;
    nixGrammars = false;
    folding = {
      enable = true;
      # Fold levels for huge buffers block the event loop (async work like
      # format-on-save then times out), so skip them there.
      disable.__raw = "function(_, buf) return vim.api.nvim_buf_line_count(buf) > 10000 end";
    };
    lazyLoad.settings.event = [
      "BufReadPost"
      "BufNewFile"
    ];
    settings = {
      highlight.enable = true;
      indent.enable = true;
    };
  };

  extraPlugins = [ parsers ];
}
