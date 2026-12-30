{
  lib,
  rustPlatform,
  llvmPackages,
  pkg-config,
  sqlite,
  writeShellApplication,
  makeDesktopItem,
  symlinkJoin,
  discord-phoenix,
  inputs,
}:
let
  src = inputs.sunbird;
  date = src.lastModifiedDate;
  dateAt = start: len: builtins.substring start len date;

  # The sunhook commit that Cargo.lock pins.
  sunhookSource =
    (lib.findFirst (p: p.name == "sunhook-sys") null (lib.importTOML "${src}/Cargo.lock").package)
    .source;
  sunhook = builtins.fetchGit {
    url = "https://github.com/sunbird-tools/sunhook";
    rev = lib.last (lib.splitString "#" sunhookSource);
  };

  loader = rustPlatform.buildRustPackage {
    pname = "sunbird-loader";
    version = "${(lib.importTOML "${src}/Cargo.toml").workspace.package.version}-unstable-${dateAt 0 4}-${dateAt 4 2}-${dateAt 6 2}";
    inherit src;

    # workaround: sunbird-window-background
    inherit (inputs.self.forest.sunbird) patches;

    cargoLock = {
      lockFile = "${src}/Cargo.lock";
      allowBuiltinFetchGit = true;
    };

    # Without git, the runtime reports version 0, older than any site build.
    env.SUNBIRD_VERSION = "${dateAt 0 4}.${dateAt 4 2}.${dateAt 6 2}.${dateAt 8 4}-${src.shortRev}";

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
