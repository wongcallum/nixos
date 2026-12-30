{ inputs, ... }:
{
  flake.modules.nixos.freesmlauncher =
    { pkgs, ... }:
    {
      nixpkgs.overlays = [
        inputs.freesmlauncher.overlays.default
        (_final: prev: {
          freesmlauncher-unwrapped = prev.freesmlauncher-unwrapped.overrideAttrs (old: {
            patches = (old.patches or [ ]) ++ inputs.self.forest.freesmlauncher.patches;
          });
        })
      ];

      environment.systemPackages = [
        (pkgs.freesmlauncher.override { jdks = [ ]; })
      ];
    };
}
