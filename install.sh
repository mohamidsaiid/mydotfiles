#!/usr/bin/env bash
# Rebuild the dwm desktop on any Linux distro. Assumes no package manager and no
# init system: install what `--check` reports missing yourself, then run the rest.
#
#   ./install.sh --check        list missing commands / build libraries (deps.txt)
#   ./install.sh --all          --check, then everything below (stops if deps are missing)
#   ./install.sh --assets       nerd fonts + cursor theme (user-level)
#   ./install.sh --build        build + install suckless/ to /usr/local (needs root)
#   ./install.sh --shell        oh-my-zsh, powerlevel10k, tmux tpm, default shell -> zsh
#   ./install.sh --stow         symlink home/* into $HOME (conflicts backed up)
#   ./install.sh --system       optional: touchpad, dwm xsession, sddm theme (needs root)
#
# Every step is safe to re-run.
set -euo pipefail

DOTFILES=$(cd "$(dirname "$0")" && pwd)
BACKUP="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"

say()  { printf '\n\033[1;35m==> %s\033[0m\n' "$*"; }
list() { grep -hvE '^\s*(#|$)' "$@"; }

# root helper: whatever privilege tool exists
as_root() {
  if [ "$(id -u)" -eq 0 ]; then "$@"
  elif command -v sudo >/dev/null; then sudo "$@"
  elif command -v doas >/dev/null; then doas "$@"
  else echo "need root for: $* (no sudo/doas found)" >&2; return 1; fi
}

# "a|b" = any of these commands is fine
has_cmd() {
  local c IFS='|'
  for c in $1; do command -v "$c" >/dev/null && return 0; done
  return 1
}

has_header() {
  local d
  for d in /usr/include /usr/local/include; do [ -f "$d/$1" ] && return 0; done
  return 1
}

step_check() {
  say "checking dependencies (deps.txt)"
  local kind name purpose missing=0 optional=()
  while read -r kind name purpose; do
    case $kind in
      cmd) has_cmd "$name" || { printf '  missing  %-22s %s\n' "$name" "$purpose"; missing=$((missing+1)); } ;;
      opt) has_cmd "$name" || optional+=("$name") ;;
      lib) pkg-config --exists "$name" 2>/dev/null || { printf '  missing  %-22s dev headers for %s\n' "lib:$name" "$purpose"; missing=$((missing+1)); } ;;
      hdr) has_header "$name" || { printf '  missing  %-22s dev headers for %s\n' "$name" "$purpose"; missing=$((missing+1)); } ;;
    esac
  done < <(list "$DOTFILES/deps.txt")
  [ ${#optional[@]} -eq 0 ] || echo "  optional, not found: ${optional[*]}"
  if [ "$missing" -eq 0 ]; then echo "  all required dependencies present"
  else echo "  $missing required missing; see DEPENDENCIES.md for package names"; fi
  [ "$missing" -eq 0 ]
}

step_system() {
  say "system files (distro-neutral paths only)"
  local f
  ( cd "$DOTFILES/system" && find etc usr -type f ) | while read -r f; do
    if [ -e "/$f" ] && ! cmp -s "$DOTFILES/system/$f" "/$f"; then as_root cp "/$f" "/$f.bak"; fi
    as_root install -Dm644 "$DOTFILES/system/$f" "/$f"
  done

  if [ -d /usr/share/sddm ]; then
    say "sddm theme"
    local url commit variant
    # shellcheck disable=SC1090
    . <(grep -E '^(url|commit|variant)=' "$DOTFILES/system/sddm-theme.conf")
    local theme=/usr/share/sddm/themes/sddm-astronaut-theme
    if [ ! -d "$theme" ]; then
      local tmp; tmp=$(mktemp -d)
      git clone -q "$url" "$tmp/theme" && git -C "$tmp/theme" checkout -q "$commit"
      as_root cp -r "$tmp/theme" "$theme"
      [ -d "$theme/Fonts" ] && as_root cp -r "$theme/Fonts/." /usr/share/fonts/
      rm -rf "$tmp"
    fi
    as_root sed -i "s|^ConfigFile=.*|ConfigFile=$variant|" "$theme/metadata.desktop"
  else
    echo "sddm not installed: skipping theme (startx works via ~/.xinitrc)"
  fi
  echo "services are not touched; see README (Services) for what to enable with your init system."
}

step_assets() {
  say "nerd fonts"
  local f dir=$HOME/.local/share/fonts
  list "$DOTFILES/assets/fonts.txt" | while read -r f; do
    [ -d "$dir/$f" ] && continue
    mkdir -p "$dir/$f"
    curl -fsSL "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/$f.tar.xz" | tar -xJ -C "$dir/$f"
  done
  fc-cache -f >/dev/null

  say "cursor theme"
  local name url
  list "$DOTFILES/assets/cursors.txt" | while IFS=$'\t' read -r name url; do
    [ -d "$HOME/.icons/$name" ] && continue
    mkdir -p "$HOME/.icons"
    curl -fsSL "$url" | tar -xJ -C "$HOME/.icons"
  done
}

step_build() {
  say "suckless"
  local t
  for t in dwm dmenu slock slstatus dwmblocks; do
    echo "-- $t"
    make -C "$DOTFILES/suckless/$t" -s clean >/dev/null 2>&1 || true
    make -C "$DOTFILES/suckless/$t" -s
    as_root make -C "$DOTFILES/suckless/$t" -s install
    make -C "$DOTFILES/suckless/$t" -s clean >/dev/null 2>&1 || true
  done
}

step_shell() {
  say "zsh"
  [ -d "$HOME/.oh-my-zsh" ] || RUNZSH=no CHSH=no KEEP_ZSHRC=yes \
    sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
  local p10k=${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/themes/powerlevel10k
  [ -d "$p10k" ] || git clone -q --depth=1 https://github.com/romkatv/powerlevel10k.git "$p10k"
  [ -d "$HOME/.tmux/plugins/tpm" ] || git clone -q --depth=1 https://github.com/tmux-plugins/tpm "$HOME/.tmux/plugins/tpm"
  if [ "$(basename "${SHELL:-}")" != zsh ] && command -v zsh >/dev/null; then
    chsh -s "$(command -v zsh)" || echo "could not change shell; run: chsh -s $(command -v zsh)"
  fi
}

step_stow() {
  say "stow"
  command -v stow >/dev/null || { echo "install GNU stow first" >&2; return 1; }
  git -C "$DOTFILES" submodule update --init --recursive
  local pkg rel
  for pkg in "$DOTFILES"/home/*/; do
    pkg=$(basename "$pkg")
    # move real files that would block a link into the backup dir
    while read -r rel; do
      local target="$HOME/$rel"
      if [ -e "$target" ] && [ ! -L "$target" ]; then
        mkdir -p "$BACKUP/$(dirname "$rel")"
        mv "$target" "$BACKUP/$rel"
      fi
    done < <(cd "$DOTFILES/home/$pkg" && find . \( -name .git -prune \) -o \( -type f -o -type l \) -print | sed 's|^\./||')
    stow --no-folding -d "$DOTFILES/home" -t "$HOME" -R "$pkg"
  done
  [ -d "$BACKUP" ] && echo "replaced files backed up in $BACKUP"

  command -v xdg-user-dirs-update >/dev/null && xdg-user-dirs-update || true
  command -v ya >/dev/null && ya pkg install >/dev/null 2>&1 || true
  git -C "$DOTFILES" config core.hooksPath .githooks

  local secrets="${XDG_CONFIG_HOME:-$HOME/.config}/secrets.env"
  if [ ! -f "$secrets" ]; then
    install -Dm600 "$DOTFILES/secrets.env.example" "$secrets"
    echo "fill in API keys: $secrets"
  fi
}

main() {
  [ $# -gt 0 ] || { sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'; exit 1; }
  [ "$(id -u)" -ne 0 ] || { echo "run as your normal user (root is requested where needed)" >&2; exit 1; }
  local a
  for a in "$@"; do
    case $a in
      --check)  step_check || true ;;
      --all)    step_check || { echo "install the missing dependencies, then re-run" >&2; exit 1; }
                step_assets; step_build; step_shell; step_stow ;;
      --assets) step_assets ;;
      --build)  step_build ;;
      --shell)  step_shell ;;
      --stow)   step_stow ;;
      --system) step_system ;;
      *) echo "unknown option: $a" >&2; exit 1 ;;
    esac
  done
  say "done"
}

main "$@"
