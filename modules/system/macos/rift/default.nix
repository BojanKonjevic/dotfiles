{userConfig, ...}: {
  homebrew.brews = [
    "acsandmann/tap/rift"
  ];

  home-manager.users.${userConfig.username} = {
    config,
    lib,
    pkgs,
    theme,
    userConfig,
    ...
  }: let
    brewPrefix = "/opt/homebrew";

    ghosttyBundleId = "com.mitchellh.ghostty";

    ksd = pkgs.runCommand "keystroke-daemon" {} ''
      unset SDKROOT DEVELOPER_DIR
      mkdir -p "$out/bin"
      /usr/bin/clang -o "$out/bin/ksd" ${./ksd.c} \
        -framework CoreFoundation \
        -framework CoreGraphics \
        -Wall -O2
    '';

    cursorHide = pkgs.runCommand "cursor-hide" {} ''
      unset SDKROOT DEVELOPER_DIR
      mkdir -p "$out/bin"
      /usr/bin/clang -o "$out/bin/cursor-hide" ${./cursor-hide.m} \
        -framework AppKit \
        -framework CoreFoundation \
        -framework CoreGraphics \
        -Wall -O2
    '';

    # Fast frontmost-app bundle id lookup via NSWorkspace, used by quit-app
    # to decide routing. Sub-millisecond — unlike `osascript` + System
    # Events, which round-trips through Apple Events and adds noticeable
    # latency to every Alt+Shift+Q press.
    frontmostApp = pkgs.runCommand "frontmost-app" {} ''
      unset SDKROOT DEVELOPER_DIR
      mkdir -p "$out/bin"
      /usr/bin/clang -o "$out/bin/frontmost-app" ${./frontmost-app.m} \
        -framework AppKit \
        -fobjc-arc \
        -Wall -O2
    '';

    ksdDir = "${config.home.homeDirectory}/Library/Application Support/ksd";
    ksdSocket = "${ksdDir}/commands.sock";
    desktopLogs = "${config.home.homeDirectory}/Library/Logs/nix-desktop";

    closeWindow = pkgs.writeShellScriptBin "close-window" ''
      exec "${ksd}/bin/ksd" "${ksdSocket}" close
    '';

    newWindow = pkgs.writeShellScriptBin "new-window" ''
      exec "${ksd}/bin/ksd" "${ksdSocket}" new
    '';

    quitApp = pkgs.writeShellScriptBin "quit-app" ''
      frontmost=$(${frontmostApp}/bin/frontmost-app)
      if [ "$frontmost" = "${ghosttyBundleId}" ]; then
        exec "${ksd}/bin/ksd" "${ksdSocket}" quit-ghostty
      fi
      exec "${ksd}/bin/ksd" "${ksdSocket}" quit
    '';

    riftLoginCheck = pkgs.writeShellScript "rift-login-check" ''
      printf '%s Rift login check started\n' "$(/bin/date '+%F %T')"
      for attempt in {1..15}; do
        if displays=$(${pkgs.coreutils}/bin/timeout 2 ${brewPrefix}/bin/rift-cli query displays) &&
           workspaces=$(${pkgs.coreutils}/bin/timeout 2 ${brewPrefix}/bin/rift-cli query workspaces); then
          if printf '%s\n' "$displays" | ${pkgs.jq}/bin/jq -e 'any(.[]; .space != null)' >/dev/null &&
             printf '%s\n' "$workspaces" | ${pkgs.jq}/bin/jq -e 'length > 0' >/dev/null; then
            printf '%s Rift has an active Space and workspaces (attempt %s)\n' "$(/bin/date '+%F %T')" "$attempt"
            exit 0
          fi
          printf 'Attempt %s: IPC responded without an active Space or workspaces\n' "$attempt"
        else
          printf 'Attempt %s: Rift IPC unavailable\n' "$attempt"
        fi
        /bin/sleep 2
      done
      /bin/launchctl print "gui/$(/usr/bin/id -u)/sh.brew.rift" |
        /usr/bin/grep -E 'state =|program =|pid =|last exit code ='
    '';

    bringWindow = pkgs.writeShellScriptBin "bring-window" ''
      ${brewPrefix}/bin/rift-cli execute workspace move-window "$1"
      sleep 0.05
      ${brewPrefix}/bin/rift-cli execute workspace switch "$1"
    '';

    notesWindow = pkgs.writeShellScriptBin "notes-window" ''
      open -n -a Ghostty --args \
        --title="notes-scratch" \
        --window-save-state=never \
        -e /bin/zsh -c 'exec nvim "${userConfig.notesFile}"'

      for i in $(seq 1 10); do
        sleep 0.05
        /usr/bin/osascript -e '
          set W to 960
          set H to 540
          tell application "Finder"
            set {0, 0, sW, sH} to bounds of window of desktop
          end tell
          set x to (sW - W) / 2
          set y to (sH - H) / 2.5
          tell application "System Events"
            tell process "Ghostty"
              try
                set win to first window whose title contains "notes-scratch"
                set position of win to {x, y}
                set size of win to {W, H}
                return true
              on error
                return false
              end try
            end tell
          end tell
        ' 2>/dev/null | grep -q true && break
      done
    '';

    workspaceIndicator = pkgs.runCommand "workspace-indicator" {} ''
      unset SDKROOT DEVELOPER_DIR
      mkdir -p "$out/Applications/RiftWSIndicator.app/Contents/MacOS"
      /usr/bin/clang -o "$out/Applications/RiftWSIndicator.app/Contents/MacOS/RiftWSIndicator" ${./rift-ws-indicator.m} \
        -framework AppKit \
        -fobjc-arc \
        -Wall -O2

      mkdir -p "$out/Applications/RiftWSIndicator.app/Contents/Resources"
      cat > "$out/Applications/RiftWSIndicator.app/Contents/Info.plist" <<EOF
      <?xml version="1.0" encoding="UTF-8"?>
      <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
      <plist version="1.0">
      <dict>
        <key>CFBundleExecutable</key>
        <string>RiftWSIndicator</string>
        <key>CFBundleIdentifier</key>
        <string>org.nix-community.RiftWSIndicator</string>
        <key>CFBundleName</key>
        <string>Rift Workspace Indicator</string>
        <key>CFBundlePackageType</key>
        <string>APPL</string>
        <key>LSUIElement</key>
        <true/>
      </dict>
      </plist>
      EOF
      /usr/bin/plutil -convert binary1 "$out/Applications/RiftWSIndicator.app/Contents/Info.plist"

      mkdir -p "$out/bin"
      ln -s "$out/Applications/RiftWSIndicator.app/Contents/MacOS/RiftWSIndicator" "$out/bin/rift-ws-indicator"
    '';
  in {
    home.packages = [closeWindow newWindow quitApp bringWindow notesWindow workspaceIndicator cursorHide frontmostApp];
    xdg.configFile."rift/config.toml".text = ''
      [settings]
      animate = false
      hot_reload = true
      focus_follows_mouse = false
      mouse_follows_focus = true
      mouse_hides_on_focus = false
      auto_focus_blacklist = [
        "com.apple.dock",
        "com.apple.systemuiserver",
        "com.raycast.macos",
        "com.apple.controlcenter",
      ]

      [settings.ui.menu_bar]
      enabled = false

      [settings.gestures]
      enabled = false

      [settings.layout]
      mode = "bsp"

      [settings.layout.gaps.outer]
      top = ${toString theme.gapsOut}
      left = ${toString theme.gapsOut}
      bottom = ${toString theme.gapsOut}
      right = ${toString theme.gapsOut}

      [settings.layout.gaps.inner]
      horizontal = ${toString theme.gapsIn}
      vertical = ${toString theme.gapsIn}

      [virtual_workspaces]
      enabled = true
      default_workspace_count = 10
      auto_assign_windows = true
      preserve_focus_per_workspace = true
      workspace_auto_back_and_forth = false

      app_rules = [
        { title_substring = "Preferences", floating = true },
        { title_substring = "Settings", floating = true },
        { ax_subrole = "AXDialog", floating = true },
        { app_id = "com.mitchellh.ghostty", title_substring = "notes-scratch", floating = true },
        { app_name = "System Information", manage = false },
        { app_name = "System Settings", manage = false },
        { app_name = "About This Mac", manage = false },
      ]

      [modifier_combinations]
      mod = "Alt"
      modShift = "Alt + Shift"

      [keys]
      "Alt + Z" = "toggle_space_activated"
      "mod + H" = { move_focus = "left" }
      "mod + J" = { move_focus = "down" }
      "mod + K" = { move_focus = "up" }
      "mod + L" = { move_focus = "right" }

      "modShift + H" = { move_node = "left" }
      "modShift + J" = { move_node = "down" }
      "modShift + K" = { move_node = "up" }
      "modShift + L" = { move_node = "right" }

      "mod + 1" = { switch_to_workspace = 0 }
      "mod + 2" = { switch_to_workspace = 1 }
      "mod + 3" = { switch_to_workspace = 2 }
      "mod + 4" = { switch_to_workspace = 3 }
      "mod + 5" = { switch_to_workspace = 4 }
      "mod + 6" = { switch_to_workspace = 5 }
      "mod + 7" = { switch_to_workspace = 6 }
      "mod + 8" = { switch_to_workspace = 7 }
      "mod + 9" = { switch_to_workspace = 8 }
      "mod + 0" = { switch_to_workspace = 9 }

      "modShift + 1" = { exec = ["${bringWindow}/bin/bring-window", "0"] }
      "modShift + 2" = { exec = ["${bringWindow}/bin/bring-window", "1"] }
      "modShift + 3" = { exec = ["${bringWindow}/bin/bring-window", "2"] }
      "modShift + 4" = { exec = ["${bringWindow}/bin/bring-window", "3"] }
      "modShift + 5" = { exec = ["${bringWindow}/bin/bring-window", "4"] }
      "modShift + 6" = { exec = ["${bringWindow}/bin/bring-window", "5"] }
      "modShift + 7" = { exec = ["${bringWindow}/bin/bring-window", "6"] }
      "modShift + 8" = { exec = ["${bringWindow}/bin/bring-window", "7"] }
      "modShift + 9" = { exec = ["${bringWindow}/bin/bring-window", "8"] }
      "modShift + 0" = { exec = ["${bringWindow}/bin/bring-window", "9"] }

      "mod + Q" = { exec = ["${closeWindow}/bin/close-window"] }
      "modShift + Q" = { exec = ["${quitApp}/bin/quit-app"] }
      "mod + V" = "toggle_window_floating"
      "mod + F" = "toggle_fullscreen"
      "mod + Slash" = "toggle_orientation"
      "mod + E" = { exec = ["open", "-n", "/System/Library/CoreServices/Finder.app"] }
      "mod + N" = { exec = ["${newWindow}/bin/new-window"] }
      "mod + Space" = { exec = ["open", "-a", "/Applications/Raycast.app"] }
      "mod + O" = { exec = ["${notesWindow}/bin/notes-window"] }
      "mod + Escape" = { exec = ["cliclick", "c:."] }
      "mod + Minus" = "resize_window_shrink"
      "mod + Equal" = "resize_window_grow"
    '';

    # Rift itself is owned by Homebrew (sh.brew.rift). This job only
    # records whether Rift discovered the desktop after login.
    launchd.agents.rift-login-check = {
      enable = true;
      config = {
        ProgramArguments = ["${riftLoginCheck}"];
        LimitLoadToSessionType = "Aqua";
        RunAtLoad = true;
        StandardOutPath = "${desktopLogs}/rift-login.log";
        StandardErrorPath = "${desktopLogs}/rift-login.log";
      };
    };

    # Keep the executable path stable for macOS privacy grants. The optional
    # signing-identity file contains the name or SHA-1 of a local Keychain
    # identity. With a certificate, the same identity can survive code changes.
    home.activation.installDesktopHelpers = lib.hm.dag.entryBetween ["setupLaunchAgents"] ["writeBoundary"] ''
      run /usr/bin/install -d -m 700 "${ksdDir}" "${desktopLogs}"
      if [[ -z "''${DRY_RUN:-}" ]]; then
        (
          set -e
          source_binary="${ksd}/bin/ksd"
          installed="${ksdDir}/ksd"
          identity=-
          if [[ -s "${ksdDir}/signing-identity" ]]; then
            identity=$(<"${ksdDir}/signing-identity")
          fi
          checksum=$(/usr/bin/shasum -a 256 < "$source_binary")
          stamp="$identity $checksum"
          if [[ ! -x "$installed" || ! -f "${ksdDir}/installed-build" ||
                "$(<"${ksdDir}/installed-build")" != "$stamp" ]]; then
            temporary=$(/usr/bin/mktemp "${ksdDir}/ksd.XXXXXX")
            trap '/bin/rm -f "$temporary"' EXIT
            /usr/bin/install -m 700 "$source_binary" "$temporary"
            /usr/bin/codesign --force --sign "$identity" --identifier "local.bojan.ksd" "$temporary"
            /usr/bin/codesign --verify --strict "$temporary"
            /bin/mv -f "$temporary" "$installed"
            service="gui/$(/usr/bin/id -u)/org.nix-community.home.ksd"
            if /bin/launchctl print "$service" >/dev/null 2>&1; then
              /bin/launchctl kickstart -k "$service"
            fi
            printf '%s\n' "$stamp" > "${ksdDir}/installed-build"
          fi
        )
      fi
    '';

    # A Nix activation replaces the config symlink. Reload explicitly so
    # a running Rift does not keep invoking commands from the old generation.
    home.activation.reloadRiftConfig = lib.hm.dag.entryAfter ["setupLaunchAgents" "linkGeneration"] ''
      if [[ -z "''${DRY_RUN:-}" ]]; then
        rift_config="${config.xdg.configHome}/rift/config.toml"
        rift_stamp="${ksdDir}/rift-config-checksum"
        rift_checksum=$(/usr/bin/shasum -a 256 < "$rift_config")
        if [[ ! -f "$rift_stamp" || "$(<"$rift_stamp")" != "$rift_checksum" ]]; then
          if ${pkgs.coreutils}/bin/timeout 5 "${brewPrefix}/bin/rift-cli" execute config reload; then
            printf '%s\n' "$rift_checksum" > "$rift_stamp"
          else
            printf '%s\n' "Rift did not reload. It will read the new config when it starts." >&2
          fi
        fi
      fi
    '';

    launchd.agents.ksd = {
      enable = true;
      config = {
        ProgramArguments = ["${ksdDir}/ksd" "${ksdSocket}" "serve"];
        LimitLoadToSessionType = "Aqua";
        KeepAlive = true;
        RunAtLoad = true;
        ThrottleInterval = 10;
        StandardErrorPath = "${desktopLogs}/ksd.log";
      };
    };

    launchd.agents.cursor-hide = {
      enable = true;
      config = {
        ProgramArguments = ["${cursorHide}/bin/cursor-hide"];
        KeepAlive = true;
        RunAtLoad = true;
        ThrottleInterval = 10;
        LimitLoadToSessionType = "Aqua";
        StandardErrorPath = "${desktopLogs}/cursor-hide.log";
        EnvironmentVariables = {
          PATH = "/usr/bin:/bin";
        };
      };
    };

    launchd.agents.workspace-indicator = {
      enable = true;
      config = {
        ProgramArguments = ["${workspaceIndicator}/Applications/RiftWSIndicator.app/Contents/MacOS/RiftWSIndicator"];
        KeepAlive = true;
        RunAtLoad = true;
        ThrottleInterval = 10;
        StandardOutPath = "/tmp/ws-indicator.stdout.log";
        StandardErrorPath = "/tmp/ws-indicator.stderr.log";
        EnvironmentVariables = {
          PATH = "${brewPrefix}/bin:/usr/bin:/bin";
        };
      };
    };
  };
}
