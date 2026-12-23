{
  stdenv,
  sources,
  lib,
}:

stdenv.mkDerivation {
  pname = "garden-bin";
  inherit (sources.garden-bin) version src;
  sourceRoot = ".";

  installPhase = ''
    install -Dm755 linux-amd64/garden $out/bin/garden
  '';

  meta = with lib; {
    description = "Garden Automation for Kubernetes development and testing.";
    homepage = "https://github.com/garden-io/garden";
    license = licenses.mpl20;
    platforms = [ "x86_64-linux" ];
    mainProgram = "garden";
  };
}
