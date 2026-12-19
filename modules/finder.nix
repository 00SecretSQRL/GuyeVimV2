{ config, pkgs, ... }:
let
  unstable = config.nvimRust.unstable;
  # Unstable's cached fff lib links the unstable glibc (GLIBC_ABI_GNU2_TLS),
  # which the stable Neovim process cannot load, and building it from source
  # needs zig plus a long cargo build. Instead the Lua side comes from
  # unstable's recipe and the library is upstream's release binary (needs
  # glibc <= 2.30), pinned by hash.
  releaseVersion = "0.11.0";
  releases = {
    x86_64-linux = {
      triple = "x86_64-unknown-linux-gnu";
      sha256 = "63739c275a2efa8d433e066df4de18694bbe1374670a659f38b9aa8474f59b08";
    };
    aarch64-linux = {
      triple = "aarch64-unknown-linux-gnu";
      sha256 = "25faada2f7e99051a0eda4e6193db57344925f22e583c2875fc6c1d007d407c6";
    };
  };
  release =
    releases.${pkgs.stdenv.hostPlatform.system}
      or (throw "fff.nvim: no prebuilt library for ${pkgs.stdenv.hostPlatform.system}");

  # The recipe builds `fff-nvim-lib` with buildRustPackage; hand it the
  # prebuilt library instead.
  rustPlatform = pkgs.rustPlatform // {
    buildRustPackage =
      args:
      assert
        args.version == releaseVersion
        || throw "fff.nvim ${args.version}: update releaseVersion and the hashes in modules/finder.nix (currently ${releaseVersion})";
      pkgs.runCommand "fff-nvim-lib-${args.version}"
        {
          src = pkgs.fetchurl {
            url = "https://github.com/dmtrKovalenko/fff/releases/download/v${args.version}/${release.triple}.so";
            inherit (release) sha256;
          };
        }
        ''
          install -D "$src" "$out/lib/libfff_nvim.so"
        '';
  };
  fff-nvim = pkgs.callPackage (
    unstable.path + "/pkgs/applications/editors/vim/plugins/non-generated/fff-nvim/default.nix"
  ) { inherit rustPlatform; };
in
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
    package = fff-nvim;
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
