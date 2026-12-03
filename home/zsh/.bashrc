# .bashrc

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

alias ls='ls --color=auto'
PS1='[\u@\h \W]\$ '

## pacman / AUR (paru)
alias i='paru -S'
alias u='paru -Syu'
alias sp='paru -Ss'
