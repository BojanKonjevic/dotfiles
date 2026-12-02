{pkgs, ...}: {
  homebrew.casks = ["utm"];
  environment.systemPackages = [
    (pkgs.writeShellScriptBin "windows11" ''
      exec ${pkgs.bash}/bin/bash ${./windows11.sh} ${./.} "$@"
    '')
  ];
}
