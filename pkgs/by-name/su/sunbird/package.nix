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
  rev = "3cfdcce0b4afc4b8387e970e931abf128b2f3a6f";

  sunhook = fetchFromGitHub {
    owner = "sunbird-tools";
    repo = "sunhook";
    rev = "00b86444ca620a3ace02d873099226223cf74e7b";
    hash = "sha256-L+jdNOxBJk/IEWLqXAP7F3DKBGcfYJKshP7riRJ/VrI=";
  };

  loader = rustPlatform.buildRustPackage {
    pname = "sunbird-loader";
    version = "0.6.9-unstable-2026-12-06";

    src = fetchFromGitHub {
      owner = "sunbird-tools";
      repo = "sunbird";
      inherit rev;
      hash = "sha256-HLG81bk3RIzxVRguokg5QDn++kDsyjFbeu/NHGLLuy4=";
    };

    # workaround: sunbird-window-background
    patches = [ ./window-background.patch ];

    cargoLock = {
      lockFile = ./Cargo.lock;
      outputHashes."sunhook-sys-0.1.0" = sunhook.outputHash;
    };

    # Without git, the runtime reports version 0, older than any site build.
    postPatch = ''
      substituteInPlace crates/runtime/build.rs \
        --replace-fail '.unwrap_or_else(|| "0".to_owned())' \
          '.unwrap_or_else(|| "2026.12.06.0039-${builtins.substring 0 7 rev}".to_owned())'
    '';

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
