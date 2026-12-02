#!/usr/bin/env bash
# Rebuild the dwm desktop on a fresh machine (Void first, other distros best-effort).
#
#   ./install.sh --all          everything below, in order
#   ./install.sh --pkgs         install packages from packages/*.txt
#   ./install.sh --system       /etc files, sddm theme, services (needs root)
#   ./install.sh --assets       nerd fonts + cursor theme
#   ./install.sh --build        build + install suckless/ (dwm dmenu slock slstatus dwmblocks)
#   ./install.sh --shell        oh-my-zsh, powerlevel10k, tmux tpm, default shell -> zsh
#   ./install.sh --stow         symlink home/* into $HOME (conflicts backed up)
#   ./install.sh --brave        install Brave browser
#
# Every step is safe to re-run.
set -euo pipefail

DOTFILES=$(cd "$(dirname "$0")" && pwd)
export DOTFILES
. "$DOTFILES/lib/distro.sh"

BACKUP="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
say() { printf '\n\033[1;35m==> %s\033[0m\n' "$*"; }

pkg_lists() { grep -hvE '^\s*(#|$)' "$DOTFILES"/packages/*.txt; }

step_pkgs() {
  say "packages ($PM)"
  if [ "$PM" = xbps ]; then
    as_root xbps-install -Sy void-repo-nonfree
  fi
  pkg_update
  local list=() p
  while read -r p; do
    # shellcheck disable=SC2207
    list+=($(map_pkg "$p"))
  done < <(pkg_lists)
  pkg_install "${list[@]}"
}

step_system() {
  say "system files"
  local f
  ( cd "$DOTFILES/system" && find etc usr -type f ) | while read -r f; do
    if [ -e "/$f" ] && ! cmp -s "$DOTFILES/system/$f" "/$f"; then as_root cp "/$f" "/$f.bak"; fi
    as_root install -Dm644 "$DOTFILES/system/$f" "/$f"
  done

  if command -v doas >/dev/null && ! as_root test -s /etc/doas.conf; then
    sed "s/__USER__/$USER/" "$DOTFILES/system/doas.conf.in" | as_root install -Dm400 /dev/stdin /etc/doas.conf
  fi

  say "sddm theme"
  local url commit variant
  # shellcheck disable=SC1090,SC2154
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

  say "services"
  local s
  grep -vE '^\s*(#|$)' "$DOTFILES/system/services.txt" | while read -r s; do
    if [ -d /etc/sv ]; then                                   # runit (Void)
      [ -d "/etc/sv/$s" ] && [ ! -e "/var/service/$s" ] && as_root ln -s "/etc/sv/$s" /var/service/
    elif command -v systemctl >/dev/null; then                # systemd distros
      as_root systemctl enable "$s" 2>/dev/null || true
    fi
  done
  if [ -d /etc/sv ] && [ -e /var/service/NetworkManager ] && [ -e /var/service/dhcpcd ]; then
    echo "note: dhcpcd and NetworkManager both enabled; NetworkManager handles DHCP itself."
    echo "      disable dhcpcd with: doas rm /var/service/dhcpcd"
  fi
  getent group docker >/dev/null && as_root usermod -aG docker "$USER" || true
}

step_assets() {
  say "nerd fonts"
  local f dir=$HOME/.local/share/fonts
  grep -vE '^\s*(#|$)' "$DOTFILES/assets/fonts.txt" | while read -r f; do
    [ -d "$dir/$f" ] && continue
    mkdir -p "$dir/$f"
    curl -fsSL "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/$f.tar.xz" | tar -xJ -C "$dir/$f"
  done
  fc-cache -f >/dev/null

  say "cursor theme"
  local name url
  grep -vE '^\s*(#|$)' "$DOTFILES/assets/cursors.txt" | while IFS=$'\t' read -r name url; do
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
    chsh -s "$(command -v zsh)" || as_root chsh -s "$(command -v zsh)" "$USER"
  fi
}

step_stow() {
  say "stow"
  command -v stow >/dev/null || pkg_install "$(map_pkg stow)"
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
  if command -v brave-browser >/dev/null || command -v brave >/dev/null; then echo "already installed"; return; fi
  if [ "$PM" = xbps ]; then
    # Void has no official Brave package: build the brave-bin template with xbps-src
    local vp="$HOME/src/void-packages"
    [ -d "$vp" ] || git clone -q --depth=1 https://github.com/void-linux/void-packages "$vp"
    cp -r "$DOTFILES/packages/void-srcpkgs/brave-bin" "$vp/srcpkgs/"
    ( cd "$vp" && ./xbps-src binary-bootstrap && ./xbps-src pkg brave-bin )
    as_root xbps-install -y -R "$vp/hostdir/binpkgs" brave-bin
  else
    curl -fsS https://dl.brave.com/install.sh | sh
  fi
}

main() {
  [ $# -gt 0 ] || { sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'; exit 1; }
  detect_pm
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
