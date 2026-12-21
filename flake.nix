{
  description = "Home Manager configuration";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
    flatpak.url = "github:gmodena/nix-flatpak/?ref=latest";
    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nib = {
      url = "github:manic-systems/nib";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Track master until a release containing 94e4fe0 ("Don't refresh gcroots")
    # reaches nixpkgs; 3.2.0 bumps the watched profile .rc on every cache hit,
    # which makes multiple shells in one project re-evaluate on every prompt.
    nix-direnv = {
      url = "github:nix-community/nix-direnv";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        flake-parts.follows = "flake-parts";
        treefmt-nix.follows = "treefmt";
      };
    };
    # nur = {
    #   url = "github:nix-community/NUR";
    #   inputs.nixpkgs.follows = "nixpkgs";
    # };
    # Prebuilt binary; needs the pkgs.superlogical.com login in /etc/nix/netrc
    rex = {
      url = "https://pkgs.superlogical.com/rex/nix/snapshot.tar.gz";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    systems.url = "github:nix-systems/default";
    tangled = {
      url = "git+https://tangled.org/tangled.org/core?ref=refs/tags/cli-v0.1.0";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        nixpkgs-go.follows = "nixpkgs";
        nixpkgs-pds.follows = "nixpkgs";
        nixpkgs-pg14.follows = "nixpkgs";
      };
    };
    treefmt = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs @ {
    flake-parts,
    systems,
    ...
  }:
    flake-parts.lib.mkFlake {inherit inputs;} ({withSystem, ...}: let
      mkModules = import ./lib/modules-dir.nix;
      homeModules = mkModules ./modules/home;
      pkgsFor = system: withSystem system ({pkgs, ...}: pkgs);
      mkHome = import ./lib/mk-home.nix {inherit inputs homeModules pkgsFor;};
      mkNixConf = import ./lib/mk-nix-conf.nix;
    in {
      systems = import systems;

      # Expose the evaluated flake-parts option set (debug.options,
      # allSystems.<system>.options, ...) so editors/nixd can offer completion
      # and docs for perSystem options like treefmt and pre-commit.
      debug = true;

      imports = [
        {
          perSystem = {system, ...}: {
            _module.args.pkgs = import inputs.nixpkgs {
              inherit system;

              # Allow unfree packages like 1Password CLI
              config.allowUnfree = true;

              overlays = [(import ./overlays)];
            };
          };
        }
        inputs.git-hooks.flakeModule
        inputs.treefmt.flakeModule
      ];

      perSystem = {
        config,
        inputs',
        lib,
        pkgs,
        ...
      }: {
        treefmt = {
          projectRootFile = "flake.nix";

          programs = {
            alejandra.enable = true;
            biome.enable = true;
            ruff-format.enable = true;
            stylua.enable = true;

            shfmt = {
              enable = true;
              indent_size = 4;
              simplify = false;
              includes = [
                "*.bash"
                "*.sh"
                "modules/home/aerc/aerc-signature"
                "modules/home/aerc/filters/pgp-keys"
                "modules/home/aerc/hooks/mail-received"
                "modules/home/bash/bash_logout"
                "modules/home/git/git-user"
                "modules/home/kubernetes/kubectl-cc"
                "modules/home/kubernetes/kubectl-prompt"
                "modules/home/kubernetes/kubectl-setns"
                "modules/home/programs/substr"
                "modules/home/tmux/fzf-sessions"
                "modules/home/tmux/session-input"
              ];
            };
          };

          settings = {
            excludes = [
              # flake.lock is managed by nix
              "*/flake.lock"
              # lazy.nvim manages these lockfiles
              "*/lazy-lock.json"
            ];

            formatter.shfmt.options = [
              "--case-indent"
              "--language-dialect"
              "bash"
            ];
          };
        };

        pre-commit.settings = {
          hooks = {
            luacheck.enable = true;

            # markdownlint-cli2 reads .markdownlint-cli2.yaml from the repo root.
            # Defined as a custom hook because the predefined `markdownlint` hook
            # wraps markdownlint-cli (v1), which uses inline config instead.
            markdownlint-cli2 = {
              enable = true;
              name = "markdownlint-cli2";
              entry = lib.getExe pkgs.markdownlint-cli2;
              files = "\\.md$";
            };
            nib = {
              enable = true;
              name = "nib";
              entry = "${lib.getExe inputs'.nib.packages.default} check";
              files = "\\.nix$";
            };
            reuse.enable = true;
            ruff.enable = true;
            shellcheck = {
              enable = true;
              types_or = lib.mkForce [];
              files = lib.concatStringsSep "|" [
                "\\.sh$"
                "^modules/home/aerc/aerc-signature$"
                "^modules/home/aerc/filters/pgp-keys$"
                "^modules/home/aerc/hooks/mail-received$"
                "^modules/home/bash/bash_logout$"
                "^modules/home/git/git-user$"
                "^modules/home/kubernetes/kubectl-cc$"
                "^modules/home/kubernetes/kubectl-prompt$"
                "^modules/home/kubernetes/kubectl-setns$"
                "^modules/home/programs/substr$"
                "^modules/home/tmux/fzf-sessions$"
                "^modules/home/tmux/session-input$"
              ];
              args = [
                "--shell"
                "bash"
                "--external-sources"
              ];
            };

            # Run treefmt as a hook so commits are formatted
            treefmt.enable = true;
          };

          package = pkgs.prek;
        };

        packages.nix-conf = mkNixConf pkgs [
          ./modules/home/nix/conf.d/nix.conf
          ./modules/home/nix/conf.d/numtide.conf
        ];

        checks.neovim = pkgs.callPackage ./modules/home/neovim/checks.nix {};

        devShells.default = pkgs.mkShellNoCC {
          inputsFrom = [
            config.pre-commit.devShell
            config.treefmt.build.devShell
          ];

          packages = with pkgs;
            [
              bashInteractive
              bun
              fish
              lua-language-server
              luajitPackages.luacheck
              markdownlint-cli2
              (python3.withPackages (ps: [
                ps.matplotlib
                ps.pyyaml
              ]))
              reuse
              ruff
              shellcheck
              ty
              vscode-langservers-extracted
              zsh
            ]
            ++ [
              inputs.nib.packages.${pkgs.stdenv.hostPlatform.system}.default
            ];

          # Dependencies of the review Neovim plugin's tests, also used by its
          # .luarc.json for completion
          env = {
            REVIEW_TEST_FUGITIVE = pkgs.vimPlugins.vim-fugitive;
            REVIEW_TEST_MINI = pkgs.vimPlugins.mini-nvim;
          };

          # Nix's Python setup-hooks (triggered by `reuse` and
          # `python3.withPackages` above) export PYTHONPATH into this shell so
          # build-time tooling can see those packages. That's not
          # needed here — `reuse`'s wrapper and the withPackages interpreter
          # already know where their own site-packages live — and a leaked
          # PYTHONPATH breaks unrelated tools invoked from this shell (e.g.
          # other Python-based CLIs with their own bundled interpreter).
          shellHook =
            # bash
            ''
              unset PYTHONPATH
            '';
        };
      };

      flake = {
        # Export all dotfiles for external consumers
        inherit homeModules;

        # Re-export helpers so downstream flakes (e.g. flakes/work) can build
        # their own machine configurations against this repo's modules, and
        # generate their own `homeModules` from a modules directory
        lib = {
          inherit mkHome mkModules mkNixConf pkgsFor;
        };

        homeConfigurations = {
          "tristan957@c-3po" = mkHome (import ./machines/c-3po.nix);
        };
      };
    });
}
