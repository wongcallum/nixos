#!/usr/bin/env nix
#! nix shell nixpkgs#ghcherry nixpkgs#jq --command bash
set -euo pipefail

nixpkgs_rev=$(nix flake metadata --json \
  | jq -er '.locks.nodes."unstable-upstream".locked.rev')

# b94b36cf: xnviewmp desktop entry
# workaround: xnviewmp-desktop-entry
ghcherry --target wongcallum/nixpkgs@patched \
  --first-hard-reset-to "NixOS/nixpkgs/$nixpkgs_rev" \
  wongcallum/nixpkgs/b94b36cf1ac33c90586340f749297f700be0964b

nix flake update unstable
