#!/bin/sh
choice=$(printf "Lock\nSuspend\nLog out\nReboot\nShut down" | fuzzel --dmenu)
case "$choice" in
Lock) hyprlock ;;
Suspend) systemctl suspend ;;
"Log out") hyprshutdown ;;
Reboot) hyprshutdown -t 'Restarting...' --post-cmd 'reboot' ;;
"Shut down") hyprshutdown -t 'Shutting down...' --post-cmd 'shutdown -P 0' ;;
esac
