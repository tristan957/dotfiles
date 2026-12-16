{
  config,
  lib,
  pkgs,
  ...
}: {
  config = {
    programs.nh = {
      enable = true;

      clean = {
        enable = true;
        dates = "weekly";
        extraArgs = ["--keep" "5" "--keep-since" "7d"];
      };
    };

    # On non-NixOS hosts the systemd user manager's PATH does not include nix,
    # and nh shells out to it.
    systemd.user.services.nh-clean = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
      Service.Environment = ["PATH=${lib.makeBinPath [config.nix.package]}"];
    };
  };
}
