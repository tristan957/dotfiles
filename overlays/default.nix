_final: prev: {
  # The tests always fail on Rust 1.100. Remove once this reaches
  # nixpkgs-unstable: https://github.com/NixOS/nixpkgs/pull/606973
  sequoia-sq = prev.sequoia-sq.overrideAttrs {doCheck = false;};

  # LLDB 23 runs `xcrun codesign` on Darwin, which the sandbox lacks. Remove
  # once this reaches nixpkgs-unstable:
  # https://github.com/NixOS/nixpkgs/pull/567008
  lldb =
    if prev.stdenv.hostPlatform.isDarwin
    then
      prev.lldb.overrideAttrs (old: {
        nativeBuildInputs = old.nativeBuildInputs ++ [prev.darwin.sigtool];
        cmakeFlags = old.cmakeFlags ++ ["-DCMAKE_CODESIGN=codesign"];
      })
    else prev.lldb;

  # Tell nix-flatpak to use the system flatpak
  flatpak = prev.writeShellScriptBin "flatpak" ''
    exec /usr/bin/flatpak "$@"
  '';
}
