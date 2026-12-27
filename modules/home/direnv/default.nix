{
  inputs,
  pkgs,
  ...
}: {
  config = {
    programs.direnv = {
      enable = true;
      enableBashIntegration = true;
      enableFishIntegration = true;
      enableZshIntegration = true;
      nix-direnv = {
        enable = true;
      };
      config = {
        global = {
          strict_env = true;
          warn_timeout = "1h";
        };
      };
    };
  };
}
