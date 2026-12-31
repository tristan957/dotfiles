{config, ...}: {
  programs.opencode.settings.skills = ["${config.home.homeDirectory}/.aim/skills"];

  programs.toolbox = {
    aim = {
      enable = true;
      mcpServers = {
        m365-mcp = {};
      };
    };
  };
}
