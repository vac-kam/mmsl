# Boring Notch (https://github.com/TheBoredTeam/boring.notch), not in nixpkgs.
# Packages the official release DMG. To update: bump version and hash
# (hash: `nix store prefetch-file <url>`).
{ stdenvNoCC, fetchurl, _7zz, lib }:

stdenvNoCC.mkDerivation rec {
  pname = "boring-notch";
  version = "2.7.3";

  src = fetchurl {
    url = "https://github.com/TheBoredTeam/boring.notch/releases/download/v${version}/boringNotch.dmg";
    hash = "sha256-I3hjglSNM8WbMJ21WOUTqS4/lbY9YRVE3N310ZbkZpg=";
  };

  # 7zz also handles APFS disk images, which undmg can't
  nativeBuildInputs = [ _7zz ];
  sourceRoot = ".";
  unpackPhase = "7zz x -snld $src >/dev/null";

  installPhase = ''
    mkdir -p $out/Applications
    cp -R boringNotch.app $out/Applications/
  '';

  meta = {
    description = "Dynamic Island-like notch for macOS";
    homepage = "https://github.com/TheBoredTeam/boring.notch";
    license = lib.licenses.gpl3Only;
    platforms = lib.platforms.darwin;
  };
}
