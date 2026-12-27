{
  config,
  inputs,
  lib,
  pkgs,
  ...
}: let
  skill = pkgs.runCommand "tangled-skill" {} ''
    export HOME=$TMPDIR
    mkdir -p $out/share/skills/tangled
    ${lib.getExe config.programs.tangled.package} skill show > $out/share/skills/tangled/SKILL.md
  '';
in {
  imports = [inputs.tangled.homeManagerModules.cli];

  config = {
    programs.tangled.enable = true;

    programs.opencode.settings.skills = ["${skill}/share/skills"];
  };
}
