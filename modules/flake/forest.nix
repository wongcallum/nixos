{ inputs, ... }:
{
  flake.forest = inputs.morimori.lib.load ../../patches;
}
