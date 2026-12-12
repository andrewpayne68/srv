#!/bin/bash
# srv installer - downloads the Ubuntu server menu to ~/scripts and runs it
# Usage:  curl -sL andrewpayne68.github.io/srv | bash
# Run it again at any time to update.
# Version: v1.04 - Andrew Payne and Claude

main() {
    local BASE="https://raw.githubusercontent.com/andrewpayne68/srv/main"
    local API="https://api.github.com/repos/andrewpayne68/srv/contents"
    local DIR="$HOME/scripts"
    local WHITE='\033[1;37m' RED='\033[1;31m' RESET='\033[0m'

    # Desktops keep ~/scripts as a git checkout of the full (private) scripts - never overwrite that
    if [ -d "$DIR/.git" ]; then
        echo -e "${RED}~/scripts is a git checkout (full scripts) - not overwriting it.${RESET}"
        return 1
    fi

    mkdir -p "$DIR" || return 1
    echo -e "${WHITE}Downloading server menu to ~/scripts...${RESET}"
    for f in menu.sh ubupdate.sh; do
        # API first: raw.githubusercontent.com can serve a copy ~5 minutes old after a push
        if { curl -fsSL -H "Accept: application/vnd.github.raw" "$API/$f?ref=main" -o "$DIR/$f.tmp" 2>/dev/null \
               || curl -fsSL "$BASE/$f?$(date +%s)" -o "$DIR/$f.tmp"; } && [ -s "$DIR/$f.tmp" ]; then
            mv -f "$DIR/$f.tmp" "$DIR/$f"
            chmod 755 "$DIR/$f"
            echo "  $f"
        else
            rm -f "$DIR/$f.tmp"
            echo -e "${RED}Download of $f failed${RESET}"
            return 1
        fi
    done

    # Put ~/scripts on PATH and add a 'menu' alias (menu.sh does the same at every start)
    local rc
    local path_line='[[ ":$PATH:" != *":$HOME/scripts:"* ]] && export PATH="$HOME/scripts:$PATH"  # srv menu'
    local alias_line="alias menu='bash ~/scripts/menu.sh'  # srv menu alias"
    for rc in ~/.bashrc ~/.zshrc; do
        [ "$rc" = ~/.zshrc ] && [ ! -f "$rc" ] && continue
        grep -qF 'export PATH="$HOME/scripts:$PATH"' "$rc" 2>/dev/null || printf '\n%s\n' "$path_line" >> "$rc"
        grep -qE '^[[:space:]]*alias menu=' "$rc" 2>/dev/null || printf '%s\n' "$alias_line" >> "$rc"
    done
    echo -e "${WHITE}Type menu from any folder (new logins, or run: source ~/.bashrc)${RESET}"

    # When piped into bash, stdin is the download - give the menu the keyboard back
    if { true </dev/tty; } 2>/dev/null; then
        exec bash "$DIR/menu.sh" </dev/tty
    else
        echo "Installed. Run: ~/scripts/menu.sh"
    fi
}

# Wrapped in main so a cut-off download never runs half a script
main "$@"
