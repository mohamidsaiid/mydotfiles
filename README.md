# dotfiles

My dwm desktop, **Arch Linux branch**: configs, suckless builds, packages, services, fonts.

Branches: `main` = Void Linux (xbps, runit) · `arch` = Arch Linux (pacman/paru, systemd) ·
`agnostic` = any distro (no package manager or init system assumed).

## New machine

```sh
# fresh Arch install, normal user in wheel group (sudo), network up
sudo pacman -S --needed git curl base-devel
git clone --recurse-submodules -b arch https://github.com/mohamidsaiid/mydotfiles ~/dotfiles
cd ~/dotfiles
./install.sh --all
$EDITOR ~/.config/secrets.env           # paste API keys
./install.sh --brave                    # optional
reboot                                  # sddm -> dwm session
```

Power actions (powermenu, sxhkd, monitormenu) use `systemctl suspend|hibernate|reboot|poweroff`.

`--all` runs: `--pkgs` → `--system` → `--assets` → `--build` → `--shell` → `--stow`.
Each step can run alone and is safe to repeat.

## Layout

| path | what |
|---|---|
| `home/<pkg>/` | stow packages, mirror `$HOME` (zsh, x11, sxhkd, polybar, picom, ghostty, tmux, lf, yazi, btop, rofi, thunar, xdg, git, scripts, webapps, wallpapers, …) |
| `home/nvim/.config/nvim` | submodule → [neorickkk](https://github.com/mohamidsaiid/neorickkk) |
| `home/scripts/.local/bin` | launch-or-focus, powermenu, monitormenu, dwmblocks `sb-*`, web-app launchers, mkwebapp |
| `suckless/` | patched dwm, dmenu, slock, slstatus, dwmblocks (+ the patches used) |
| `packages/*.txt` | pacman packages actually used; `aur.txt` built with paru |
| `system/` | `/etc` files (touchpad, sddm), dwm xsession, systemd services list, sddm theme pin |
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
