{lib, ...}: {
  home.activation.t3codeTheme = lib.hm.dag.entryAfter ["writeBoundary"] ''
    themeDir="$HOME/.t3/userdata/themes"
    run mkdir -p "$themeDir"
    if [[ ! -e "$themeDir/slate-torii.json" && ! -L "$themeDir/slate-torii.json" ]]; then
      run /usr/bin/install -m 644 ${./slate-torii.json} "$themeDir/slate-torii.json"
    fi
    if [[ ! -e "$themeDir/slate-torii.png" && ! -L "$themeDir/slate-torii.png" ]]; then
      run /usr/bin/install -m 644 ${./slate-torii.png} "$themeDir/slate-torii.png"
    fi
  '';
}
