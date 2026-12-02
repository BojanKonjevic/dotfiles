{
  config,
  inputs,
  ...
}: {
  imports = [
    ../../../modules/system/macos/mouse.nix
    ../../../modules/system/macos/raycast
    ../../../modules/system/macos/rift
  ];

  nix-homebrew.taps."TheBoredTeam/boring-notch" = inputs.boring-notch-brew;
  nix-homebrew.trust = {
    taps = ["TheBoredTeam/boring-notch"];
    casks = ["TheBoredTeam/boring-notch/boring-notch"];
  };

  homebrew = {
    # Mark all pinned taps trusted so `brew bundle cleanup` keeps their
    # trust entries instead of wiping them (it rewrites trust.json from
    # the Brewfile on every `--force-cleanup` run).
    taps = map (name: {
      inherit name;
      trusted = true;
    }) (builtins.attrNames config.nix-homebrew.taps);
    casks = [
      "boring-notch"
      "ghostty"
      "karabiner-elements"
      "shottr"
      "stats"
    ];
  };
}
