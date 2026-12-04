{
  config,
  lib,
  pkgs,
  ...
}: let
  desktopLogs = "${config.home.homeDirectory}/Library/Logs/nix-desktop";

  cursorHide = pkgs.runCommand "cursor-hide" {} ''
    unset SDKROOT DEVELOPER_DIR
    mkdir -p "$out/bin"
    /usr/bin/clang -o "$out/bin/cursor-hide" ${./cursor-hide.m} \
      -framework AppKit \
      -framework CoreFoundation \
      -framework CoreGraphics \
      -Wall -O2
  '';
in {
  home.packages = [cursorHide];

  home.activation.createCursorHideLogDir = lib.hm.dag.entryBetween ["setupLaunchAgents"] ["writeBoundary"] ''
    run /usr/bin/install -d -m 700 "${desktopLogs}"
  '';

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
}
