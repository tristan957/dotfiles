{
  config,
  pkgs,
  ...
}: {
  config = {
    # Used by session-input
    home.packages = [pkgs.gum];

    home.file.".local/libexec/tmux/fzf-sessions" = config.lib.file.mkExecutable ./fzf-sessions;
    home.file.".local/libexec/tmux/session-input" = config.lib.file.mkExecutable ./session-input;

    xdg.configFile."tmux/tmux.conf".source = ./tmux.conf;

    programs.tmux.enable = true;
  };
}
