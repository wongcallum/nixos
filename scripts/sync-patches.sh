#!/usr/bin/env nix
#! nix shell .#morimori nixpkgs#jq --command bash
# Syncs the patches in patches/ after `nix flake update`: each project to the version in
# flake.lock, or to its newest release if the forest sets its version (Frigate).
# If a project conflicts, it stays put and its flake input goes back to HEAD's locked version.
# Usage: scripts/sync-patches.sh [project...]
# Prints a Markdown list of what changed. Progress goes to standard error.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

pins=$(nix eval --json .#forestPins)
old_lock=$(git show HEAD:flake.lock)

if (($#)); then
  projects=("$@")
else
  mapfile -t projects < <(nix eval --json .#forest --apply builtins.attrNames | jq -r '.[]')
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

overrides=()
for project in "${projects[@]}"; do
  input=$(jq -r --arg p "$project" '.[$p].input // empty' <<<"$pins")
  version=$(jq -r --arg p "$project" '.[$p].version // empty' <<<"$pins")

  cp -r "patches/$project" "$tmp/$project"
  status=0
  morimori --forest patches --report "$tmp/$project.json" \
    sync "$project" ${version:+--to "$version"} >&2 || status=$?

  case $status in
    0)
      jq -r '
        .projects[0]
        | [.series[].patches[] | select(.outcome == "absorbed") | .file] as $absorbed
        | "- `\(.project)`: synced to `\(."new-label" // ."new-base"[:9])`"
          + if $absorbed == [] then ""
            else ", dropping patches that upstream has absorbed: "
              + ($absorbed | map("`\(.)`") | join(", ")) end
      ' "$tmp/$project.json"
      ;;
    2)
      # A conflict between a project's own series still gets written, so undo that.
      rm -r "patches/$project"
      mv "$tmp/$project" "patches/$project"
      if [[ -n $input ]]; then
        old=$(jq -er --arg i "$input" '
          .nodes[.nodes[.root].inputs[$i]].locked
          | if .type == "github" then "github:\(.owner)/\(.repo)/\(.rev)"
            else error("cannot hold back a \(.type) input") end
        ' <<<"$old_lock")
        overrides+=(--override-input "$input" "$old")
        kept="holding \`$input\` back at \`$old\`"
      else
        kept="keeping the current version"
      fi
      jq -r --arg kept "$kept" '
        .projects[0]
        | "- **`\(.project)`: conflicts with `\(."new-label" // ."new-base"[:9])`**, \($kept)"
      ' "$tmp/$project.json"
      ;;
    3) ;;
    *) exit "$status" ;;
  esac
done

if ((${#overrides[@]})); then
  nix flake lock "${overrides[@]}" >&2
fi

# Throws if a project still doesn't match flake.lock.
nix eval .#checks.x86_64-linux.forest.name >/dev/null
