# startx: same autostart as the sddm session
[ -f "$HOME/.xprofile" ] && . "$HOME/.xprofile"
exec dbus-run-session dwm
