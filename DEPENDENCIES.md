# Dependencies

`./install.sh --check` reads `deps.txt` and lists what is missing. Package names differ
by distro; these are the ones that usually differ from the command name.

| need | Arch | Debian / Ubuntu | Fedora | Void | openSUSE |
|---|---|---|---|---|---|
| `rg` | ripgrep | ripgrep | ripgrep | ripgrep | ripgrep |
| `nvim` | neovim | neovim | neovim | neovim | neovim |
| `fc-cache` | fontconfig | fontconfig | fontconfig | fontconfig | fontconfig |
| `cc`, `make` | base-devel | build-essential | @development-tools | base-devel | -t pattern devel_basis |
| `Xorg` | xorg-server xorg-xinit | xserver-xorg xinit | xorg-x11-server-Xorg xorg-x11-xinit | xorg | xorg-x11-server xinit |
| `xrandr` `xprop` `setxkbmap` | xorg-xrandr xorg-xprop xorg-setxkbmap | x11-xserver-utils x11-utils x11-xkb-utils | xrandr xprop setxkbmap | (in xorg) | xrandr xprop setxkbmap |
| `pactl` | libpulse | pulseaudio-utils | pulseaudio-utils | pulseaudio | pulseaudio-utils |
| `xdg-open` | xdg-utils | xdg-utils | xdg-utils | xdg-utils | xdg-utils |
| `gh` | github-cli | gh | gh | github-cli | gh |
| `exiftool` | perl-image-exiftool | libimage-exiftool-perl | perl-Image-ExifTool | exiftool | exiftool |
| `pdftoppm` | poppler | poppler-utils | poppler-utils | poppler-utils | poppler-tools |
| `rsvg-convert` | librsvg | librsvg2-bin | librsvg2-tools | librsvg-utils | rsvg-convert |
| lib `x11` `xft` `xinerama` `xrandr` | libx11 libxft libxinerama libxrandr | libx11-dev libxft-dev libxinerama-dev libxrandr-dev | libX11-devel libXft-devel libXinerama-devel libXrandr-devel | libX11-devel libXft-devel libXinerama-devel libXrandr-devel | libX11-devel libXft-devel libXinerama-devel libXrandr-devel |
| lib `imlib2` `yajl` | imlib2 yajl | libimlib2-dev libyajl-dev | imlib2-devel yajl-devel | imlib2-devel yajl-devel | imlib2-devel libyajl-devel |
| lib `freetype2` `fontconfig` | freetype2 fontconfig | libfreetype-dev libfontconfig-dev | freetype-devel fontconfig-devel | freetype-devel fontconfig-devel | freetype2-devel fontconfig-devel |
| `security/pam_appl.h` | pam | libpam0g-dev | pam-devel | pam-devel | pam-devel |

Debian/Ubuntu name some commands differently: `bat` is `batcat`, `fd` is `fdfind`.
Link them so scripts find the usual name:
`ln -s /usr/bin/batcat ~/.local/bin/bat; ln -s /usr/bin/fdfind ~/.local/bin/fd`

Not packaged everywhere (build from source or use the distro's extra repos):
`ghostty`, `lf`, `yazi`, `gum`, `brillo`, `nsxiv`, Brave.
