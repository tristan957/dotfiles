final: prev: {
  # Tell nix-flatpak to use the system flatpak
  flatpak = prev.writeShellScriptBin "flatpak" ''
    exec /usr/bin/flatpak "$@"
  '';

  # Neovim 0.13.0 (NixOS/nixpkgs#599971) hasn't reached nixpkgs-unstable yet.
  # Becomes a no-op, so it can then be deleted.
  neovim-unwrapped =
    if prev.lib.versionOlder prev.neovim-unwrapped.version "0.13.0"
    then
      (prev.neovim-unwrapped.override {
        # 0.13 bundles newer c, vimdoc and markdown parsers plus a new diff one
        treesitter-parsers = let
          inherit (final) fetchurl;
        in {
          c.src = fetchurl {
            url = "https://github.com/tree-sitter-grammars/tree-sitter-c/archive/v0.24.3.tar.gz";
            hash = "sha256-XfwmKZdUv+wo/JHbiAoWsyxnviju9ygiKXi1rpI6APc=";
          };
          diff.src = fetchurl {
            url = "https://github.com/tree-sitter-grammars/tree-sitter-diff/archive/v0.2.0.tar.gz";
            hash = "sha256-YJL3/RHhhtltPBMP2+jQPPxCbunMYs9KIRJXGxsDcuY=";
          };
          lua.src = fetchurl {
            url = "https://github.com/tree-sitter-grammars/tree-sitter-lua/archive/v0.5.0.tar.gz";
            hash = "sha256-zwG5P0thuWptJ5Qs8o7tpMvOfVA8O+93Ookws9d4otk=";
          };
          vim.src = fetchurl {
            url = "https://github.com/tree-sitter-grammars/tree-sitter-vim/archive/v0.8.1.tar.gz";
            hash = "sha256-k8r7mgJpQgNiRUrOcloRj/HD4I3N/cIoqoYzS1TVPCo=";
          };
          vimdoc.src = fetchurl {
            url = "https://github.com/neovim/tree-sitter-vimdoc/archive/v4.3.0.tar.gz";
            hash = "sha256-TEYRmr+G/LKbxmh465o3ZmqTZYl2m+ordjCM0hGd+vU=";
          };
          query.src = fetchurl {
            url = "https://github.com/tree-sitter-grammars/tree-sitter-query/archive/v0.8.0.tar.gz";
            hash = "sha256-wrI7mlTP/MmZ3tSl05SdrzOL67eUXeziKfgyMy5uan0=";
          };
          markdown.src = fetchurl {
            url = "https://github.com/tree-sitter-grammars/tree-sitter-markdown/archive/v0.5.4.tar.gz";
            hash = "sha256-SBziwcznsRMLyEVcGGBSvQ+kYfH/SIZmmUxqPaf8oqw=";
          };
        };
      }).overrideAttrs (old: rec {
        version = "0.13.0";

        src = final.fetchFromGitHub {
          owner = "neovim";
          repo = "neovim";
          tag = "v${version}";
          hash = "sha256-eV7Ur/mQdD7X5rk3MNDKn+If/b/e72tuX1P+AM25z6I=";
        };

        # 0.13 renamed nvim.desktop, but nixpkgs' wrapNeovim still expects the
        # old name on Linux
        postInstall =
          (old.postInstall or "")
          + final.lib.optionalString final.stdenv.hostPlatform.isLinux ''
            mv $out/share/applications/org.neovim.nvim.desktop $out/share/applications/nvim.desktop
          '';
      })
    else prev.neovim-unwrapped;
}
