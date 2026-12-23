{
  system = "x86_64-linux";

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
    imports = with homeModules; [
      _1password
      aerc
      bash
      bat
      cargo
      chawan
      clangd
      comlink
      deno
      delta
      desktop-database
      devenv
      difftastic
      direnv
      dotnet
      editline
      fastmail
      fedora
      fish
      flatpak
      fonts
      fzf
      gdb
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
      just
      kubernetes
      lazygit
      less
      man
      mcp
      meson
      mjmap
      neovim
      nh
      nix
      node
      opencode
      pg-ddx
      programs
      psql
      ptyxis
      python
      readline
      rex
      ripgrep
      rlwrap
      rustup
      skills
      tangled
      testcontainers
      tmpfiles
      vercel
      yazi
      zoxide
      zsh
    ];

    home.username = "tristan957";
    home.homeDirectory = "/home/tristan957";
    home.stateVersion = "25.11";

    programs.nh.homeFlake = "${root}";

    home.packages = with pkgs;
      [
        alejandra
        ast-grep
        bash-language-server
        copilot-language-server
        fish-lsp
        flyctl
        harper
        jdt-language-server
        lua-language-server
        nix-auth
        nixd
        (lib.hiPrio rust-analyzer)
        shfmt
        svelte-language-server
        tombi
        typescript
        vacuum-go
        vscode-langservers-extracted
        yaml-language-server
        zls
      ]
      ++ [
        inputs.nib.packages.${pkgs.stdenv.hostPlatform.system}.default
      ];
  };
}
