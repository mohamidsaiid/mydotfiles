#!/usr/bin/env bash
# Rebuild the dwm desktop on a fresh Arch Linux install (pacman + paru, systemd).
#
#   ./install.sh --all          everything below, in order
#   ./install.sh --pkgs         pacman packages, paru (AUR helper), AUR packages
#   ./install.sh --system       /etc files, sddm theme, systemd services (needs root)
#   ./install.sh --assets       nerd fonts + cursor theme
#   ./install.sh --build        build + install suckless/ (dwm dmenu slock slstatus dwmblocks)
#   ./install.sh --shell        oh-my-zsh, powerlevel10k, tmux tpm, default shell -> zsh
#   ./install.sh --stow         symlink home/* into $HOME (conflicts backed up)
#   ./install.sh --brave        install Brave browser (AUR brave-bin)
#
# Every step is safe to re-run.
set -euo pipefail

DOTFILES=$(cd "$(dirname "$0")" && pwd)
BACKUP="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"

say() { printf '\n\033[1;35m==> %s\033[0m\n' "$*"; }
as_root() { if [ "$(id -u)" -eq 0 ]; then "$@"; else sudo "$@"; fi; }
pkg_list() { grep -hvE '^\s*(#|$)' "$@"; }

ensure_paru() {
  command -v paru >/dev/null && return
  as_root pacman -S --needed --noconfirm base-devel git
  local tmp; tmp=$(mktemp -d)
  git clone -q https://aur.archlinux.org/paru-bin.git "$tmp/paru-bin"
  ( cd "$tmp/paru-bin" && makepkg -si --noconfirm )
  rm -rf "$tmp"
}

step_pkgs() {
  say "pacman packages"
  local list
  mapfile -t list < <(pkg_list "$DOTFILES"/packages/{base,x11,audio-net,apps,dev,fonts,system}.txt)
  as_root pacman -Syu --needed --noconfirm "${list[@]}"

  say "AUR packages"
  ensure_paru
  mapfile -t list < <(pkg_list "$DOTFILES/packages/aur.txt")
  [ ${#list[@]} -eq 0 ] || paru -S --needed --noconfirm "${list[@]}"
}

step_system() {
  say "system files"
  local f
  ( cd "$DOTFILES/system" && find etc usr -type f ) | while read -r f; do
    if [ -e "/$f" ] && ! cmp -s "$DOTFILES/system/$f" "/$f"; then as_root cp "/$f" "/$f.bak"; fi
    as_root install -Dm644 "$DOTFILES/system/$f" "/$f"
  done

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

  say "systemd services"
  local s
  pkg_list "$DOTFILES/system/services.txt" | while read -r s; do
    as_root systemctl enable "$s" || echo "WARN could not enable $s"
  done
  getent group docker >/dev/null && as_root usermod -aG docker "$USER" || true
  getent group video  >/dev/null && as_root usermod -aG video  "$USER" || true   # brillo
}

step_assets() {
  say "nerd fonts"
  local f dir=$HOME/.local/share/fonts
  pkg_list "$DOTFILES/assets/fonts.txt" | while read -r f; do
    [ -d "$dir/$f" ] && continue
    mkdir -p "$dir/$f"
    curl -fsSL "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/$f.tar.xz" | tar -xJ -C "$dir/$f"
  done
  fc-cache -f >/dev/null

  say "cursor theme"
  local name url
  pkg_list "$DOTFILES/assets/cursors.txt" | while IFS=$'\t' read -r name url; do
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
    chsh -s "$(command -v zsh)"
  fi
}

step_stow() {
  say "stow"
  command -v stow >/dev/null || as_root pacman -S --needed --noconfirm stow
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

step_brave() {
  say "brave"
  ensure_paru
  paru -S --needed --noconfirm brave-bin
}

main() {
  [ $# -gt 0 ] || { sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'; exit 1; }
  command -v pacman >/dev/null || { echo "this branch is for Arch Linux (pacman not found)" >&2; exit 1; }
  [ "$(id -u)" -ne 0 ] || { echo "run as your normal user (sudo is used where needed)" >&2; exit 1; }
  local a
  for a in "$@"; do
    case $a in
      --all)    step_pkgs; step_system; step_assets; step_build; step_shell; step_stow ;;
      --pkgs)   step_pkgs ;;
      --system) step_system ;;
      --assets) step_assets ;;
      --build)  step_build ;;
      --shell)  step_shell ;;
      --stow)   step_stow ;;
      --brave)  step_brave ;;
      *) echo "unknown option: $a" >&2; exit 1 ;;
    esac
  done
  say "done"
}

main "$@"
