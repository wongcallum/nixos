{ inputs, ... }:
{
  flake.modules.nixos.desktop =
    {
      config,
      pkgs,
      lib,
      ...
    }:
    {
      imports = with inputs.self.modules.nixos; [
        audio
        niri
        fonts
        dev
        console-font
        bootvine
        zram
        tailscale
      ];

      programs.kdeconnect = {
        enable = true;
        # workaround: kdeconnect-no-bluetooth
        package = lib.mkForce (
          pkgs.kdePackages.kdeconnect-kde.overrideAttrs (old: {
            cmakeFlags = (old.cmakeFlags or [ ]) ++ [
              (lib.cmakeBool "BLUETOOTH_ENABLED" false)
            ];
          })
        );
      };

      # greetd's own `kwallet` option is ignored.
      security.pam.services.login.kwallet.enable = true;

      environment.systemPackages = [
        pkgs.adw-gtk3
        pkgs.qt6Packages.qt6ct
        pkgs.libsForQt5.qt5ct
        pkgs.simple-scan
      ];

      networking.networkmanager.enable = true;
      users.users.callum.extraGroups = [
        "networkmanager"
        "scanner"
        "lp"
      ];

      # workaround: brscan4-sane-backend-names
      nixpkgs.overlays = [
        (_: prev: {
          brscan4 = prev.brscan4.overrideAttrs (old: {
            passthru = old.passthru or { } // {
              saneBackendNames = [ "brother4" ];
            };
          });
        })
      ];

      # epson2's `net autodiscovery` gets no reply, so point it at the WF-3520 directly.
      environment.etc."sane.d/epson2.conf".text = ''
        usb
        net EPSONWF-3520.local
      '';

      hardware.sane = {
        enable = true;
        brscan4 = {
          enable = true;
          netDevices.brother = {
            model = "MFC-L2740DW";
            nodename = "BRW7429AF3996F0.local";
          };
        };
      };

      services = {
        resolved.enable = true;

        displayManager.dux-greeter = {
          enable = true;
          compositor.name = "niri";
          # Keep the greeter's theme and wallpaper in sync with my DMS config.
          configHome = config.users.users.callum.home;
        };

        speechd.enable = false;

        avahi = {
          enable = true;
          nssmdns4 = true;
          openFirewall = true;
        };

        printing = {
          enable = true;
          drivers = with pkgs; [
            cups-filters
            cups-browsed
            fflinuxprint
          ];
        };

        ipp-usb.enable = true;

        udisks2.enable = true;
        gvfs.enable = true;
      };
    };
}
