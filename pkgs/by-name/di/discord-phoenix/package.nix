{
  lib,
  stdenvNoCC,
  fetchurl,
  brotli,
  buildFHSEnv,
  appimageTools,
}:
let
  version = "2.0.2";

  unwrapped = stdenvNoCC.mkDerivation {
    pname = "discord-phoenix-unwrapped";
    inherit version;

    # https://updates.discord.com/distributions/phoenix/manifests/latest?platform=linux&arch=x64&channel=development
    src = fetchurl {
      url = "https://development.dl2.discordapp.net/distro/phoenix/development/linux/x64/${version}/full.distro";
      hash = "sha256-VonmR5vcy1RwMDSbNHXfmLN7mHTtdRttkn6mg4iP8IQ=";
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

    runScript = "${unwrapped}/bin/DiscordDevelopment";

    extraInstallCommands = ''
      mkdir -p $out/share
      cp -r ${unwrapped}/share/icons ${unwrapped}/share/applications $out/share/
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
