{
  flake.modules.nixos.libvirt =
    { lib, pkgs, ... }:
    {
      programs.virt-manager.enable = true;

      virtualisation.libvirtd = {
        enable = true;
        qemu = {
          package = pkgs.qemu_kvm;
          runAsRoot = true;
          vhostUserPackages = [ pkgs.virtiofsd ];
        };
      };

      # workaround: libvirtd-cloud-hypervisor
      # nixos-26.05 marks cloud-hypervisor 53.1 insecure; we only use qemu_kvm.
      systemd.services.virtchd.path = lib.mkForce [ ];

      environment.systemPackages = [ pkgs.dnsmasq ];
    };
}
