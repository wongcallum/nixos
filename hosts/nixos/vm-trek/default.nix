{ config, vmLib, ... }:
let
  inherit (config.flake.modules) nixos;
in
{
  flake.modules.nixos."hosts/nixos/vm-trek" =
    {
      config,
      lib,
      ...
    }:
    let
      url = "https://trek.softshell-justice.ts.net";
    in
    {
      imports = [
        (vmLib.mkGuestModule {
          hostname = "vm-trek";
          lockRoot = true;
        })
      ]
      ++ (with nixos; [
        persistence

        ssh
        tailscale

        quadlet-trek
      ]);

      system.stateVersion = "26.05";

      microvm = {
        vcpu = 2;
        mem = 3072;
      };

      environment.persistence.${config.modules.persistence.persistDir}.directories = [
        "/var/lib/containers"
      ];

      virtualisation.quadlet.containers.trek.containerConfig = {
        publishPorts = [ "127.0.0.1:3000:3000" ];
        environments = {
          APP_URL = url;
          ALLOWED_ORIGINS = url;
        };
      };

      # Enrolled by hand with `tailscale up`; the funnel URL follows the node name.
      services.tailscale.extraSetFlags = [ "--hostname=trek" ];

      systemd.services.trek-funnel = {
        description = "Funnel TREK through Tailscale";
        after = [
          "tailscaled.service"
          "tailscaled-set.service"
        ];
        wants = [ "tailscaled.service" ];
        wantedBy = [ "multi-user.target" ];
        # Fails until the node is enrolled, so keep retrying.
        startLimitIntervalSec = 0;
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          Restart = "on-failure";
          RestartSec = 30;
          ExecStart = "${lib.getExe config.services.tailscale.package} funnel --bg http://127.0.0.1:3000";
        };
      };
    };
}
