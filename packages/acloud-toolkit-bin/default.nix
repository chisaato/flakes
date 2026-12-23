{
  stdenv,
  sources,
  lib,
}:

stdenv.mkDerivation {
  pname = "acloud-toolkit-bin";
  inherit (sources.acloud-toolkit-bin) version src;

  sourceRoot = ".";

  installPhase = ''
    mkdir -p $out/bin
    cp acloud-toolkit $out/bin/
    chmod +x $out/bin/acloud-toolkit
  '';

  meta = with lib; {
    description = "A CLI tool to aid in the automation of common and repetitive Kubernetes tasks";
    longDescription = ''
      acloud-toolkit is a powerful CLI for Kubernetes automation, specializing in:
      - CSI snapshot management (create, restore, import, list)
      - Volume migration between storage classes
      - Volume synchronization between persistent volumes
      - Persistent volume resizing
      - Orphaned volumes and snapshots cleanup
    '';
    homepage = "https://github.com/avisi-cloud/acloud-toolkit";
    license = licenses.asl20;
    platforms = [ "x86_64-linux" ];
    mainProgram = "acloud-toolkit";
  };
}
