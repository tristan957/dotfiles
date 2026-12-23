{
  config,
  lib,
  options,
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
in {
  home.sessionVariables = {
    AWS_EC2_METADATA_DISABLED = "true";
    BRAZIL_WORKSPACE_DEFAULT_LAYOUT = "short";
    CLOUD_DESKTOP = "1";
  };

  # Rex looks up getent on its own PATH. This is the PATH the user manager
  # gives the service, with the shim in front. Only set it on machines that
  # import the rex module, as the option does not exist otherwise.
  services = lib.optionalAttrs (lib.hasAttrByPath ["services" "rex"] options) {
    rex.environment.PATH = "${getent}/bin:/usr/local/bin:/usr/local/sbin:/usr/bin:/usr/sbin";
  };

  # Nix comes from the upstream installer here, so it lives in the default
  # profile rather than on the user manager's PATH, and nh shells out to it.
  systemd.user.services.nh-clean = lib.mkIf config.programs.nh.clean.enable {
    Service.Environment = ["PATH=/nix/var/nix/profiles/default/bin"];
  };

  # Exec into fish as soon as possible in Cloud Desktops
  programs.zsh.initContent =
    lib.mkBefore
    # zsh
    ''
      if [[ -z $ZSH_EXECUTION_STRING ]] && command -v fish &>/dev/null; then
        exec env SHELL="$(which fish)" fish --login
      fi
    '';
}
