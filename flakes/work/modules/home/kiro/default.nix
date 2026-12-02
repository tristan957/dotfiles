{
  config,
  lib,
  pkgs,
  ...
}: let
  json = pkgs.formats.json {};

  # Render a `programs.mcp.servers` entry in Kiro's `mcpServers` shape
  # (https://kiro.dev/docs/mcp/configuration/): local servers use
  # `command`/`args`/`env`, remote servers use `url`/`headers`, and there is
  # no `type` key. Kiro loads servers by default and spells the override as
  # `disabled`, so that key is only emitted when a definition sets `enabled`.
  toKiro = name: server: let
    transformed = lib.hm.mcp.transformMcpServer {
      inherit server;
      # Kiro has no file-reference syntax, so file-backed env values are read
      # by a wrapper script instead.
      extraTransforms = [(lib.hm.mcp.wrapEnvFilesCommand {inherit pkgs name;})];
      exclude = ["enabled"];
    };
    enabled = lib.hm.mcp.resolveEnabled server;
  in
    transformed // lib.optionalAttrs (enabled != null) {disabled = !enabled;};
in {
  programs.toolbox.kiro.cli.enable = true;

  home.file.".kiro/skills".source = config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/.agents/skills";

  # `aim sandbox` (the kiro-cli launcher) rewrites its own `creds-agent` entry
  # in mcp.json on every launch, with a per-run injection id, so the file has to
  # be a writable copy rather than a read-only store symlink. That entry is
  # owned by aim, so it is not defined here.
  home.activation.kiroMcpConfig = let
    file = json.generate "mcp.json" {
      mcpServers = lib.mapAttrs toKiro config.programs.mcp.servers;
    };
    target = "${config.home.homeDirectory}/.kiro/settings/mcp.json";
  in
    lib.hm.dag.entryAfter ["linkGeneration"] ''
      run mkdir -p ${lib.escapeShellArg (dirOf target)}
      run rm -f ${lib.escapeShellArg target}
      run install -m 644 ${file} ${lib.escapeShellArg target}
    '';
}
