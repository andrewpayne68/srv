#!/bin/bash
# menu.sh - cut-down Ubuntu server menu (public)
# Install / update:  curl -sL andrewpayne68.github.io/srv | bash
# Version: v1.03 - Andrew Payne and Claude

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

    tput cup 9 15; echo -e "${WHITE}UBUNTU SERVER MENU BY ANDY PAYNE & CLAUDE - V1.03${RESET}"

    tput cup 11 15; echo "1.  Update Ubuntu with ubupdate.sh"
    tput cup 12 15; echo "G.  Check Local Disks (Gparted / lsblk)"
    tput cup 13 15; echo "F.  Fastfetch - Display System Info"
    tput cup 14 15; echo "B.  Btop - System Monitor"
    tput cup 16 15; echo "S.  Add $USER to sudoers (no sudo pw prompt)"
    tput cup 17 15; echo "V.  Install open-vm-tools (VMware)"
    tput cup 18 15; echo "K.  SSH authorized_keys - list / add a public key"
    tput cup 20 15; echo "R.  REBOOT"
    tput cup 21 15; echo "X.  EXIT"

    tput bold; tput cup 23 15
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

        k)  clear
            echo -e "${WHITE}SSH keys allowed to log in to $USER@$(hostname) (~/.ssh/authorized_keys)${RESET}"; echo
            keylist=""
            [ -s ~/.ssh/authorized_keys ] && keylist=$(ssh-keygen -lf ~/.ssh/authorized_keys 2>/dev/null)
            if [ -n "$keylist" ]; then
                echo "$keylist" | awk '{printf "  %d. %s\n", NR, $0}'
            else
                echo "  No keys found."
            fi
            echo
            read -rp "Add new key? [y/N] " ans
            if [[ "${ans,,}" != "y" ]]; then pause; continue; fi
            echo
            echo "Paste the whole line (e.g. ssh-ed25519 AAAA... andy@laptop) and press Enter:"
            read -r newkey
            newkey="$(echo "$newkey" | tr -d '\r' | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')"
            keytmp=$(mktemp)
            echo "$newkey" > "$keytmp"
            echo
            if [ -z "$newkey" ]; then
                echo "Nothing pasted - no change."
            elif ! fp=$(ssh-keygen -lf "$keytmp" 2>/dev/null); then
                echo -e "${RED}** That isn't a valid SSH public key - no change **${RESET}"
                echo "Use the .pub file, e.g. cat ~/.ssh/id_ed25519.pub on your own machine."
            else
                mkdir -p ~/.ssh && chmod 700 ~/.ssh
                touch ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys
                # Compare on the key itself (type + data), not the comment
                keydata=$(echo "$newkey" | awk '{print $2}')
                if grep -qF "$keydata" ~/.ssh/authorized_keys; then
                    echo -e "${GREEN}That key is already in ~/.ssh/authorized_keys${RESET}"
                else
                    # Make sure the file ends with a newline before appending
                    [ -s ~/.ssh/authorized_keys ] && [ -n "$(tail -c1 ~/.ssh/authorized_keys)" ] && echo >> ~/.ssh/authorized_keys
                    echo "$newkey" >> ~/.ssh/authorized_keys
                    echo -e "${GREEN}Key added to ~/.ssh/authorized_keys${RESET}"
                fi
                echo "$fp"
            fi
            rm -f "$keytmp"
            pause ;;

        r)  read -rp "Reboot $(hostname) now? [y/N] " ans
            if [[ "${ans,,}" == "y" ]]; then $SUDO reboot; fi ;;

        x)  echo "EXIT"; clear; exit ;;
        *)  ;;

    esac
done
