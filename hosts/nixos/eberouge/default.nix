{ config, inputs, ... }:
let
  inherit (config.flake.modules) nixos;
in
{
  flake.modules.nixos."hosts/nixos/eberouge" =
    { config, modulesPath, ... }:
    {
      imports = [
        ./_disko.nix

        (modulesPath + "/profiles/qemu-guest.nix")
        inputs.disko.nixosModules.default
      ]
      ++ (with nixos; [
        zram

        btrfs-rollback
        persistence

        callum

        ssh
        tailscale
        secrets

        metrics
        gatus
        offsite-backup-target
      ]);

      system.stateVersion = "26.05";

      # kexec runs out of memory on 1 GB, so install by importing this image.
      disko.imageBuilder.imageFormat = "qcow2";

      boot = {
        loader = {
          systemd-boot.enable = true;
          # The firmware boots the removable path, so no NVRAM entry is needed.
          efi.canTouchEfiVariables = false;
        };
        # OCI's serial console reads ttyS0.
        kernelParams = [
          "console=tty1"
          "console=ttyS0"
        ];
      };

      modules.users.callum.lockPassword = true;

      # The tailnet ACL lets this host reach only attic's plain-HTTP port on liz, so not
      # liz's DNS or Caddy. Nix still verifies signatures over HTTP.
      modules.attic.endpoint = "http://${config.modules.hostAddrs.liz}:${toString config.modules.attic.guestPort}/";

      # Public IP. Reach SSH over Tailscale only.
      services.openssh.openFirewall = false;

      networking.useNetworkd = true;
      systemd.network = {
        enable = true;
        networks."10-eth" = {
          matchConfig.Type = "ether";
          networkConfig.DHCP = "ipv4";
          linkConfig.RequiredForOnline = "routable";
        };
      };
    };
}
