# srv - Ubuntu Server Menu

A cut-down server menu: system info header plus

| Key | Option |
|---|---|
| 1 | Update Ubuntu with `ubupdate.sh` |
| G | Check local disks (Gparted with a display, `lsblk` / `df` over SSH) |
| F | Fastfetch |
| B | Btop |
| S | Add your user to sudoers (no sudo password prompt) |
| V | Install open-vm-tools (VMware guests) |
| K | List the keys in this server's `~/.ssh/authorized_keys`, add a pasted public key (checked with `ssh-keygen`, no duplicates) or remove one (asks first, keeps `authorized_keys.bak`) |
| U | Update these scripts from GitHub (shows both versions, restarts the menu) |
| R | Reboot (asks first) |
| X | Exit |

## Install / update / run

```bash
curl -sL andrewpayne68.github.io/srv | bash
```

Downloads `menu.sh` and `ubupdate.sh` to `~/scripts` and starts the menu. Run it again to update.
Afterwards just type `menu` (or `menu.sh`) from any folder: a `menu` alias and `~/scripts` on your PATH are added to `~/.bashrc` (open a new login, or run `source ~/.bashrc` once). Use option U to update.

It will not touch `~/scripts` if that folder is a git checkout.
