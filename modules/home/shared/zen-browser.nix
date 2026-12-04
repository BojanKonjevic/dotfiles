{
  config,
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
      crust = "#141618";
      mantle = "#16181a";
      surface0 = "#2b2626";
      surface1 = "#3b302e";
      surface2 = "#51403c";
      text = "#f0f2f5";
      mauve = "#bc9287";
      blue = "#bc9287";
    };
  accentHover =
    if isDarwin
    then "#cda69a"
    else "rgb(217, 191, 249)";
  accentActive =
    if isDarwin
    then "#b18479"
    else "rgb(223, 167, 247)";
  zenBase =
    if isDarwin
    then "Library/Application Support/zen"
    else ".zen";
  zenProfile = "${config.home.username}.default";
in {
  programs.zen-browser = {
    enable = true;
    policies = {
      SearchEngines = {
        Default = "Google EN";
        Add = [
          {
            Name = "Google EN";
            URLTemplate = "https://www.google.com/search?q={searchTerms}&hl=en&gl=us";
            Method = "GET";
            IconURL = "https://www.google.com/favicon.ico";
            SuggestURLTemplate = "https://www.google.com/complete/search?client=firefox&q={searchTerms}";
          }
        ];
      };
      DisableAppUpdate = true;
      DisableTelemetry = true;
      ExtensionSettings = {
        "uBlock0@raymondhill.net" = {
          install_url = "https://addons.mozilla.org/firefox/downloads/latest/ublock-origin/latest.xpi";
          installation_mode = "force_installed";
        };
        "sponsorBlocker@ajay.app" = {
          install_url = "https://addons.mozilla.org/firefox/downloads/latest/sponsorblock/latest.xpi";
          installation_mode = "force_installed";
        };
        "{762f9885-5a13-4abd-9c77-433dcd38b8fd}" = {
          install_url = "https://addons.mozilla.org/firefox/downloads/latest/return-youtube-dislikes/latest.xpi";
          installation_mode = "force_installed";
        };
        "jid1-93WyvpgvxzGATw@jetpack" = {
          install_url = "https://addons.mozilla.org/firefox/downloads/latest/to-google-translate/latest.xpi";
          installation_mode = "force_installed";
        };
        "{d7742d87-e61d-4b78-b8a1-b469842139fa}" = {
          install_url = "https://addons.mozilla.org/firefox/downloads/latest/vimium-ff/latest.xpi";
          installation_mode = "force_installed";
        };
      };
    };
  };
  home.activation.zenInjectConfig = lib.hm.dag.entryAfter ["linkGeneration"] ''
    base="$HOME/${zenBase}"
    mkdir -p "$base"

    userjs_store="${pkgs.writeText "user.js" ''
      user_pref("font.name.monospace.x-western", "${theme.fontName}");
      user_pref("font.name.sans-serif.x-western", "${theme.fontName}");
      user_pref("font.name.serif.x-western", "${theme.fontName}");
      user_pref("font.size.variable.x-western", 14);
      user_pref("layout.css.prefers-color-scheme.content-override", 0);
      user_pref("browser.display.document_color_use", 0);
      user_pref("layers.acceleration.force-enabled", true);
      user_pref("general.smoothScroll", true);
      user_pref("general.autoScroll", true);
      user_pref("network.dns.disablePrefetch", true);
      user_pref("network.prefetch-next", false);
      user_pref("network.http.speculative-parallel-limit", 0);
      user_pref("signon.rememberSignons", false);
      user_pref("privacy.globalprivacycontrol.was_ever_enabled", true);
      user_pref("privacy.clearOnShutdown_v2.formdata", true);
      user_pref("browser.tabs.allow_transparent_browser", true);
      user_pref("browser.link.open_newwindow.restriction", 0);
      user_pref("browser.shell.checkDefaultBrowser", false);
      user_pref("browser.warnOnQuitShortcut", false);
      user_pref("browser.aboutConfig.showWarning", false);
      user_pref("browser.search.separatePrivateDefault", false);
      ${lib.optionalString isDarwin ''
        user_pref("zen.theme.accent-color", "${colors.mauve}");
        user_pref("zen.urlbar.replace-newtab", true);
      ''}
      user_pref("browser.newtabpage.activity-stream.showSearch", false);
      user_pref("browser.newtabpage.activity-stream.feeds.topsites", true);
      user_pref("accessibility.typeaheadfind.flashBar", 0);
      user_pref("devtools.responsive.reloadNotification.enabled", false);
      user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);
      user_pref("extensions.autoDisableScopes", 0);
      user_pref("zen.tabs.vertical.right-side", true);
      user_pref("zen.tabs.show-newtab-vertical", false);
      user_pref("zen.view.compact.hide-tabbar", true);
      user_pref("zen.view.compact.hide-toolbar", true);
      user_pref("zen.view.compact.show-sidebar-and-toolbar-on-hover", true);
      user_pref("zen.view.compact.toolbar-flash-popup", false);
      user_pref("zen.view.compact.sidebar-keep-hover-duration", 150);
      user_pref("zen.view.show-newtab-button-top", false);
      user_pref("zen.workspaces.continue-where-left-off", true);
      user_pref("intl.locale.requested", "en-US");
      user_pref("browser.search.region", "US");
      user_pref("browser.search.detectCurrentRegion", false);
      user_pref("browser.search.geoSpecificDefaults", false);
      user_pref("browser.search.geoip.url", "");
      user_pref("geo.enabled", false);
      user_pref("geo.provider.network.url", "");
      user_pref("geo.provider.use_gpsd", false);
      user_pref("geo.provider.use_geoclue", false);
    ''}"

    # Inject our config into every profile Zen has (both bojan.default
    # and any auto-created Profiles/*). Zen manages its own profiles;
    # we just make sure our preferences and chrome CSS are present.
    for profile_dir in "$base"/*.default/ "$base"/Profiles/*/; do
      [ -d "$profile_dir" ] || continue

      # user.js — applied on every startup
      cp -f "$userjs_store" "$profile_dir/user.js"
      chmod 644 "$profile_dir/user.js"

      # chrome/ CSS — copy from the home-manager managed originals,
      # skipping self (same profile dir) to avoid cp error and abort.
      mkdir -p "$profile_dir/chrome"
      for css in userChrome.css userContent.css ${lib.optionalString isDarwin "slate-torii.png"}; do
        src="$base/${zenProfile}/chrome/$css"
        if [ -f "$src" ] && [ "$profile_dir" != "$base/${zenProfile}/" ]; then
          cp -fL "$src" "$profile_dir/chrome/$css"
        fi
      done
    done
  '';

  home.file."${zenBase}/${zenProfile}/chrome/slate-torii.png".source =
    lib.mkIf isDarwin ../macos/t3code/slate-torii.png;

  home.file."${zenBase}/${zenProfile}/chrome/userChrome.css".text = ''
    :root {
      --zen-primary-color: ${colors.mauve} !important;
      --zen-colors-primary: ${colors.surface0} !important;
      --zen-colors-secondary: ${colors.surface0} !important;
      --zen-colors-tertiary: ${colors.mantle} !important;
      --zen-themed-toolbar-bg: ${colors.mantle} !important;
      --zen-main-browser-background: ${colors.mantle} !important;
      --zen-view-background: ${colors.base} !important;
    }

    #zen-sidebar,
    #sidebar-box,
    #sidebar-splitter,
    #zen-sidepanel,
    #zen-workspaces-box,
    #zen-workspaces-button,
    #tabbrowser-tabs {
      background-color: ${colors.crust} !important;
      color: ${colors.text} !important;
      border-color: ${colors.surface0} !important;
    }

    #tabbrowser-tabs .tabbrowser-tab[selected="true"],
    #tabbrowser-tabs .tabbrowser-tab[visuallyselected="true"],
    #zen-workspaces-button[active],
    #zen-workspaces-button[selected] {
      background-color: ${colors.surface0} !important;
      color: ${colors.mauve} !important;
      border-inline-start-color: ${colors.mauve} !important;
    }

    #urlbar[open],
    .urlbarView,
    .urlbarView-results,
    .urlbarView-row,
    .urlbarView-url,
    #urlbar-background,
    #urlbar[breakout][open] > #urlbar-input-container {
      background-color: ${colors.base} !important;
      color: ${colors.text} !important;
    }

    #navigator-toolbox {
      width: 300px !important;
      max-width: 600px !important;
      --zen-sidebar-width: 300px !important;
      --actual-zen-sidebar-width: 300px !important;
    }

    .urlbarView-row[selected] {
      background-color: ${colors.surface0} !important;
    }

    #newtabGrid,
    #newtab-margin,
    .newtab-customize-overlay,
    .browserContainer,
    #newtab-page {
      background-color: ${colors.base} !important;
    }

    #PopupAutoCompleteRichResult,
    menupopup,
    menu,
    menuitem,
    .panel-arrowcontent {
      background-color: ${colors.base} !important;
      color: ${colors.text} !important;
      --arrowpanel-background: ${colors.base} !important;
    }

    toolbarbutton:hover,
    .toolbarbutton-1:hover,
    #zen-workspaces-button:hover {
      background-color: ${colors.surface0} !important;
    }
  '';

  home.file."${zenBase}/${zenProfile}/chrome/userContent.css".text = ''
    @media (prefers-color-scheme: dark) {

      @-moz-document url-prefix("about:") {
        :root {
          --in-content-page-color: ${colors.text} !important;
          --color-accent-primary: ${colors.mauve} !important;
          --color-accent-primary-hover: ${accentHover} !important;
          --color-accent-primary-active: ${accentActive} !important;
          background-color: ${colors.base} !important;
          --in-content-page-background: ${colors.base} !important;
        }
      }

      @-moz-document url("about:newtab"), url("about:home") {
        :root {
          --newtab-background-color: ${colors.base} !important;
          --newtab-background-color-secondary: ${colors.surface0} !important;
          --newtab-element-hover-color: ${colors.surface0} !important;
          --newtab-text-primary-color: ${colors.text} !important;
          --newtab-wordmark-color: ${colors.text} !important;
          --newtab-primary-action-background: ${colors.mauve} !important;
        }
        ${lib.optionalString isDarwin ''
      body {
        background: linear-gradient(rgba(15, 17, 19, 0.72), rgba(15, 17, 19, 0.86)),
          url("slate-torii.png") center / cover no-repeat fixed !important;
      }
      .outer-wrapper {
        background: transparent !important;
      }
    ''}
        .icon { color: ${colors.mauve} !important; }
        .card-outer:is(:hover, :focus, .active):not(.placeholder) .card-title {
          color: ${colors.mauve} !important;
        }
        .top-site-outer .search-topsite {
          background-color: ${colors.blue} !important;
        }
      }

      @-moz-document url-prefix("about:preferences") {
        :root {
          --zen-colors-tertiary: ${colors.mantle} !important;
          --in-content-text-color: ${colors.text} !important;
          --link-color: ${colors.mauve} !important;
          --link-color-hover: ${accentHover} !important;
          --zen-colors-primary: ${colors.surface0} !important;
          --in-content-box-background: ${colors.surface0} !important;
          --zen-primary-color: ${colors.mauve} !important;
        }
        groupbox, moz-card { background: ${colors.base} !important; }
        button, groupbox menulist {
          background: ${colors.surface0} !important;
          color: ${colors.text} !important;
        }
        .main-content { background-color: ${colors.crust} !important; }
        .identity-color-blue      { --identity-tab-color: #8aadf4 !important; --identity-icon-color: #8aadf4 !important; }
        .identity-color-turquoise { --identity-tab-color: #8bd5ca !important; --identity-icon-color: #8bd5ca !important; }
        .identity-color-green     { --identity-tab-color: #a6da95 !important; --identity-icon-color: #a6da95 !important; }
        .identity-color-yellow    { --identity-tab-color: #eed49f !important; --identity-icon-color: #eed49f !important; }
        .identity-color-orange    { --identity-tab-color: #f5a97f !important; --identity-icon-color: #f5a97f !important; }
        .identity-color-red       { --identity-tab-color: #ed8796 !important; --identity-icon-color: #ed8796 !important; }
        .identity-color-pink      { --identity-tab-color: #f5bde6 !important; --identity-icon-color: #f5bde6 !important; }
        .identity-color-purple    { --identity-tab-color: #c6a0f6 !important; --identity-icon-color: #c6a0f6 !important; }
      }

      @-moz-document url-prefix("about:addons") {
        :root {
          --zen-dark-color-mix-base: ${colors.mantle} !important;
          --background-color-box: ${colors.base} !important;
        }
      }

      @-moz-document url-prefix("about:protections") {
        :root {
          --zen-primary-color: ${colors.base} !important;
          --social-color: ${colors.mauve} !important;
          --coockie-color: ${colors.sky} !important;
          --fingerprinter-color: ${colors.yellow} !important;
          --cryptominer-color: ${colors.lavender} !important;
          --tracker-color: ${colors.green} !important;
          --in-content-primary-button-background-hover: ${colors.surface2} !important;
          --in-content-primary-button-text-color-hover: ${colors.text} !important;
          --in-content-primary-button-background: ${colors.surface1} !important;
          --in-content-primary-button-text-color: ${colors.text} !important;
        }
        .card { background-color: ${colors.surface0} !important; }
      }
    }
  '';
}
