# srv - Ubuntu Server Menu

A cut-down server menu: a system info header (hostname, distro, IP, kernel, memory, disk, uptime) plus these options:

| Key | Option |
|---|---|
| 1 | Update Ubuntu with `ubupdate.sh` |
| G | Check local disks (Gparted with a display, `lsblk` / `df` over SSH) |
| F | Fastfetch |
| B | Btop |
| H | Htop |
| S | Add your user to sudoers (no sudo password prompt) |
| V | Install open-vm-tools (VMware guests) |
| K | List the keys in this server's `~/.ssh/authorized_keys`, add a pasted public key (checked with `ssh-keygen`, no duplicates) or remove one (asks first, keeps `authorized_keys.bak`) |
| N | Change the server hostname: checks the name, asks first, updates `/etc/hosts` (keeps `hosts.bak`) and stops cloud-init setting the old name back at boot |
| U | Update these scripts from GitHub (see below) |
| R | Reboot (asks first) |
| X | Exit |

## Install

```bash
curl -sL andrewpayne68.github.io/srv | bash
```

This downloads `menu.sh` and `ubupdate.sh` to `~/scripts`, sets up the `menu` command (below) and starts the menu.

## Run

Type this from any folder:

```bash
menu
```

The installer, and the menu itself each time it starts, add two lines to `~/.bashrc` (and to `~/.zshrc` if there is one):

```bash
[[ ":$PATH:" != *":$HOME/scripts:"* ]] && export PATH="$HOME/scripts:$PATH"  # srv menu
alias menu='bash ~/scripts/menu.sh'  # srv menu alias
```

- `menu` is the alias. `menu.sh` also works from anywhere, because `~/scripts` is on your PATH.
- Each line is added only once. If you already have your own `menu` alias, it is left alone.
- The first time, the shell you're in doesn't have them yet. Log in again, or run `source ~/.bashrc` once.

## Update (option U)

Pick **U** in the menu. It:

1. Downloads the latest `menu.sh` and `ubupdate.sh` from this repo. It checks both are complete, valid scripts before anything is replaced. If a download fails, nothing changes.
2. Shows the version on the server and the version on GitHub.
3. Updates straight away if GitHub is newer, then restarts the menu. If the versions match, or the server's copy is newer, it asks before replacing anything.

Downloads go through the GitHub API, so a new version is available as soon as it's pushed. They don't wait for the raw-file cache, which can lag by about 5 minutes.

Servers on a version without **U** (before v1.04) need the install command once more. Running the install command again always works as an update too.

## Safety

The installer and **U** never touch `~/scripts` if that folder is a git checkout. That's the case on desktops that sync the full private scripts.

## Files

| File | Purpose |
|---|---|
| `install.sh` | The installer. `index.html` is a copy of it, served by GitHub Pages at the short URL. Keep the two the same. |
| `menu.sh` | The menu |
| `ubupdate.sh` | System update and clean-up, used by option 1 |
