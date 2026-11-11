{
  stdenv,
  sources,
  lib,
  autoPatchelfHook,
}:

stdenv.mkDerivation {
  pname = "minikube-bin";
  inherit (sources.minikube-bin) version src;

  dontUnpack = true;

  nativeBuildInputs = [ autoPatchelfHook ];

  installPhase = ''
    install -Dm755 $src $out/bin/minikube
  '';

  meta = with lib; {
    description = "Minikube from official Google Storage release (storage.googleapis.com)";
    homepage = "https://minikube.sigs.k8s.io/";
    license = licenses.asl20;
    platforms = [ "x86_64-linux" ];
    mainProgram = "minikube";
  };
}
