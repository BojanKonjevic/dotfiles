{inputs, ...}: {
  nix-homebrew.taps."Sikarugir-App/sikarugir" = inputs.sikarugir-brew;
  nix-homebrew.trust = {
    taps = ["Sikarugir-App/sikarugir"];
    casks = ["Sikarugir-App/sikarugir/sikarugir"];
  };

  homebrew.casks = ["steam" "sikarugir"];
}
