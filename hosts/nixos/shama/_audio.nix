{ config, pkgs, ... }:
let
  inherit (config.boot.kernelPackages) kernel;

  # workaround: shama-audio-patches
  # Rebuilds only the patched module against the cached kernel; depmod
  # prefers updates/ over the in-tree copies.
  hdaModules = kernel.stdenv.mkDerivation {
    pname = "hda-omnibook7-8e3b";
    inherit (kernel) version src;

    patches = [
      (pkgs.fetchpatch {
        name = "cs35l41-omnibook7-8e3b";
        url = "https://lore.kernel.org/linux-sound/0108019f32ada4d0-8ff2c576-8eb9-4ac4-803e-8ff4e1ce57d3-000000@ap-southeast-2.amazonses.com/raw";
        hash = "sha256-oN9tNA0jeRLel1Rv8gjjNc7iLTBTaYxTZ8ibRhuEjCI=";
      })
    ];

    nativeBuildInputs = kernel.moduleBuildDependencies;
    hardeningDisable = [ "all" ];

    buildPhase = ''
      runHook preBuild
      make -j$NIX_BUILD_CORES ${toString kernel.commonMakeFlags} \
        -C ${kernel.dev}/lib/modules/${kernel.modDirVersion}/build \
        M=$PWD/sound/hda/codecs/side-codecs modules
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      dest=$out/lib/modules/${kernel.modDirVersion}/updates
      install -Dm444 -t $dest \
        sound/hda/codecs/side-codecs/snd-hda-scodec-cs35l41.ko
      runHook postInstall
    '';
  };
in
{
  boot.extraModulePackages = [ hdaModules ];
}
