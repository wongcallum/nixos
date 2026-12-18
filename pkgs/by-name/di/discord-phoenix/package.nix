{
  lib,
  stdenvNoCC,
  fetchurl,
  brotli,
  buildFHSEnv,
  appimageTools,
}:
let
  # The build Sunbird supports: web/discord.json in sunbird-tools/sunbird.
  version = "2.0.101321";

  unwrapped = stdenvNoCC.mkDerivation {
    pname = "discord-phoenix-unwrapped";
    inherit version;

    # https://updates.discord.com/distributions/phoenix/manifests/latest?platform=linux&arch=x64&channel=stable
    src = fetchurl {
      url = "https://stable.dl2.discordapp.net/distro/phoenix/stable/linux/x64/${version}/full.distro";
      hash = "sha256-UMvHljG9H0JvAbd1MzwMLVeapOVlwifYu7X+OMYShXc=";
    };

    nativeBuildInputs = [ brotli ];

    unpackPhase = ''
      brotli -dc $src | tar x files
    '';

    # Sunbird's loader finds its hooks by scanning the unmodified binary.
    dontPatchELF = true;
    dontStrip = true;

    installPhase = ''
      mv files $out
    '';
  };
in
buildFHSEnv (
  lib.recursiveUpdate appimageTools.defaultFhsEnvArgs {
    pname = "discord-phoenix";
    inherit version;

    runScript = "${unwrapped}/bin/discord-phoenix";

    # The distro stopped shipping icons; this one is from 2.0.2.
    extraInstallCommands = ''
      install -Dm644 ${./com.discord.libdiscord.png} \
        $out/share/icons/hicolor/512x512/apps/com.discord.libdiscord.png
    '';

    passthru = { inherit unwrapped; };

    meta = {
      description = "Discord's native desktop client (unreleased development build)";
      homepage = "https://discord.com";
      license = lib.licenses.unfree;
      sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
      platforms = [ "x86_64-linux" ];
      mainProgram = "discord-phoenix";
    };
  }
)
