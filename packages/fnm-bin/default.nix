{
  stdenv,
  sources,
  lib,
  unzip,
  installShellFiles,
  autoPatchelfHook,
  zlib,
}:

stdenv.mkDerivation {
  pname = "fnm-bin";
  inherit (sources.fnm-bin) version src;

  nativeBuildInputs = [
    unzip
    installShellFiles
    autoPatchelfHook
  ];

  buildInputs = [
    stdenv.cc.cc.lib
    zlib
  ];

  sourceRoot = ".";

  installPhase = ''
    install -Dm755 fnm $out/bin/fnm
    installShellCompletion --cmd fnm \
      --bash <($out/bin/fnm completions --shell bash) \
      --zsh <($out/bin/fnm completions --shell zsh) \
      --fish <($out/bin/fnm completions --shell fish)
  '';

  meta = with lib; {
    description = "Fast and simple Node.js version manager, built in Rust (binary distribution)";
    homepage = "https://github.com/Schniz/fnm";
    license = licenses.gpl3Only;
    platforms = [ "x86_64-linux" ];
    mainProgram = "fnm";
  };
}
