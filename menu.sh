#!/bin/bash
# menu.sh - cut-down Ubuntu server menu (public)
# Install / update:  curl -sL andrewpayne68.github.io/srv | bash
# Version: v1.07 - Andrew Payne and Claude

RESET='\033[0m'
GRAY='\033[0;37m'
WHITE='\033[1;37m'
RED='\033[1;31m'
GREEN='\033[1;32m'
export RESET GRAY WHITE RED GREEN

# ─── Detect OS ───────────────────────────────────────────────────────────────
if [ -f /etc/os-release ]; then
    . /etc/os-release
    OS=$NAME
    VER=$VERSION_ID
else
    OS=$(uname -s)
    VER=$(uname -r)
fi

# Root on a server may have no sudo
if [ "$EUID" -eq 0 ]; then SUDO=""; else SUDO="sudo"; fi

pkg_installed() { dpkg -s "$1" >/dev/null 2>&1; }

pkg_install() {
    echo -e "${WHITE}Installing $1 (apt)...${RESET}"
    $SUDO apt-get update -qq
    $SUDO apt-get install -y "$1"
}

pause() { echo " "; read -rsp $'Press any key to continue...\n' -n 1 key; }

# Put ~/scripts on PATH and add a 'menu' alias (via ~/.bashrc, and ~/.zshrc if there is one),
# so menu.sh or just menu runs from anywhere. Runs quietly at every start, so servers that
# update with U get it too. Each line is only added once; an existing 'menu' alias is left alone.
ensure_path() {
    local rc
    local path_line='[[ ":$PATH:" != *":$HOME/scripts:"* ]] && export PATH="$HOME/scripts:$PATH"  # srv menu'
    local alias_line="alias menu='bash ~/scripts/menu.sh'  # srv menu alias"
    for rc in ~/.bashrc ~/.zshrc; do
        [ "$rc" = ~/.zshrc ] && [ ! -f "$rc" ] && continue
        grep -qF 'export PATH="$HOME/scripts:$PATH"' "$rc" 2>/dev/null || printf '\n%s\n' "$path_line" >> "$rc"
        grep -qE '^[[:space:]]*alias menu=' "$rc" 2>/dev/null || printf '%s\n' "$alias_line" >> "$rc"
    done
}
ensure_path

# ─── K: SSH authorized_keys - list / add / remove ───────────────────────────
AUTH_KEYS="$HOME/.ssh/authorized_keys"

# Fills KEY_LINES (file line numbers) and KEY_FPS (fingerprints) for each key in the file
load_keys() {
    KEY_LINES=(); KEY_FPS=()
    [ -s "$AUTH_KEYS" ] || return
    local n=0 line fp tmp
    tmp=$(mktemp)
    while IFS= read -r line || [ -n "$line" ]; do
        n=$((n + 1))
        line="${line%$'\r'}"
        [[ -z "${line// /}" || "$line" == \#* ]] && continue
        echo "$line" > "$tmp"
        fp=$(ssh-keygen -lf "$tmp" 2>/dev/null) || fp="(not a valid key) ${line:0:50}..."
        KEY_LINES+=("$n"); KEY_FPS+=("$fp")
    done < "$AUTH_KEYS"
    rm -f "$tmp"
}

add_key() {
    echo "Paste the whole line (e.g. ssh-ed25519 AAAA... andy@laptop) and press Enter:"
    local newkey fp keydata keytmp
    read -r newkey
    newkey="$(echo "$newkey" | tr -d '\r' | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')"
    echo
    if [ -z "$newkey" ]; then
        echo "Nothing pasted - no change."; return
    fi
    keytmp=$(mktemp); echo "$newkey" > "$keytmp"
    if ! fp=$(ssh-keygen -lf "$keytmp" 2>/dev/null); then
        rm -f "$keytmp"
        echo -e "${RED}** That isn't a valid SSH public key - no change **${RESET}"
        echo "Use the .pub file, e.g. cat ~/.ssh/id_ed25519.pub on your own machine."
        return
    fi
    rm -f "$keytmp"
    mkdir -p ~/.ssh && chmod 700 ~/.ssh
    touch "$AUTH_KEYS" && chmod 600 "$AUTH_KEYS"
    # Compare on the key data, not the comment
    keydata=$(echo "$newkey" | awk '{for (i=1;i<=NF;i++) if ($i ~ /^AAAA/) {print $i; exit}}')
    if grep -qF "$keydata" "$AUTH_KEYS"; then
        echo -e "${GREEN}That key is already in ~/.ssh/authorized_keys${RESET}"
    else
        # Make sure the file ends with a newline before appending
        [ -s "$AUTH_KEYS" ] && [ -n "$(tail -c1 "$AUTH_KEYS")" ] && echo >> "$AUTH_KEYS"
        echo "$newkey" >> "$AUTH_KEYS"
        echo -e "${GREEN}Key added to ~/.ssh/authorized_keys${RESET}"
    fi
    echo "$fp"
}

remove_key() {
    local num idx ans
    if [ ${#KEY_LINES[@]} -eq 0 ]; then
        echo "No keys to remove."; return
    fi
    read -rp "Number of the key to remove (Enter to cancel): " num
    if [ -z "$num" ]; then echo "No change."; return; fi
    if ! [[ "$num" =~ ^[0-9]+$ ]] || [ "$num" -lt 1 ] || [ "$num" -gt ${#KEY_LINES[@]} ]; then
        echo -e "${RED}No key number $num - no change.${RESET}"; return
    fi
    idx=$((num - 1))
    echo; echo "  ${KEY_FPS[$idx]}"; echo
    if [ ${#KEY_LINES[@]} -eq 1 ]; then
        echo -e "${RED}This is the last key - after removing it you'll need a password to log in over SSH.${RESET}"
    fi
    read -rp "Remove this key? [y/N] " ans
    if [[ "${ans,,}" != "y" ]]; then echo "No change."; return; fi
    cp -p "$AUTH_KEYS" "$AUTH_KEYS.bak"
    sed -i "${KEY_LINES[$idx]}d" "$AUTH_KEYS"
    echo -e "${GREEN}Key removed (previous file saved as ~/.ssh/authorized_keys.bak)${RESET}"
}

run_ssh_keys() {
    local kchoice
    while :; do
        clear
        echo -e "${WHITE}SSH keys allowed to log in to $USER@$(hostname) (~/.ssh/authorized_keys)${RESET}"; echo
        load_keys
        if [ ${#KEY_LINES[@]} -eq 0 ]; then
            echo "  No keys found."
        else
            for i in "${!KEY_FPS[@]}"; do printf "  %d. %s\n" $((i + 1)) "${KEY_FPS[$i]}"; done
        fi
        echo
        echo "  A.  Add a new key"
        [ ${#KEY_LINES[@]} -gt 0 ] && echo "  R.  Remove a key"
        echo "  X.  Main menu"
        echo
        read -rp "Enter your choice [A/R/X] " kchoice
        echo
        case "${kchoice,,}" in
            a)  add_key; pause ;;
            r)  remove_key; pause ;;
            *)  return ;;
        esac
    done
}

# ─── N: change server hostname ──────────────────────────────────────────────
# A valid hostname: letters, digits and hyphens, 1-63 characters, no hyphen at either end
valid_hostname() {
    [[ "$1" =~ ^[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?$ ]]
}

change_hostname() {
    clear
    local old new ans
    old=$(hostname)
    echo -e "${WHITE}Change server hostname${RESET}"; echo
    echo "  Current hostname: $old"; echo
    read -rp "New hostname (Enter to cancel): " new
    new="$(echo "$new" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')"
    echo
    if [ -z "$new" ]; then echo "No change."; pause; return; fi
    if ! valid_hostname "$new"; then
        echo -e "${RED}** \"$new\" isn't a valid hostname - no change **${RESET}"
        echo "Use letters, numbers and hyphens only (max 63), not starting or ending with a hyphen."
        pause; return
    fi
    if [ "$new" == "$old" ]; then echo "That's already the hostname - no change."; pause; return; fi
    read -rp "Change hostname from $old to $new? [y/N] " ans
    if [[ "${ans,,}" != "y" ]]; then echo "No change."; pause; return; fi
    echo

    if ! $SUDO hostnamectl set-hostname "$new"; then
        echo -e "${RED}** hostnamectl failed - no change **${RESET}"; pause; return
    fi

    # Ubuntu maps the hostname to 127.0.1.1 in /etc/hosts - without it sudo warns "unable to resolve host"
    $SUDO cp -p /etc/hosts /etc/hosts.bak
    if grep -q "^127\.0\.1\.1[[:space:]]" /etc/hosts; then
        $SUDO sed -i "s/^127\.0\.1\.1[[:space:]].*/127.0.1.1\t$new/" /etc/hosts
    else
        printf '127.0.1.1\t%s\n' "$new" | $SUDO tee -a /etc/hosts >/dev/null
    fi
    echo -e "${GREEN}Hostname changed to $(hostname)${RESET}"
    echo "/etc/hosts updated (previous file saved as /etc/hosts.bak)"

    # Stop cloud-init setting the old name back at the next boot
    if [ -d /etc/cloud/cloud.cfg.d ]; then
        echo "preserve_hostname: true" | $SUDO tee /etc/cloud/cloud.cfg.d/99-srv-preserve-hostname.cfg >/dev/null
        echo "cloud-init told to keep the new hostname after a reboot"
    fi
    echo; echo "Your shell prompt shows the new name after you log in again."
    pause
}

# ─── U: update these scripts from GitHub ────────────────────────────────────
SCRIPT_FILES="menu.sh ubupdate.sh"

# Download one file from the srv repo to $2. The API is used first because
# raw.githubusercontent.com can serve a copy up to ~5 minutes old after a push.
fetch_srv_file() {
    curl -fsSL -H "Accept: application/vnd.github.raw" \
        "https://api.github.com/repos/andrewpayne68/srv/contents/$1?ref=main" -o "$2" 2>/dev/null && [ -s "$2" ] && return 0
    curl -fsSL "https://raw.githubusercontent.com/andrewpayne68/srv/main/$1?$(date +%s)" -o "$2" 2>/dev/null && [ -s "$2" ]
}

update_scripts() {
    clear
    echo -e "${WHITE}Update these scripts from GitHub (andrewpayne68/srv)${RESET}"; echo
    if [ -d ~/scripts/.git ]; then
        echo -e "${RED}~/scripts is a git checkout (full scripts) - not overwriting it.${RESET}"
        pause; return
    fi
    if ! command -v curl &>/dev/null; then pkg_install curl; fi

    local tmpd f ans local_ver remote_ver
    tmpd=$(mktemp -d)
    for f in $SCRIPT_FILES; do
        if ! fetch_srv_file "$f" "$tmpd/$f" || ! bash -n "$tmpd/$f" 2>/dev/null; then
            echo -e "${RED}** Download of $f failed - nothing changed **${RESET}"
            rm -rf "$tmpd"; pause; return
        fi
    done

    local_ver=$(grep -m1 "^# Version:" ~/scripts/menu.sh 2>/dev/null | awk '{print $3}')
    remote_ver=$(grep -m1 "^# Version:" "$tmpd/menu.sh" | awk '{print $3}')
    echo "  This server: ${local_ver:-unknown}"
    echo "  GitHub:      ${remote_ver:-unknown}"; echo

    if [ -n "$local_ver" ] && [ "$local_ver" == "$remote_ver" ]; then
        read -rp "Already up to date. Download again anyway? [y/N] " ans
    elif [ -n "$local_ver" ] && [ -n "$remote_ver" ] && \
         [[ "$(printf '%s\n%s' "$local_ver" "$remote_ver" | sort -V | tail -1)" == "$local_ver" ]]; then
        read -rp "This server is newer than GitHub. Replace it with the GitHub copy? [y/N] " ans
    else
        ans=y
    fi
    if [[ "${ans,,}" != "y" ]]; then
        rm -rf "$tmpd"; echo "No change."; pause; return
    fi

    mkdir -p ~/scripts
    for f in $SCRIPT_FILES; do
        install -m 755 "$tmpd/$f" ~/scripts/"$f"
        echo "  updated ~/scripts/$f"
    done
    rm -rf "$tmpd"
    echo; echo -e "${GREEN}Scripts updated to ${remote_ver} - restarting menu...${RESET}"
    sleep 2
    exec bash ~/scripts/menu.sh
}

# ═══════════════════════════════════════════════════════════════════════════════
# MAIN MENU LOOP
# ═══════════════════════════════════════════════════════════════════════════════
while :
do
    tput clear

    tput cup 1 15; tput setaf 3; echo "│  │ Hostname:"
    tput cup 1 34; tput setaf 3; hostname

    tput cup 2 15; tput setaf 3; echo "│  │ Distro Name: $OS $VER"

    tput cup 3 15; tput setaf 3; echo "│  │ Local IPv4:"
    tput cup 3 34; tput setaf 3
    ip -4 -o addr show scope global 2>/dev/null | awk '{print $4}' | head -1

    tput cup 4 15; tput setaf 3; echo "│  │ Kernel:"
    tput cup 4 34; tput setaf 3; uname -r

    tput cup 5 15; tput setaf 3; echo "│  │ Memory:"
    tput cup 5 34; tput setaf 3
    free -m | awk '/^Mem:/{printf "%.1fGB total / %.1fGB free\n", $2/1024, $7/1024}'

    tput cup 6 15; tput setaf 3; echo "│  │ Disk:"
    tput cup 6 34; tput setaf 3
    df -BG / | awk 'NR==2{gsub("G","",$2); gsub("G","",$4); printf "%sGB total / %sGB free\n", $2, $4}'

    tput cup 7 15; tput setaf 3; echo "│  │ Uptime:"
    tput cup 7 34; tput setaf 3
    read -r UP_SECONDS _ < /proc/uptime
    UP_SECONDS=${UP_SECONDS%.*}
    echo "$((UP_SECONDS/3600))h $(((UP_SECONDS%3600)/60))m"
    tput sgr0

    tput cup 9 15; echo -e "${WHITE}UBUNTU SERVER MENU BY ANDY PAYNE & CLAUDE - V1.07${RESET}"

    tput cup 11 15; echo "1.  Update Ubuntu with ubupdate.sh"
    tput cup 12 15; echo "G.  Check Local Disks (Gparted / lsblk)"
    tput cup 13 15; echo "F.  Fastfetch - Display System Info"
    tput cup 14 15; echo "B.  Btop - System Monitor"
    tput cup 15 15; echo "H.  Htop - Process Viewer"
    tput cup 17 15; echo "S.  Add $USER to sudoers (no sudo pw prompt)"
    tput cup 18 15; echo "V.  Install open-vm-tools (VMware)"
    tput cup 19 15; echo "K.  SSH authorized_keys - list / add / remove keys"
    tput cup 20 15; echo "N.  Change server hostname"
    tput cup 22 15; echo "U.  Update these scripts from GitHub"
    tput cup 24 15; echo "R.  REBOOT"
    tput cup 25 15; echo "X.  EXIT"

    tput bold; tput cup 27 15
    read -p "Enter your choice [1-X] " choice
    tput clear; tput sgr0
    choice="${choice,,}"

    case $choice in

        1)  clear
            if [ -z "$SUDO" ]; then bash ~/scripts/ubupdate.sh
            else sudo -s ~/scripts/ubupdate.sh; fi
            pause ;;

        g)  clear
            if [ -n "$DISPLAY" ] || [ -n "$WAYLAND_DISPLAY" ]; then
                if ! pkg_installed gparted; then pkg_install gparted; fi
                clear; echo -e "${WHITE}Starting gparted as sudo...${RESET}"; $SUDO gparted
            else
                # Headless / plain SSH - gparted can't open, show the disks as text
                echo -e "${WHITE}No display found - showing disks as text${RESET}"; echo
                echo -e "${WHITE}Block devices:${RESET}"
                lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINT
                echo; echo -e "${WHITE}Filesystem usage:${RESET}"
                df -h -x tmpfs -x devtmpfs -x squashfs -x overlay -x efivarfs
            fi
            pause; cd ~/ ;;

        f)  clear
            if ! pkg_installed fastfetch; then pkg_install fastfetch; fi
            clear; fastfetch
            pause; cd ~/ ;;

        b)  clear
            if ! pkg_installed btop; then pkg_install btop; fi
            btop ;;

        h)  clear
            if ! pkg_installed htop; then pkg_install htop; fi
            htop ;;

        n)  change_hostname ;;

        s)  clear
            echo -e "${WHITE}Add $USER to sudoers (no sudo pw prompt)${RESET}"; echo
            # sudo ignores sudoers.d files with a '.' in the name
            sudoers_file="/etc/sudoers.d/${USER//./_}"
            if [ "$EUID" -eq 0 ]; then
                echo "You are root - nothing to do."
            elif sudo test -f "$sudoers_file" && sudo grep -q "^$USER ALL=(ALL:ALL) NOPASSWD: ALL" "$sudoers_file"; then
                echo -e "${GREEN}$USER is already in sudoers ($sudoers_file)${RESET}"
            else
                sudoers_tmp=$(mktemp)
                echo "$USER ALL=(ALL:ALL) NOPASSWD: ALL" > "$sudoers_tmp"
                if sudo visudo -cf "$sudoers_tmp" >/dev/null; then
                    sudo install -m 0440 -o root -g root "$sudoers_tmp" "$sudoers_file"
                    echo -e "${GREEN}$USER added to sudoers ($sudoers_file)${RESET}"
                else
                    echo -e "${RED}** sudoers entry failed validation - not installed **${RESET}"
                fi
                rm -f "$sudoers_tmp"
            fi
            pause ;;

        v)  clear
            echo -e "${WHITE}Install open-vm-tools (VMware)${RESET}"; echo
            virt=$(systemd-detect-virt 2>/dev/null)
            if [ "$virt" != "vmware" ]; then
                echo -e "${RED}This doesn't look like a VMware VM (detected: ${virt:-none}).${RESET}"
                read -rp "Install anyway? [y/N] " ans
                [[ "${ans,,}" != "y" ]] && { pause; continue; }
            fi
            if pkg_installed open-vm-tools; then
                echo -e "${GREEN}open-vm-tools is already installed${RESET}"
                read -rp "Reinstall? [y/N] " ans
                [[ "${ans,,}" == "y" ]] && { $SUDO apt-get update -qq; $SUDO apt-get install -y --reinstall open-vm-tools; }
            else
                pkg_install open-vm-tools
            fi
            $SUDO systemctl enable --now open-vm-tools >/dev/null 2>&1
            echo; echo -e "${WHITE}open-vm-tools service: $(systemctl is-active open-vm-tools 2>/dev/null)${RESET}"
            pause ;;

        k)  run_ssh_keys ;;

        u)  update_scripts ;;

        r)  read -rp "Reboot $(hostname) now? [y/N] " ans
            if [[ "${ans,,}" == "y" ]]; then $SUDO reboot; fi ;;

        x)  echo "EXIT"; clear; exit ;;
        *)  ;;

    esac
done
