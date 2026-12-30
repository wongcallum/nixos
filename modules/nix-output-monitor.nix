# My patch reports build progress to the terminal with OSC 7501.
{ inputs, ... }:
{
  flake.modules.nixos.nix-output-monitor =
    { pkgs, ... }:
    {
      # dev and nix-monitored both import this, and the key dedupes it.
      key = "nix-output-monitor";
      nixpkgs.overlays = [
        inputs.nix-output-monitor.overlays.default
        (_final: prev: {
          nix-output-monitor = prev.haskell.lib.compose.overrideCabal (
            old:
            let
              src = prev.applyPatches {
                name = "nix-output-monitor-patched";
                src = inputs.nix-output-monitor;
                inherit (inputs.self.forest.nix-output-monitor) patches;
              };
            in
            {
              src = "${src}/nix-output-monitor";
              # The patched default.nix has this, but importing it would need a build during evaluation.
              libraryHaskellDepends = old.libraryHaskellDepends ++ [ prev.haskellPackages.base64-bytestring ];
            }
          ) prev.nix-output-monitor;
        })
      ];
      environment.systemPackages = [ pkgs.nix-output-monitor ];
    };
}
