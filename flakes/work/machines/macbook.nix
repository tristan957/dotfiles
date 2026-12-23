{
  system = "aarch64-darwin";

  machine = {
    config,
    homeModules,
    inputs,
    lib,
    pkgs,
    ...
  }: let
    root = "${config.home.homeDirectory}/dotfiles";
  in {
    imports =
      (with inputs.dotfiles.homeModules; [
        _1password
        aerc
        asciinema
        awscli
        bash
        bat
        bun
        cargo
        chawan
        clangd
        comlink
        delta
        deno
        devenv
        difftastic
        direnv
        dotnet
        editline
        fastmail
        fd
        fish
        fonts
        fzf
        ghostty
        git
        git-absorb
        github
        glow
        go
        helix
        hunk
        hut
        jj
        jq
        just
        lazygit
        less
        macos
        man
        mcp
        meson
        mjmap
        neovim
        nh
        nix
        node
        nushell
        opencode
        pg-ddx
        programs
        psql
        python
        readline
        rex
        ripgrep
        rlwrap
        ruff
        rustup
        skills
        tangled
        testcontainers
        ty
        uv
        vercel
        yazi
        zoxide
        zsh
      ])
      ++ (with homeModules; [
        go
        jj
      ]);

    home.username = "dbltap";
    home.homeDirectory = "/Users/dbltap";
    home.stateVersion = "25.11";

    programs.nh.homeFlake = "${root}/flakes/work";

    home.packages = with pkgs;
      [
        _1password-cli
        alejandra
        ast-grep
        basedpyright
        bash-language-server
        cascadia-code
        codespell
        copilot-language-server
        coreutils-full
        curlFull
        delve
        diffutils
        findutils
        fish-lsp
        gawk
        glab
        gnumake
        gnupatch
        gnused
        gnutar
        golangci-lint
        gopls
        gum
        harper
        jdt-language-server
        lazygit
        lldb
        lua-language-server
        miller
        moreutils
        # muon
        ninja
        nix-auth
        nixd
        opentofu
        pkgconf
        postgres-language-server
        pyrefly
        reuse
        (lib.hiPrio rust-analyzer)
        # samurai
        scdoc
        sequin
        sequoia-sq
        shellcheck
        shfmt
        stylua
        svelte-language-server
        time
        tinymist
        tofu-ls
        tokei
        tombi
        tree-sitter
        trurl
        ts_query_ls
        typescript
        typst
        vhs
        vscode-langservers-extracted
        which
        yaml-language-server
        yq
      ]
      ++ [
        inputs.nib.packages.${pkgs.stdenv.hostPlatform.system}.default
      ];
  };
}
