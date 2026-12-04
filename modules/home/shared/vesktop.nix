{
  lib,
  pkgs,
  ...
}: let
  slateTorii = pkgs.runCommand "slate-torii-vesktop.css" {} ''
    cat ${./slate-torii-vesktop.css} > "$out"
    printf '\n#app-mount { background-image: linear-gradient(rgba(15, 17, 19, 0.80), rgba(15, 17, 19, 0.80)), url("data:image/png;base64,' >> "$out"
    ${pkgs.coreutils}/bin/base64 -w 0 ${../macos/t3code/slate-torii.png} >> "$out"
    printf '") !important; }\n' >> "$out"
  '';
in {
  catppuccin.vesktop.enable = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin false;
  home.file."Library/Application Support/vesktop/settings/quickCss.css".source =
    lib.mkIf pkgs.stdenv.hostPlatform.isDarwin slateTorii;

  programs.vesktop = {
    enable = true;
    package = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin null;
    settings = {
      discordBranch = "stable";
      minimizeToTray = false;
      arRPC = true;
      splashColor = "rgb(205, 214, 244)";
      splashBackground = "rgb(17, 17, 27)";
      tray = false;
    };
    vencord.settings = {
      autoUpdate = false;
      autoUpdateNotification = true;
      useQuickCss = true;
      themeLinks = lib.optionals (!pkgs.stdenv.hostPlatform.isDarwin) [
        "https://catppuccin.github.io/discord/dist/catppuccin-mocha.theme.css"
      ];
      eagerPatches = false;
      enabledThemes = [];
      enableReactDevtools = false;
      frameless = false;
      transparent = false;
      winCtrlQ = false;
      disableMinSize = false;
      winNativeTitleBar = false;

      notifications = {
        timeout = 5000;
        position = "bottom-right";
        useNative = "not-focused";
        logLimit = 50;
      };

      cloud = {
        authenticated = false;
        url = "https://api.vencord.dev/";
        settingsSync = false;
      };

      uiElements = {
        chatBarButtons = {};
        messagePopoverButtons = {};
      };

      plugins = {
        # ── APIs (required by other plugins) ────────────────────────────
        ChatInputButtonAPI = {
          enabled = true;
        };
        CommandsAPI = {
          enabled = true;
        };
        MessageAccessoriesAPI = {
          enabled = true;
        };
        MessageEventsAPI = {
          enabled = true;
        };
        MessagePopoverAPI = {
          enabled = true;
        };
        UserSettingsAPI = {
          enabled = true;
        };
        BadgeAPI = {
          enabled = true;
        };

        # ── Core / always-on ────────────────────────────────────────────
        CrashHandler = {
          enabled = true;
        };
        NoTrack = {
          enabled = true;
          disableAnalytics = true;
        };
        Settings = {
          enabled = true;
          settingsLocation = "aboveNitro";
        };
        SupportHelper = {
          enabled = true;
        };

        # ── Active plugins ──────────────────────────────────────────────
        AlwaysAnimate = {
          enabled = true;
        };
        AlwaysTrust = {
          enabled = true;
          domain = true;
          file = true;
        };
        BiggerStreamPreview = {
          enabled = true;
        };
        ClearURLs = {
          enabled = true;
        };
        DisableDeepLinks = {
          enabled = true;
        };

        FakeNitro = {
          enabled = true;
          enableStickerBypass = true;
          enableStreamQualityBypass = true;
          enableEmojiBypass = true;
          transformEmojis = true;
          transformStickers = true;
          transformCompoundSentence = false;
        };

        ImageZoom = {
          enabled = true;
          size = 288.9286998202517;
          zoom = 12.632589654977004;
          saveZoomValues = true;
          nearestNeighbour = false;
          square = false;
          invertScroll = true;
          zoomSpeed = 0.6636908328340324;
        };

        PictureInPicture = {
          enabled = true;
          loop = true;
        };
        ReverseImageSearch = {
          enabled = true;
        };

        Translate = {
          enabled = true;
          autoTranslate = false;
          showChatBarButton = true;
          receivedInput = "auto";
          service = "google";
          receivedOutput = "en";
          sentInput = "auto";
          sentOutput = "en";
        };

        ValidUser = {
          enabled = true;
        };
        VolumeBooster = {
          enabled = true;
          multiplier = 2.5;
        };
        WebContextMenus = {
          enabled = true;
        };
        WebKeybinds = {
          enabled = true;
        };
        WebScreenShareFixes = {
          enabled = true;
        };
        YoutubeAdblock = {
          enabled = true;
        };
      };
    };
  };
}
