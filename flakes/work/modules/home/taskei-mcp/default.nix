{...}: {
  programs.toolbox.aim = {
    mcpServers = {
      taskei-mcp = {};
    };
  };

  programs.mcp = {
    servers.taskei = {
      command = "taskei-mcp";
    };
  };
}
