# dotfiles

My dwm desktop, **distro-agnostic branch**: configs, suckless builds, fonts.
No package manager, init system or privilege tool is assumed.

Branches: `main` = Void Linux (xbps, runit) · `arch` = Arch Linux (pacman/paru, systemd) ·
`agnostic` = any distro.

## New machine

```sh
git clone --recurse-submodules -b agnostic https://github.com/mohamidsaiid/mydotfiles ~/dotfiles
cd ~/dotfiles
./install.sh --check        # lists missing tools/libs; install them with your package manager
./install.sh --all          # fonts, cursor, suckless build, zsh setup, stow
./install.sh --system       # optional: touchpad conf, dwm xsession, sddm theme
$EDITOR ~/.config/secrets.env
```

Log in with sddm (dwm session) or run `startx` from a tty.

### Services

Not touched by the installer. Enable with your init system (systemd, runit, OpenRC, s6, …):
dbus, a seat/session manager (systemd-logind or elogind), NetworkManager, sddm (optional),
time sync, acpid, docker (optional), sshd (optional).

### Portability notes

- Power actions go through `syspower` (`~/.local/bin`): `loginctl` when logind/elogind is
  running, else Void's `zzz`/`ZZZ`, else `reboot`/`poweroff` via sudo or doas.
- Shell aliases `i`/`u`/`sp` (install/upgrade/search) detect xbps, paru/yay/pacman, apt,
  dnf, zypper or apk at run time.
- `~/.profile` only sets `DBUS_SESSION_BUS_ADDRESS` when the per-user bus exists.

## Layout

| path | what |
|---|---|
| `home/<pkg>/` | stow packages, mirror `$HOME` (zsh, x11, sxhkd, polybar, picom, ghostty, tmux, lf, yazi, btop, rofi, thunar, xdg, git, scripts, webapps, wallpapers, …) |
| `home/nvim/.config/nvim` | submodule → [neorickkk](https://github.com/mohamidsaiid/neorickkk) |
| `home/scripts/.local/bin` | syspower, launch-or-focus, powermenu, monitormenu, dwmblocks `sb-*`, web-app launchers, mkwebapp |
| `suckless/` | patched dwm, dmenu, slock, slstatus, dwmblocks (+ the patches used) |
| `deps.txt` | required/optional commands and build libraries, checked by `--check` |
| `DEPENDENCIES.md` | package-name hints per distro |
| `system/` | `/etc` files (touchpad, sddm), dwm xsession, sddm theme pin |
| `assets/` | Nerd Fonts + cursor theme, downloaded at install |
| `MIGRATION.log` | which copy (laptop vs old GitHub repo) won for each file during the move |

## Day to day

Files in `$HOME` are symlinks into this repo, so editing `~/.zshrc` edits the repo.
Commit and push from `~/dotfiles`.

Add a new config: move it under `home/<pkg>/` with the same path relative to `$HOME`,
then `stow --no-folding -d home -t ~ <pkg>`.

After changing `suckless/<tool>/config.h`: `./install.sh --build`.

## Secrets

API keys live in `~/.config/secrets.env` (not tracked), sourced by `~/.profile`.
`.githooks/pre-commit` refuses commits that contain API keys or private keys.

## Not included on purpose

Big or rarely used apps (Android Studio, Steam, Wine, VS Code, Postman, Obsidian, Zen),
browser profiles, `~/.ssh`, `~/.gnupg`. Carry SSH/GPG keys over separately.
