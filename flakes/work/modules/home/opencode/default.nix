{
  programs.opencode.settings = {
    enabled_providers = ["amazon-bedrock"];

    providers."amazon-bedrock".settings = {
      region = "us-east-1";
      profile = "dbltap";
    };

    share = "disabled";
  };

  xdg.configFile."opencode/plugins/midway/tui.tsx".source = ./midway/tui.tsx;
}
