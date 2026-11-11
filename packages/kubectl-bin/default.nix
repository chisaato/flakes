{
  stdenv,
  sources,
  lib,
  installShellFiles,
}:

stdenv.mkDerivation {
  pname = "kubectl-bin";
  inherit (sources.kubectl-bin) version src;

  dontUnpack = true;

  nativeBuildInputs = [ installShellFiles ];

  installPhase = ''
    install -Dm755 $src $out/bin/kubectl
    installShellCompletion --cmd kubectl \
      --bash <($out/bin/kubectl completion bash) \
      --zsh <($out/bin/kubectl completion zsh) \
      --fish <($out/bin/kubectl completion fish)
  '';

  meta = with lib; {
    description = "Kubernetes CLI from official Google/K8s release (dl.k8s.io)";
    homepage = "https://kubernetes.io/docs/reference/kubectl/";
    license = licenses.asl20;
    platforms = [ "x86_64-linux" ];
    mainProgram = "kubectl";
  };
}
