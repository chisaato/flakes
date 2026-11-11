{
  stdenv,
  sources,
  lib,
  installShellFiles,
}:

stdenv.mkDerivation {
  pname = "pixi-bin";
  inherit (sources.pixi-bin) version src;

  nativeBuildInputs = [ installShellFiles ];

  sourceRoot = ".";

  installPhase = ''
    install -Dm755 pixi $out/bin/pixi
    installShellCompletion --cmd pixi \
      --bash <($out/bin/pixi completion --shell bash) \
      --zsh <($out/bin/pixi completion --shell zsh) \
      --fish <($out/bin/pixi completion --shell fish)
  '';

  meta = with lib; {
    description = "Package management made easy (musl binary distribution)";
    homepage = "https://github.com/prefix-dev/pixi";
    license = licenses.bsd3;
    platforms = [ "x86_64-linux" ];
    mainProgram = "pixi";
  };
}
