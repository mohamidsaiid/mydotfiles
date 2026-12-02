# dotfiles

My dwm desktop on Void Linux: configs, suckless builds, packages, services, fonts.
Other distros (Arch, Debian/Ubuntu, Fedora) work best-effort through `packages/map.tsv`.

## New machine

```sh
# fresh Void install, logged in as your user, network up
sudo xbps-install -Sy git curl          # or doas
git clone --recurse-submodules https://github.com/mohamidsaiid/mydotfiles ~/dotfiles
cd ~/dotfiles
./install.sh --all
$EDITOR ~/.config/secrets.env           # paste API keys
./install.sh --brave                    # optional
reboot                                  # sddm -> dwm session
```

`--all` runs: `--pkgs` → `--system` → `--assets` → `--build` → `--shell` → `--stow`.
Each step can run alone and is safe to repeat.

## Layout

| path | what |
|---|---|
| `home/<pkg>/` | stow packages, mirror `$HOME` (zsh, x11, sxhkd, polybar, picom, ghostty, tmux, lf, yazi, btop, rofi, thunar, xdg, git, scripts, webapps, wallpapers, …) |
| `home/nvim/.config/nvim` | submodule → [neorickkk](https://github.com/mohamidsaiid/neorickkk) |
| `home/scripts/.local/bin` | launch-or-focus, powermenu, monitormenu, dwmblocks `sb-*`, web-app launchers, mkwebapp |
| `suckless/` | patched dwm, dmenu, slock, slstatus, dwmblocks (+ the patches used) |
| `packages/*.txt` | packages actually used (Void names); `map.tsv` translates for other distros |
| `packages/void-srcpkgs/` | xbps-src templates (brave-bin, picom-ibhagwan) |
| `system/` | `/etc` files (touchpad, sddm), dwm xsession, runit services list, sddm theme pin |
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
