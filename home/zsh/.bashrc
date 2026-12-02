# .bashrc

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

alias ls='ls --color=auto'
PS1='[\u@\h \W]\$ '

## xbps 
alias i='sudo xbps-install -S'
alias u='i; sudo xbps-install u xbps; sudo xbps-install -u'
alias sp='sudo xbps-query -Rs'
