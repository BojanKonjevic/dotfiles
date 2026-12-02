{inputs, ...}: {
  imports = [../../../modules/system/macos/windows11];

  nix-homebrew.taps."anomalyco/tap" = inputs.anomalyco-brew;
  nix-homebrew.trust = {
    taps = ["anomalyco/tap"];
    formulae = ["anomalyco/tap/opencode"];
  };

  homebrew.brews = [
    "anomalyco/tap/opencode"
    "cliclick"
    "rmtrash"
  ];
  homebrew.casks = [
    "localsend"
    "qlmarkdown"
    "quicklook-video"
    "the-unarchiver"
    "readdle-spark"
  ];
}
