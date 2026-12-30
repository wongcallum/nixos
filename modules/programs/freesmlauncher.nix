{ inputs, ... }:
{
  flake.modules.nixos.freesmlauncher =
    { pkgs, lib, ... }:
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
        # workaround: freesmlauncher-java-paths
        ((pkgs.freesmlauncher.override { jdks = [ ]; }).overrideAttrs (old: {
          qtWrapperArgs = builtins.filter (
            a: !lib.hasPrefix "--prefix FREESMLAUNCHER_JAVA_PATHS" a
          ) old.qtWrapperArgs;
        }))
      ];
    };
}
