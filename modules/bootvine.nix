{
  flake.modules.nixos.bootvine = {
    services.bootvine.enable = true;
    boot.consoleLogLevel = 3;
  };
}
