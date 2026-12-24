{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.dotfiles.neovim;
in {
  options.dotfiles.neovim.package = lib.mkPackageOption pkgs "neovim" {nullable = true;};

  config = {
    home.packages = lib.optional (cfg.package != null) cfg.package;

    home.sessionVariables.EDITOR = "nvim";

    xdg.configFile."nvim".source = ./nvim;

    xdg.dataFile."nvim/site/pack/dotfiles/opt/review".source = pkgs.callPackage ./plugins/review/package.nix {};

    # This is an artifact of lazy.nvim cache pre-compiled lua and nix store
    # files having an mtime of 0
    home.activation.clearNvimLuaCache =
      lib.hm.dag.entryAfter ["writeBoundary"]
      # bash
      ''
        run rm -f "$XDG_CACHE_HOME"/nvim/luac/*
      '';
  };
}
