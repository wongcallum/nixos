{
  config,
  inputs,
  lib,
  ...
}:
let
  # No overlays, and not our patched fork.
  pkgsFor =
    host:
    let
      name = config.flake.nixpkgs.${host} or "nixpkgs";
    in
    inputs.${if name == "unstable" then "unstable-upstream" else name}.legacyPackages.x86_64-linux;
in
{
  flake.workarounds = {
    cadvisor-overlay = {
      upstream = "https://github.com/NixOS/nixpkgs/pull/520137";
      done = "liz's and salt's nixpkgs ship cadvisor >= 0.57.0 (liz is on stable, so it may need a backport)";
      fixed = lib.all (host: lib.versionAtLeast (pkgsFor host).cadvisor.version "0.57.0") [
        "liz"
        "salt"
      ];
    };

    cliproxyapi-backport = {
      upstream = "not filed; services.cliproxyapi and its package are only in nixpkgs-unstable";
      done = "liz's nixpkgs ships services.cliproxyapi";
      fixed = (pkgsFor "liz") ? cliproxyapi;
    };

    devenv-libgit2 = {
      upstream = "not filed; nixpkgs-unstable's devenv 2.4.0 pins cachix/nix 2.35 which fails to compile nix-fetchers against unstable's libgit2";
      done = "unstable's devenv moves past 2.4.0 and builds against unstable's libgit2";
      fixed = lib.versionOlder "2.4.0" (pkgsFor "shama").devenv.version;
    };

    freesmlauncher-java-paths = {
      upstream = "https://github.com/FreesmTeam/FreesmLauncher/pull/233";
      done = "the freesmlauncher input and its morimori project move past the PR (merged 2026-11-19 as dedc396), so an empty `jdks` no longer sets FREESMLAUNCHER_JAVA_PATHS";
      cleanup = "keep `override { jdks = [ ]; }`";
      fixed =
        !lib.any (lib.hasPrefix "--prefix FREESMLAUNCHER_JAVA_PATHS")
          (inputs.freesmlauncher.packages.x86_64-linux.freesmlauncher.override { jdks = [ ]; }).qtWrapperArgs;
    };

    frigate-llama-probe = {
      upstream = "not filed";
      done = "Frigate re-probes llama.cpp's model capabilities after a failed startup probe, instead of keeping defaults that leave thinking on";
    };

    frigate-review-prompt = {
      upstream = "not filed";
      done = "Frigate's review description prompt no longer asks for the most likely activity or every arrival and departure, and its schema no longer forces shortSummary to at least 70 characters";
      cleanup = "run `morimori project remove frigate`, move the writing rules back into the cameras/frigate-activity-context secret if still needed, return to the stable-tensorrt tag, and pass activity_context_prompt in some other way (upstream substitutes {FRIGATE_*} only in some fields)";
    };

    kdeconnect-no-bluetooth = {
      upstream = "https://bugs.kde.org/show_bug.cgi?id=513536";
      done = "the bug is fixed and the release with the fix reaches nixpkgs-unstable; 26.08 disabling the Bluetooth backend by default only hides it";
    };

    libvirtd-cloud-hypervisor = {
      upstream = "not filed; nixos-26.05 marks cloud-hypervisor 53.1 insecure while libvirtd adds it to virtchd.path";
      done = "liz's nixpkgs ships a cloud-hypervisor without knownVulnerabilities";
      fixed = ((pkgsFor "liz").cloud-hypervisor.meta.knownVulnerabilities or [ ]) == [ ];
    };

    niri-3fg-drag = {
      upstream = "https://github.com/niri-wm/niri/discussions/2786";
      done = "niri has a native three-finger-drag setting, and enabling it keeps dragging working without the LD_PRELOAD shim";
      cleanup = "delete pkgs/by-name/en/enable-3fg-drag";
    };

    nix-monitored-completions = {
      upstream = "not filed; open a PR at https://github.com/ners/nix-monitored";
      done = "the locked nix-monitored hands completion requests (NIX_GET_COMPLETIONS) straight to nix";
      cleanup = "run `morimori project remove nix-monitored`";
      fixed = lib.hasInfix "NIX_GET_COMPLETIONS" (
        builtins.readFile "${inputs.nix-monitored}/monitored.cc"
      );
    };

    nix-secrets-readonly-storage = {
      upstream = "not filed; https://github.com/unnamed-systems/nix-secrets checks for secrets by reading storage at eval time, which fails under `nix flake check --no-build` once the filtered copy is garbage-collected";
      done = "nix-secrets' missingSecrets check no longer reads files under storage at eval time";
      cleanup = "drop checks.missingSecrets.enable and the replacement assertions";
    };

    nixbot-eval-options = {
      upstream = "not filed; https://github.com/Mic92/nixbot hard-codes --check-cache-status and leaves EvalSettings.extra_args unset";
      done = "upstream nixbot can pass nix options or extra arguments to nix-eval-jobs, or turn off --check-cache-status";
      cleanup = "run `morimori project remove nixbot` and move NIXBOT_EVAL_EXTRA_NIX_OPTIONS to the upstream option";
    };

    pkexec-display-forwarding = {
      upstream = "not filed";
      done = "nixpkgs' gparted and gsmartcontrol keep DISPLAY and XAUTHORITY through pkexec, so both open from the desktop without rewriting their wrappers";
    };

    pywalfox-metadata-check = {
      upstream = "not filed; nixpkgs-unstable's pythonMetadataCheckPhase rejects pywalfox-native because its wheel metadata is named pywalfox";
      done = "unstable's pywalfox-native builds without dontCheckPythonMetadata";
      fixed =
        (pkgsFor "shama").pywalfox-native.pname == "pywalfox"
        || ((pkgsFor "shama").pywalfox-native.dontCheckPythonMetadata or false);
    };

    smokeping-reload-panic = {
      upstream = "https://github.com/SuperQ/smokeping_prober/releases/tag/v0.12.0";
      done = "liz's nixpkgs ships prometheus-smokeping-prober >= 0.12.0, whose reload unregisters its metrics before re-creating them";
      cleanup = "give prometheus-smokeping-exporter an ExecReload that sends SIGHUP, and reload it instead of restarting";
      fixed = lib.versionAtLeast (pkgsFor "liz").prometheus-smokeping-prober.version "0.12.0";
    };

    sunbird-window-background = {
      upstream = "not filed";
      done = "Sunbird supports --window-background in themes";
      cleanup = "run `morimori project remove sunbird`";
    };

    tuned-ppd-no-turbo = {
      upstream = "https://github.com/redhat-performance/tuned/issues/876";
      done = "the locked tuned's PPD controller only reports no_turbo=1 as PerformanceDegraded=high-operating-temperature under the performance profile";
    };

    vm-ci-nix-2-35 = {
      upstream = "https://github.com/NixOS/nix/commit/6fae3a25f1a07472b45c56862c0ffe2050159e0f (2.35.0), plus https://github.com/NixOS/nix/pull/16220 (2.35.2)";
      done = "vm-ci's nixpkgs defaults to nix >= 2.35.2";
      fixed = lib.versionAtLeast (pkgsFor "vm-ci").nix.version "2.35.2";
    };

    xnviewmp-desktop-entry = {
      upstream = "https://github.com/NixOS/nixpkgs/issues/533948 (buildFHSEnv skips install phases, so appimageTools.wrapType2 drops desktopItems)";
      done = "xnviewmp ships a desktop entry in nixpkgs-unstable, from a package fix or a general fix for the issue";
      cleanup = "remove the commit from scripts/patch-nixpkgs.sh and rerun it; the fork stays";
    };

  };
}
