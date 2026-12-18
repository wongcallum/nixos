{
  lib,
  stdenvNoCC,
  fetchurl,
  brotli,
  buildFHSEnv,
  appimageTools,
  inputs,
}:
let
  # The build Sunbird supports, so updating the sunbird input moves both.
  distro = (lib.importJSON "${inputs.sunbird}/web/discord.json").distros.linux-x86_64;
  inherit (distro) version;

  unwrapped = stdenvNoCC.mkDerivation {
    pname = "discord-phoenix-unwrapped";
    inherit version;

    src = fetchurl {
      inherit (distro) url sha256;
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
      description = "Discord's native desktop client, Phoenix";
      homepage = "https://discord.com";
      license = lib.licenses.unfree;
      sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
      platforms = [ "x86_64-linux" ];
      mainProgram = "discord-phoenix";
    };
  }
)
