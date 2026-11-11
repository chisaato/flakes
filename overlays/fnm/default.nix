final: prev: {
  # PR 585850: fnm: fix build with system zstd
  fnm = prev.fnm.overrideAttrs (oldAttrs: {
    nativeBuildInputs = (oldAttrs.nativeBuildInputs or [ ]) ++ [ prev.pkg-config ];
    buildInputs = (oldAttrs.buildInputs or [ ]) ++ [ prev.zstd ];
  });
}
