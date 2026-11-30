#!/usr/bin/env bash
set -euo pipefail

focus=false
if [[ ${1:-} == --focus ]]; then
  focus=true
  shift
fi

open_helium() {
  if ! "$focus"; then
    exec helium "$@"
  fi

  # Wayland may ignore Helium's activation request when launched from a picker.
  window=$(niri msg -j windows 2>/dev/null | jq -r \
    '[.[] | select(.app_id == "helium")] | min_by(.id) | .id // empty') || window=""
  if [[ -z "$window" ]]; then
    exec helium "$@"
  fi

  helium "$@"
  niri msg action focus-window --id "$window" 2>/dev/null || true
}

if (($# == 0)); then
  open_helium
  exit
fi

urls=()
for target in "$@"; do
  case "$target" in
    http://*|https://*|file://*) urls+=("$target") ;;
    *)
      if [[ "$target" =~ ^[a-zA-Z][a-zA-Z0-9+.-]*: ]]; then
        open_helium -- "$@"
        exit
      fi
      path=$(realpath -ms -- "$target")
      urls+=("file://$(jq -rn --arg path "$path" '$path | split("/") | map(@uri) | join("/")')")
      ;;
  esac
done

# This ID is derived from the public key in the routing extension's manifest.
payload=$(printf '%s\0' "${urls[@]}" | jq -sRr 'split("\u0000")[:-1] | @json | @uri')
open_helium -- "chrome-extension://ihccmmfpcfgdkijdbgbfpmjjppkjcgbi/open.html#$payload"
