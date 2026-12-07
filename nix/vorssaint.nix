# Vorssaint (https://github.com/vorssaint/vorssaint-utils), not in nixpkgs.
# Packages the official release DMG. To update: bump version and hash
# (hash: `nix store prefetch-file <url>`).
{ stdenvNoCC, fetchurl, _7zz, lib }:

stdenvNoCC.mkDerivation rec {
  pname = "vorssaint";
  version = "3.4.6";

  src = fetchurl {
    url = "https://github.com/vorssaint/vorssaint-utils/releases/download/v${version}/Vorssaint-${version}.dmg";
    hash = "sha256-OK3N/XaFAs8UuSbv9zxb4bjEG1wAjvnwzghiBPhhad4=";
  };

  # 7zz also handles APFS disk images, which undmg can't
  nativeBuildInputs = [ _7zz ];
  sourceRoot = ".";
  unpackPhase = "7zz x -snld $src >/dev/null";

  installPhase = ''
    mkdir -p $out/Applications
    cp -R Vorssaint/Vorssaint.app $out/Applications/
  '';

  meta = {
    description = "Free and open-source macOS menu bar toolkit";
    homepage = "https://github.com/vorssaint/vorssaint-utils";
    license = lib.licenses.gpl3Only;
    platforms = lib.platforms.darwin;
  };
}
