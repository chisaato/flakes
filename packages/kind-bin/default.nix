{
  stdenv,
  sources,
  lib,
  installShellFiles,
}:

stdenv.mkDerivation {
  pname = "kind-bin";
  inherit (sources.kind-bin) version src;

  dontUnpack = true;

  nativeBuildInputs = [ installShellFiles ];

  installPhase = ''
    install -Dm755 $src $out/bin/kind
    installShellCompletion --cmd kind \
      --bash <($out/bin/kind completion bash) \
      --zsh <($out/bin/kind completion zsh) \
      --fish <($out/bin/kind completion fish)
  '';

  meta = with lib; {
    description = "Kubernetes in Docker from Kubernetes-sigs official release";
    homepage = "https://kind.sigs.k8s.io/";
    license = licenses.asl20;
    platforms = [ "x86_64-linux" ];
    mainProgram = "kind";
  };
}
