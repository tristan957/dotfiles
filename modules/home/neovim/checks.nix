{
  lib,
  git,
  neovim-unwrapped,
  stdenvNoCC,
  vimPlugins,
  writableTmpDirAsHomeHook,
}: let
  src = ./plugins/review;
in
  stdenvNoCC.mkDerivation {
    name = "neovim-check";

    src = lib.fileset.toSource {
      root = src;
      fileset = lib.fileset.unions [
        (src + "/lua")
        (src + "/plugin")
        (src + "/tests")
      ];
    };

    nativeBuildInputs = [
      git
      neovim-unwrapped
      writableTmpDirAsHomeHook
    ];

    dontConfigure = true;

    env = {
      GIT_CONFIG_GLOBAL = "/dev/null";
      GIT_CONFIG_NOSYSTEM = "1";
      REVIEW_TEST_FUGITIVE = vimPlugins.vim-fugitive;
      REVIEW_TEST_MINI = vimPlugins.mini-nvim;
    };

    buildPhase = ''
      runHook preBuild

      nvim --headless --noplugin -u tests/minimal_init.lua -c "lua MiniTest.run()"

      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall

      touch $out

      runHook postInstall
    '';
  }
