{ inputs, lib, ... }:
{
  flake.modules.nixos.quadlet-trek =
    { config, ... }:
    let
      dataDir = config.utils.dataDir "trek";
    in
    {
      imports = [ inputs.quadlet-nix.nixosModules.quadlet ];

      modules.containers.trek = lib.mkDefault true;

      # The image runs as node (1000) and generates its JWT secret and encryption key into data/.
      systemd.tmpfiles.rules = [
        "d ${dataDir} 0755 root root -"
        "d ${dataDir}/data 0755 1000 1000 -"
        "d ${dataDir}/uploads 0755 1000 1000 -"
      ];

      virtualisation.quadlet.containers.trek = lib.mkIf config.modules.containers.trek (
        config.utils.mkContainer {
          containerConfig = {
            image = "docker.io/mauriceboe/trek:latest";
            readOnly = true;
            noNewPrivileges = true;
            dropCapabilities = [ "ALL" ];
            addCapabilities = [
              "CHOWN"
              "SETUID"
              "SETGID"
              "KILL"
            ];
            tmpfses = [ "/tmp:noexec,nosuid,size=128m" ];
            environments = {
              NODE_ENV = "production";
              PORT = "3000";
              TRUST_PROXY = "1";
              SESSION_DURATION = "7d";
            };
            volumes = [
              "${dataDir}/data:/app/data"
              "${dataDir}/uploads:/app/uploads"
            ];
            healthCmd = "wget -qO- http://localhost:3000/api/health || exit 1";
            healthInterval = "30s";
            healthTimeout = "10s";
            healthRetries = 3;
            healthStartPeriod = "15s";
          };
        }
      );
    };
}
