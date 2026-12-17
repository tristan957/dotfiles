{
  lib,
  pkgs,
  ...
}: let
  # Open files in the Neovim that launched yazi (see plugin/yazi.lua), then
  # focus its Rex pane and quit yazi. Fall back to a new editor when there is
  # no such Neovim.
  nvim-open = pkgs.writeShellApplication {
    name = "yazi-nvim-open";
    text = ''
      if [ -n "''${YAZI_NVIM_SERVER:-}" ] && [ -S "$YAZI_NVIM_SERVER" ]; then
        nvim --server "$YAZI_NVIM_SERVER" --remote "$@"

        if [ -n "''${YAZI_NVIM_BLOCK:-}" ]; then
          rex focus "$YAZI_NVIM_BLOCK"
        fi

        ya emit quit
      else
        exec "''${EDITOR:-nvim}" "$@"
      fi
    '';
  };
in {
  config = {
    programs.yazi = {
      enable = true;
      shellWrapperName = "y";
      settings.opener.edit = [
        {
          run = "${lib.getExe nvim-open} %s";
          block = true;
          desc = "Edit in Neovim";
          "for" = "unix";
        }
      ];
    };
  };
}
