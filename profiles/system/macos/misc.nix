{inputs, ...}: {
  imports = [../../../modules/system/macos/windows11];

  nix-homebrew.taps."anomalyco/tap" = inputs.anomalyco-brew;
  nix-homebrew.trust = {
    taps = ["anomalyco/tap"];
    formulae = ["anomalyco/tap/opencode"];
  };

  homebrew.brews = [
    "anomalyco/tap/opencode"
    "rmtrash"
  ];
  homebrew.casks = [
    "google-chrome"
    "localsend"
    "qlmarkdown"
    "quicklook-video"
    "the-unarchiver"
    "readdle-spark"
  ];
  homebrew.masApps = {
    Keynote = 361285480;
    Numbers = 361304891;
    Pages = 361309726;
  };
}
