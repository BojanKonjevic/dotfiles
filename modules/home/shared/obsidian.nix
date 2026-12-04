{
  lib,
  pkgs,
  theme,
  ...
}: let
  isDarwin = pkgs.stdenv.hostPlatform.isDarwin;
  colors =
    theme
    // lib.optionalAttrs isDarwin {
      base = "#17191b";
      mantle = "#16181a";
      crust = "#141618";
      surface0 = "#302b2e";
      text = "#f0f2f5";
      subtext0 = "#b5aaa8";
      mauve = "#bc9287";
      blue = "#cda69a";
    };
  accentHover =
    if isDarwin
    then "#cda69a"
    else colors.mauve;
  vaultPath = "Documents/Obsidian";
in {
  catppuccin.obsidian.enable = lib.mkIf isDarwin false;

  programs.obsidian = {
    enable = true;

    vaults.${vaultPath}.enable = true;

    defaultSettings = {
      app = {
        defaultViewMode = "source";
        livePreview = true;
      };

      appearance = {
        theme = "obsidian";
        cssTheme = "";
        baseFontSize = 16;
      };

      corePlugins = [
        "file-explorer"
        "global-search"
        "switcher"
        "graph"
        "backlink"
        "outgoing-link"
        "tag-pane"
        "page-preview"
        "templates"
        "note-composer"
        "command-palette"
        "editor-status"
        "markdown-importer"
        "outline"
        "word-count"
        "file-recovery"
      ];

      communityPlugins = [
        (pkgs.stdenvNoCC.mkDerivation rec {
          pname = "obsidian-excalidraw-plugin";
          version = "2.25.2";

          manifestJson = pkgs.fetchurl {
            url = "https://github.com/zsviczian/obsidian-excalidraw-plugin/releases/download/${version}/manifest.json";
            sha256 = "19xlw8520p9lyljvnwyp0bskmb8pf5a6wd5nfifdgfy3m2sfl94c";
          };
          mainJs = pkgs.fetchurl {
            url = "https://github.com/zsviczian/obsidian-excalidraw-plugin/releases/download/${version}/main.js";
            sha256 = "0g3mkwy02yvbmzbwxcfanp705npndf976a0fvimn0sa3v7i6s0bf";
          };
          stylesCss = pkgs.fetchurl {
            url = "https://github.com/zsviczian/obsidian-excalidraw-plugin/releases/download/${version}/styles.css";
            sha256 = "0sc9v5ngzxj0g8i6dbmg44ssz7zpxin2rwkahmcyr09mxqzi2si3";
          };

          dontUnpack = true;
          installPhase = ''
            mkdir -p $out
            cp ${manifestJson} $out/manifest.json
            cp ${mainJs} $out/main.js
            cp ${stylesCss} $out/styles.css
          '';
        })
      ];

      cssSnippets = [
        {
          name =
            if isDarwin
            then "slate-torii"
            else "catppuccin";
          text = ''
            .theme-dark {
              --background-primary: ${colors.base};
              --background-primary-alt: ${colors.mantle};
              --background-secondary: ${colors.mantle};
              --background-secondary-alt: ${colors.crust};
              --background-modifier-border: ${colors.surface0};
              --text-normal: ${colors.text};
              --text-muted: ${colors.subtext0};
              --text-accent: ${colors.mauve};
              --text-accent-hover: ${accentHover};
              --interactive-accent: ${colors.mauve};
              --interactive-accent-hover: ${accentHover};
              --tag-color: ${colors.blue};
            }
          '';
        }
      ];
    };
  };
}
