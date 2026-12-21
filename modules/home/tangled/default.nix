{inputs, ...}: {
  imports = [inputs.tangled.homeManagerModules.cli];
  programs.tangled.enable = true;
}
