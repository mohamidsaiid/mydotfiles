# use the per-user bus if the session manager provides one
[ -S "/run/user/$(id -u)/bus" ] && export DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$(id -u)/bus"

# user scripts (launch-or-focus, sb-*, menus, web apps)
case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) export PATH="$HOME/.local/bin:$PATH" ;; esac

# secrets live outside the repo: ~/.config/secrets.env (see secrets.env.example)
[ -f "${XDG_CONFIG_HOME:-$HOME/.config}/secrets.env" ] && . "${XDG_CONFIG_HOME:-$HOME/.config}/secrets.env"
