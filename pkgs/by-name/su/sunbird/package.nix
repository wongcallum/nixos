{
  lib,
  rustPlatform,
  fetchFromGitHub,
  llvmPackages,
  pkg-config,
  sqlite,
  writeShellApplication,
  makeDesktopItem,
  symlinkJoin,
  discord-phoenix,
}:
let
  rev = "671c04f22d7e088d0c0765b7223543aa19e35d2d";

  sunhook = fetchFromGitHub {
    owner = "sunbird-tools";
    repo = "sunhook";
    rev = "728582a3ea921bc6fa11ca270e015eb7ab9f5872";
    hash = "sha256-hu7tK7YSbHenjsSTvQMwNuf4UwmypnjAXAzG4m9hVus=";
  };

  loader = rustPlatform.buildRustPackage {
    pname = "sunbird-loader";
    version = "0.8.5-unstable-2026-12-18";

    src = fetchFromGitHub {
      owner = "sunbird-tools";
      repo = "sunbird";
      inherit rev;
      hash = "sha256-/BPrd1fnk4D6I8l2H/+3qEVBDcXakphBkqhDnfKlDNY=";
    };

    # workaround: sunbird-window-background
    patches = [ ./window-background.patch ];

    cargoLock = {
      lockFile = ./Cargo.lock;
      outputHashes."sunhook-sys-0.1.0" = sunhook.outputHash;
    };

    # Without git, the runtime reports version 0, older than any site build.
    env.SUNBIRD_VERSION = "2026.12.18.1601-${builtins.substring 0 7 rev}";

    # sunhook-sys' build script reads the C sources beside its vendored crate.
    postUnpack = ''
      ln -s ${sunhook}/shadowhook shadowhook
    '';

    nativeBuildInputs = [
      llvmPackages.clang
      pkg-config
    ];
    buildInputs = [ sqlite ];

    cargoBuildFlags = [
      "-p"
      "phoenix-loader"
    ];
    doCheck = false;

    meta.license = lib.licenses.eupl12;
  };

  launcher = writeShellApplication {
    name = "sunbird";
    text = ''
      export LD_PRELOAD="${loader}/lib/libphoenix.so''${LD_PRELOAD:+:$LD_PRELOAD}"
      exec ${lib.getExe discord-phoenix} "$@"
    '';
  };

  desktopItem = makeDesktopItem {
    name = "sunbird";
    desktopName = "Sunbird";
    genericName = "Internet Messenger";
    comment = "Discord Phoenix with Sunbird";
    exec = "sunbird %u";
    icon = "com.discord.libdiscord";
    startupWMClass = "com.discord.libdiscord";
    categories = [
      "Network"
      "InstantMessaging"
    ];
    mimeTypes = [ "x-scheme-handler/discord" ];
  };
in
symlinkJoin {
  pname = "sunbird";
  inherit (loader) version;
  paths = [
    launcher
    desktopItem
  ];
  postBuild = ''
    ln -s ${discord-phoenix}/share/icons $out/share/icons
  '';
  passthru = { inherit loader; };
  meta = {
    description = "Discord Phoenix with the Sunbird mod loaded";
    homepage = "https://github.com/sunbird-tools/sunbird";
    license = lib.licenses.eupl12;
    platforms = [ "x86_64-linux" ];
    mainProgram = "sunbird";
  };
}
