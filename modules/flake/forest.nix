{
  config,
  inputs,
  lib,
  ...
}:
let
  inherit (config.flake) forest forestPins;

  locked = input: {
    inherit input;
    version = inputs.${input}.rev;
  };

  problems = lib.concatLists (
    lib.mapAttrsToList (
      name: project:
      let
        pin = forestPins.${name};
      in
      if forestPins ? ${name} then
        lib.optional (
          !lib.elem pin.version [
            project.base
            project.label
          ]
        ) "${name} is based on ${project.base}, but ${pin.input} provides ${pin.version}"
      else
        lib.optional (project.track == "manual") "${name} has no entry in forestPins"
    ) forest
  );
in
{
  flake.forest = inputs.morimori.lib.load ../../patches;

  # The commit or tag that Nix patches for each project, and the input it comes from.
  # Projects that track releases, such as Frigate, have none: the forest sets their version.
  flake.forestPins = {
    freesmlauncher = locked "freesmlauncher";
    nix-monitored = locked "nix-monitored";
    nix-output-monitor = locked "nix-output-monitor";
    nixbot = locked "nixbot";
    sunbird = locked "sunbird";
    t3code = {
      input = "llm-agents";
      version = inputs.llm-agents.packages.x86_64-linux.t3code.src.tag;
    };
  };

  perSystem =
    { pkgs, system, ... }:
    {
      # For scripts/sync-patches.sh. In `packages`, checks.packages would include it.
      legacyPackages.morimori = inputs.morimori.packages.${system}.default;

      # Throws, so that `nix flake check --no-build` catches it too.
      checks.forest =
        if problems == [ ] then
          pkgs.runCommand "forest" { } "touch $out"
        else
          throw "patches/ doesn't match flake.lock, run scripts/sync-patches.sh:\n${lib.concatLines problems}";
    };
}
