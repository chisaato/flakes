{
  stdenv,
  sources,
  lib,
}:

stdenv.mkDerivation {
  pname = "cosign-bin";
  inherit (sources.cosign-bin) version src;

  dontUnpack = true;

  installPhase = ''
    install -Dm755 $src $out/bin/cosign
  '';

  meta = with lib; {
    description = "Code Signing and Transparency for Containers (binary release)";
    homepage = "https://github.com/sigstore/cosign";
    license = licenses.asl20;
    platforms = [ "x86_64-linux" ];
    mainProgram = "cosign";
  };
}
