{
  pkgs,
  userConfig,
  ...
}: let
  raycastPrefsPlist = pkgs.writeText "raycast-prefs.plist" ''
    <?xml version="1.0" encoding="UTF-8"?>
    <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
    <plist version="1.0">
    <dict>
      <key>raycastGlobalHotkey</key>
      <string>Command-49</string>
      <key>raycastPreferredWindowMode</key>
      <string>compact</string>
    </dict>
    </plist>
  '';
in {
  homebrew.casks = ["raycast"];

  home-manager.users.${userConfig.username} = {lib, ...}: {
    home.activation.disableSpotlightShortcuts = lib.hm.dag.entryAfter ["writeBoundary"] ''
      if [[ -z "''${DRY_RUN:-}" ]]; then
        (
          domain=com.apple.symbolichotkeys
          prefs=$(/usr/bin/mktemp)
          trap '/bin/rm -f "$prefs"' EXIT
          if ! /usr/bin/defaults export "$domain" - > "$prefs" 2>/dev/null; then
            /usr/bin/plutil -create xml1 "$prefs"
          fi

          changed=false
          for id in 64 65; do
            enabled=":AppleSymbolicHotKeys:$id:enabled"
            if [[ "$(/usr/libexec/PlistBuddy -c "Print $enabled" "$prefs" 2>/dev/null)" != false ]]; then
              /usr/libexec/PlistBuddy -c "Set $enabled false" "$prefs" 2>/dev/null ||
                /usr/libexec/PlistBuddy -c "Add $enabled bool false" "$prefs"
              changed=true
            fi
          done
          if [[ "$changed" = true ]]; then
            hotkeys=$(/usr/bin/plutil -extract AppleSymbolicHotKeys xml1 -o - "$prefs")
            /usr/bin/defaults write "$domain" AppleSymbolicHotKeys "$hotkeys"
          fi
          /usr/bin/defaults -currentHost write com.apple.Spotlight MenuItemHidden -bool true
        )
      fi
    '';

    home.activation.raycastPrefs = ''
      target="$HOME/Library/Preferences/com.raycast.macos.plist"
      /usr/bin/defaults import com.raycast.macos "${raycastPrefsPlist}"
    '';
  };
}
