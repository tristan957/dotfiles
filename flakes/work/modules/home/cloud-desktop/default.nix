{
  config,
  lib,
  pkgs,
  ...
}: let
  fish = "${config.home.profileDirectory}/bin/fish";

  # The account lives in SSSD and its shell can only be changed by IT, who
  # won't necessarily give us fish. Rex starts every terminal with the shell
  # that `getent passwd` reports, so answer for our own entry with fish.
  # Anything else goes to the real getent untouched, as does everything run
  # inside a Rex terminal (the server has no REX_BLOCK, terminals do), since
  # the shim stays on their PATH.
  getent = pkgs.writeShellScriptBin "getent" ''
    if [ -z "$REX_BLOCK" ] && [ "$1" = passwd ] && { [ "$2" = "$(${pkgs.coreutils}/bin/id -un)" ] || [ "$2" = "$(${pkgs.coreutils}/bin/id -u)" ]; }; then
      line=$(/usr/bin/getent "$@") || exit $?
      printf '%s\n' "''${line%:*}:${fish}"
      exit 0
    fi
    exec /usr/bin/getent "$@"
  '';

  # $HOME, on Cloud Desktops, is a symlink to /local/home/<user>. When Rex
  # resumes a session, it restores the working directory to the resolved path.
  # Let's go back to the original path under $HOME.
  posixLogicalCwd = ''
    __real_home=$(realpath -- "$HOME")
    if [ "$__real_home" != "$HOME" ]; then
      case $PWD in
        "$__real_home" | "$__real_home"/*) cd -- "$HOME''${PWD#"$__real_home"}" ;;
      esac
    fi
    unset __real_home
  '';
in {
  home.sessionVariables = {
    AWS_EC2_METADATA_DISABLED = "true";
    BRAZIL_WORKSPACE_DEFAULT_LAYOUT = "short";
    CLOUD_DESKTOP = "1";
  };

  # Rex looks up getent on its own PATH. This is the PATH the user manager
  # gives the service, with the shim in front.
  services.rex.environment.PATH = "${getent}/bin:/usr/local/bin:/usr/local/sbin:/usr/bin:/usr/sbin";

  # Exec into fish as soon as possible in Cloud Desktops
  programs.zsh.initContent = lib.mkMerge [
    (lib.mkBefore
      # zsh
      ''
        if command -v fish &>/dev/null; then
          exec env SHELL="$(which fish)" fish --login
        fi
      '')
    (lib.mkAfter
      # zsh
      ''
        ${posixLogicalCwd}
      '')
  ];

  programs.bash.initExtra = ''
    ${posixLogicalCwd}
  '';

  # See posixLogicalCwd above
  programs.fish.interactiveShellInit =
    # fish
    ''
      set -l real (path resolve $HOME)
      if test "$PWD" = "$real"; or string match -q -- "$real/*" $PWD
          cd (string replace -- $real $HOME $PWD)
      end
    '';

  # See posixLogicalCwd above
  programs.nushell.extraConfig =
    # nu
    ''
      let real = ($env.HOME | path expand)
      if $real != $env.HOME and ($env.PWD == $real or ($env.PWD | str starts-with $"($real)/")) {
        cd ($env.PWD | str replace $real $env.HOME)
      }
    '';
}
