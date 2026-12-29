{
  lib,
  stdenvNoCC,
  neovim,
}:
stdenvNoCC.mkDerivation {
  pname = "edit-in-app";
  version = "0.1.0";

  # Only the scripts: with the whole directory, every edit to this file would
  # rebuild the package (and everything that depends on it).
  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [
      ./edit-in-app
      ./edit-in-app-edit
    ];
  };
  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    install -Dm755 edit-in-app      $out/bin/edit-in-app
    install -Dm755 edit-in-app-edit $out/bin/edit-in-app-edit

    substituteInPlace $out/bin/edit-in-app \
      --replace-fail @out@ "$out"
    substituteInPlace $out/bin/edit-in-app-edit \
      --replace-fail @nvim@ "${neovim}/bin/nvim"
  '';

  meta = {
    description = "Write into any macOS text field with Ghostty + nvim";
    platforms = lib.platforms.darwin;
    mainProgram = "edit-in-app";
  };
}
