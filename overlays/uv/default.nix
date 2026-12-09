final: prev: {
  uv = prev.symlinkJoin {
    name = "uv-${prev.uv.version}";
    paths = [ prev.uv ];
    nativeBuildInputs = [ prev.makeWrapper ];
    postBuild = ''
      rm $out/bin/uv
      [ -e $out/bin/uvx ] && rm $out/bin/uvx

      WRAPPER_RUN='
        if [ -z "$UV_CACHE_DIR" ]; then
          _is_tool=0
          _skip_next=""
          _target_dir="$PWD"

          for _arg in "$@"; do
            if [ -n "$_skip_next" ]; then
              if [ "$_skip_next" = "dir" ]; then
                _target_dir="$_arg"
              fi
              _skip_next=""
              continue
            fi
            case "$_arg" in
              --) break ;;
              --directory|-d|--project|-p)
                _skip_next="dir"
                ;;
              --directory=*|--project=*)
                _target_dir="''${_arg#*=}"
                ;;
              --config-file|-c|--cache-dir|--color)
                _skip_next="opt"
                ;;
              --config-file=*|--cache-dir=*|--color=*) ;;
              -*) ;;
              *)
                if [ "$_arg" = "tool" ]; then
                  _is_tool=1
                fi
                break
                ;;
            esac
          done

          if [ "$_is_tool" -eq 0 ]; then
            if [ -n "$_target_dir" ] && [ -d "$_target_dir" ]; then
              _cur=$(cd "$_target_dir" 2>/dev/null && pwd -P)
            else
              _cur="$PWD"
            fi
            _cur_dev=$(stat -c %d "$_cur" 2>/dev/null)
            if [ -n "$_cur_dev" ]; then
              while [ "$_cur" != "/" ]; do
                _parent=$(dirname "$_cur")
                _parent_dev=$(stat -c %d "$_parent" 2>/dev/null)
                if [ "$_parent_dev" != "$_cur_dev" ]; then
                  break
                fi
                _cur="$_parent"
              done
              if [ "$_cur" != "/" ]; then
                export UV_CACHE_DIR="$_cur/.cache/uv"
              fi
            fi
          fi
        fi
      '

      makeWrapper ${prev.uv}/bin/uv $out/bin/uv \
        --run "$WRAPPER_RUN"

      if [ -e ${prev.uv}/bin/uvx ]; then
        makeWrapper ${prev.uv}/bin/uvx $out/bin/uvx
      fi
    '';
  };
}
