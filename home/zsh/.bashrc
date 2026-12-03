# .bashrc

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

alias ls='ls --color=auto'
PS1='[\u@\h \W]\$ '

## package manager shortcuts: i <pkg> install, u upgrade, sp <term> search
_pm() {
  local cmd=$1; shift
  local -a r=(sudo) I U S
  command -v doas >/dev/null && doas -n true 2>/dev/null && r=(doas)
  if   command -v xbps-install >/dev/null; then I=("${r[@]}" xbps-install -S); U=("${r[@]}" xbps-install -Su); S=(xbps-query -Rs)
  elif command -v paru   >/dev/null; then I=(paru -S); U=(paru -Syu); S=(paru -Ss)
  elif command -v yay    >/dev/null; then I=(yay -S);  U=(yay -Syu);  S=(yay -Ss)
  elif command -v pacman >/dev/null; then I=("${r[@]}" pacman -S); U=("${r[@]}" pacman -Syu); S=(pacman -Ss)
  elif command -v apt    >/dev/null; then I=("${r[@]}" apt install); U=("${r[@]}" sh -c 'apt update && apt full-upgrade'); S=(apt search)
  elif command -v dnf    >/dev/null; then I=("${r[@]}" dnf install); U=("${r[@]}" dnf upgrade); S=(dnf search)
  elif command -v zypper >/dev/null; then I=("${r[@]}" zypper install); U=("${r[@]}" zypper update); S=(zypper search)
  elif command -v apk    >/dev/null; then I=("${r[@]}" apk add); U=("${r[@]}" apk upgrade -U); S=(apk search)
  else echo "no known package manager" >&2; return 1; fi
  case $cmd in i) "${I[@]}" "$@" ;; u) "${U[@]}" ;; s) "${S[@]}" "$@" ;; esac
}
alias i='_pm i'
alias u='_pm u'
alias sp='_pm s'
