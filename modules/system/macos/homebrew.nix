{
  userConfig,
  inputs,
  lib,
  pkgs,
  config,
  ...
}: let
  trustJson = pkgs.writeText "homebrew-trust.json" (builtins.toJSON {
    trustedtaps = config.nix-homebrew.trust.taps;
    trustedformulae = config.nix-homebrew.trust.formulae;
    trustedcasks = config.nix-homebrew.trust.casks;
  });
in {
  nix-homebrew = {
    enable = true;
    user = userConfig.username;
    autoMigrate = true;
    taps = {
      "acsandmann/tap" = inputs.acsandmann-tap;
    };
    trust = {
      taps = ["acsandmann/tap"];
      formulae = ["acsandmann/tap/rift"];
    };
  };

  # "zap" removes ALL user data for removed casks/formulae.
  # Switched to "uninstall" while the cask set is still churning; flip to
  # "zap" once the desktop-app list stabilises.
  homebrew = {
    enable = true;
    onActivation = {
      cleanup = "uninstall";
      autoUpdate = false;
      upgrade = false;
    };
    brews = ["mas"];
    casks = ["t3-code" "codex" "coderabbit"];
    masApps = {};
  };

  # nix-homebrew runs `brew trust` under sudo, which strips XDG_CONFIG_HOME.
  # Homebrew 6.x reads trust from $XDG_CONFIG_HOME/homebrew/trust.json,
  # but sudo's brew trust writes to the fallback ~/.homebrew/trust.json.
  # This appends to nix-homebrew's setup-homebrew to write trust to the right path.
  #
  # Because we overwrite the trust.json file unconditionally on every
  # activation (instead of relying on nix-homebrew's imperative `brew trust`
  # for removal), this sidesteps the upstream caveat documented at:
  # https://github.com/zhaofengli/nix-homebrew#managing-trust — when you
  # remove items from trust lists, the corresponding trust entries *are*
  # removed here, unlike the default imperative path.
  system.activationScripts.setup-homebrew.text = lib.mkBefore ''
    # Bundle cleanup tries to load installed formulae before untapping.
    # Remove the retired Borders kegs first, even if the old tap has
    # already lost trust during an earlier activation.
    if [[ -x "${config.homebrew.prefix}/bin/brew" && -d "${config.homebrew.prefix}/Cellar/borders" ]]; then
      /usr/bin/sudo -H -u ${lib.escapeShellArg userConfig.username} \
        /usr/bin/env HOMEBREW_NO_AUTO_UPDATE=1 \
        "${config.homebrew.prefix}/bin/brew" uninstall --force --formula felixkratz/formulae/borders
    fi
    # nix-homebrew created this tap as root. Let Bundle untap it as the
    # Homebrew user after the retired formula is gone.
    retired_tap="${config.homebrew.prefix}/Library/Taps/felixkratz/formulae"
    if [[ -d "$retired_tap" && ! -L "$retired_tap" ]]; then
      /usr/sbin/chown -Rh ${lib.escapeShellArg userConfig.username} "$retired_tap"
    fi

    TRUST_DIR="${userConfig.homeDirectory}/.config/homebrew"
    mkdir -p "$TRUST_DIR"

    mkdir -p "${userConfig.homeDirectory}/.homebrew"
    rm -f "${userConfig.homeDirectory}/.homebrew/trust.json"
    ln -sf "$TRUST_DIR/trust.json" "${userConfig.homeDirectory}/.homebrew/trust.json"

    cp ${trustJson} "$TRUST_DIR/trust.json"
    chmod 644 "$TRUST_DIR/trust.json"

    chown "${userConfig.username}:staff" "$TRUST_DIR" "$TRUST_DIR/trust.json"
    chown "${userConfig.username}:staff" "${userConfig.homeDirectory}/.homebrew"
    chown -h "${userConfig.username}:staff" "${userConfig.homeDirectory}/.homebrew/trust.json"
  '';
}
