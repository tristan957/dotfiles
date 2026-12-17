{
  lib,
  vimUtils,
}:
vimUtils.buildVimPlugin {
  name = "review";

  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [
      ./doc
      ./lua
      ./plugin
    ];
  };

  doCheck = false;
}
