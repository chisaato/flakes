{
  stdenv,
  sources,
  lib,
  unzip,
  installShellFiles,
}:

stdenv.mkDerivation {
  pname = "packer-bin";
  inherit (sources.packer-bin) version src;

  nativeBuildInputs = [
    unzip
    installShellFiles
  ];

  sourceRoot = ".";

  installPhase = ''
    install -Dm755 packer $out/bin/packer
  '';

  meta = with lib; {
    description = "Tool for creating identical machine images for multiple platforms (official binary)";
    homepage = "https://www.packer.io";
    license = licenses.bsl11;
    platforms = [ "x86_64-linux" ];
    mainProgram = "packer";
  };
}
