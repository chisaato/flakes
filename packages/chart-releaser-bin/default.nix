{
  stdenv,
  sources,
  lib,
  installShellFiles,
}:

stdenv.mkDerivation {
  pname = "chart-releaser-bin";
  inherit (sources.chart-releaser-bin) version src;

  nativeBuildInputs = [ installShellFiles ];

  sourceRoot = ".";

  installPhase = ''
    install -Dm755 cr $out/bin/cr
    installShellCompletion --cmd cr \
      --bash <($out/bin/cr completion bash) \
      --zsh <($out/bin/cr completion zsh) \
      --fish <($out/bin/cr completion fish)
  '';

  meta = with lib; {
    description = "Hosting Helm Charts via GitHub Pages and Releases (binary distribution)";
    homepage = "https://github.com/helm/chart-releaser";
    license = licenses.asl20;
    platforms = [ "x86_64-linux" ];
    mainProgram = "cr";
  };
}
