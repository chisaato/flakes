{
  stdenv,
  sources,
  lib,
}:

stdenv.mkDerivation {
  pname = "git-credential-oauth-bin";
  inherit (sources.git-credential-oauth-bin) version src;
  sourceRoot = ".";

  installPhase = ''
    install -Dm755 git-credential-oauth $out/bin/git-credential-oauth
  '';

  meta = with lib; {
    description = "Git credential helper that securely authenticates to GitHub, GitLab and BitBucket using OAuth (binary distribution)";
    homepage = "https://github.com/hickford/git-credential-oauth";
    license = licenses.asl20;
    platforms = [ "x86_64-linux" ];
    mainProgram = "git-credential-oauth";
  };
}
