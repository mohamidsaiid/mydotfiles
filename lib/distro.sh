#!/usr/bin/env bash
# Package-manager abstraction. Package lists use Void names; packages/map.tsv
# translates them for other distros ("-" = not available, skipped).

detect_pm() {
  if   command -v xbps-install >/dev/null; then PM=xbps; COL=1
  elif command -v pacman       >/dev/null; then PM=pacman; COL=2
  elif command -v apt-get      >/dev/null; then PM=apt; COL=3
  elif command -v dnf          >/dev/null; then PM=dnf; COL=4
  else echo "unsupported package manager" >&2; return 1; fi
  export PM COL
}

# root helper: doas if configured, else sudo
as_root() {
  if [ "$(id -u)" -eq 0 ]; then "$@"
  elif command -v doas >/dev/null && doas -n true 2>/dev/null; then doas "$@"
  else sudo "$@"; fi
}

# translate one Void package name for the current distro (may print several, or nothing)
map_pkg() {
  local name=$1 row
  [ "$PM" = xbps ] && { echo "$name"; return; }
  row=$(awk -F'\t' -v n="$name" '$1==n {print; exit}' "$DOTFILES/packages/map.tsv")
  if [ -z "$row" ]; then echo "$name"; return; fi
  row=$(printf '%s\n' "$row" | cut -f"$COL")
  [ "$row" = "-" ] && { echo "skip: $name (not packaged here)" >&2; return; }
  echo "$row"
}

pkg_update() {
  case $PM in
    xbps)   as_root xbps-install -Syu xbps && as_root xbps-install -yu ;;
    pacman) as_root pacman -Syu --noconfirm ;;
    apt)    as_root apt-get update ;;
    dnf)    as_root dnf -y makecache ;;
  esac
}

# install packages one by one so a missing name does not abort the rest
pkg_install() {
  local p failed=()
  for p in "$@"; do
    case $PM in
      xbps)   as_root xbps-install -y "$p" ;;
      pacman) as_root pacman -S --needed --noconfirm "$p" ;;
      apt)    as_root apt-get install -y "$p" ;;
      dnf)    if [[ $p == @* ]]; then as_root dnf -y group install "${p#@}"; else as_root dnf -y install "$p"; fi ;;
    esac >/dev/null 2>&1 || failed+=("$p")
  done
  [ ${#failed[@]} -eq 0 ] || echo "WARN could not install: ${failed[*]}" >&2
}
