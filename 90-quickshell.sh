#!/bin/bash

# Push Omarchy theme changes to Quickshell configs that opt in via:
#   IpcHandler { target: "omarchyTheme"; function apply(payload: string): void { ... } }
#
# This hook is intentionally safe for current configs: if a config has no
# matching IPC handler, the call is ignored and Omarchy theme switching continues.

theme_name="$(cat "$HOME/.config/omarchy/current/theme.name" 2>/dev/null)"
colors_file="$HOME/.config/omarchy/current/theme/colors.toml"

if [[ ! -f "$colors_file" ]] || ! command -v tomlq >/dev/null 2>&1; then
  exit 0
fi

payload="$(tomlq -c --arg name "$theme_name" \
  '{name: $name, colors: (with_entries(.key |= ascii_downcase))}' \
  "$colors_file" 2>/dev/null)"

if [[ -z "$payload" ]]; then
  exit 0
fi

if command -v dbus-send >/dev/null 2>&1; then
  dbus-send --session --type=signal /org/omarchy/Theme \
    org.omarchy.Theme.Changed "string:${payload}" 2>/dev/null || true
fi

send_theme() {
  local config="$1"
  local keys="$2"
  local scoped_payload

  scoped_payload="$(printf '%s' "$payload" | jq -c --arg keys "$keys" '
    ($keys | split(",")) as $wanted
    | {
        name,
        colors: (.colors | with_entries(select(.key as $key | $wanted | index($key))))
      }
  ' 2>/dev/null)"

  if [[ -n "$scoped_payload" ]]; then
    qs -c "$config" ipc call omarchyTheme apply "$scoped_payload" >/dev/null 2>&1 || true
  fi
}

if command -v qs >/dev/null 2>&1 && command -v jq >/dev/null 2>&1; then
  send_theme "bar" "background,foreground"
  send_theme "clock" "background,foreground"
  send_theme "frame" "background"
  send_theme "osd" "background,foreground,accent"
  send_theme "quickapps" "background,foreground,accent,color8"
fi

if type success >/dev/null 2>&1; then
  success "Quickshell theme payload pushed!"
fi
