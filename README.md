# srv - Ubuntu Server Menu

A cut-down server menu: system info header plus

| Key | Option |
|---|---|
| 1 | Update Ubuntu with `ubupdate.sh` |
| G | Check local disks (Gparted with a display, `lsblk` / `df` over SSH) |
| F | Fastfetch |
| B | Btop |
| R | Reboot (asks first) |
| X | Exit |

## Install / update / run

```bash
curl -sL andrewpayne68.github.io/srv | bash
```

Downloads `menu.sh` and `ubupdate.sh` to `~/scripts` and starts the menu. Run it again to update.
Afterwards just run `~/scripts/menu.sh`.

It will not touch `~/scripts` if that folder is a git checkout.
