#!/bin/bash
set -e
# VERSION 1.06 - 08/10/2024 by Andrew Payne - updated lsb_release -d 2>/dev/null - added sudo NEEDRESTART_MODE=a apt-get dist-upgrade --yes (for 22.04)

   
        


##Variables
DIST_CODENAME=$(lsb_release --codename | cut -f2)
DATE=(date +%F_%T)
RESET='\033[0m'
GRAY='\033[0;37m'
WHITE='\033[1;37m'
RED='\033[1;31m' ## Light Red.
GREEN='\033[1;32m' ## Light Green.


## Checking if the user has run the script with "sudo" or not
if [[ $EUID -ne 0 ]] ; then
    clear
    echo ""
    echo "ubupdate must be run as root or with sudo." 1>&2
    echo ""
    exit 1
fi


function INTRO {
#	clear
#	echo
#	echo -e "${WHITE}  UBUPDATE: All-in-one system update and maintenance script ${RESET}"
#	echo 
#	echo "  Usage: sudo ubupdate <parameter> "
#	echo 
#	echo "	If no parameter is specified, it will just do the regular"
#	echo "	maintenance:"
#	echo 	
#	echo "	 * Updates the list of available packages"
#	echo "	 * Downloads and installs the available updates"
#	echo "	 * Checks if there are older Linux kernels on the system and removes"
#	echo "	   them. However it keeps the current and the previous kernel." 
#	echo "	 * Cleans the downloaded packages cache"
#	echo "	 * Removes obsolete and orphan packages"
#	echo "	 * Deletes package configuration files from removed packages."
#	echo	
#	echo "	Parameter:"	 
#	echo "		 -h          display this help and exit"
#	echo 		 
#	echo "		 -u          Upgrade to the next release."
#	echo "		             (if you are on LTS, it will only upgrade to"
#	echo "		             the next LTS version)"
#	echo 		             
#	echo "		 -d          Force Upgrade to the next development release."
#	echo 
#	echo "		 -eol        CAUTION: Do not use this if your Ubuntu has not" 
#	echo "		             yet reached its End of life support."
#	echo

#read -rsp $'Press any key to continue...\n' -n 1 key
clear
}
function MAINTENANCE {


echo
echo -e "${RED}#######################################${RESET}"
echo -e "${RED}#         ${WHITE}UBUPDATE v1.05              ${RED}#${RESET}"
echo -e "${RED}#######################################${RESET}"
echo
echo -e "${WHITE}uptime:     ${RESET}"
sudo uptime

echo
## echo -e "${WHITE}hostnamectl: ${RESET}"
## sudo hostnamectl | grep Operating
echo
echo -e "${WHITE}lsb_release -dc:     ${RESET}"
lsb_release -d 2>/dev/null
echo
echo
echo -e "${WHITE}Disk Space (df -h):     ${RESET}"
        df -h
        echo

	## install deborphan if missing
	
	#echo -e "${WHITE}Installing deborphan if missing: ${RESET}"
	#echo
	#sudo apt install deborphan -y

	## Updates package lists
	echo
	echo -e "${WHITE}Updating package lists: ${RESET}"
	echo
	sudo apt-get update;

	## Updates packages and libraries
	
	echo
	echo -e "${WHITE}Updating packages and system libraries:${RESET}"
	echo
	sudo NEEDRESTART_MODE=a apt-get full-upgrade --yes;

	## Removes unneeded packages
	
	echo					
	echo -e "${WHITE}Removing unneeded packages and kernels: ${RESET}"
	echo
	sudo apt-get -y --purge autoremove; 


	## purge-old-kernels - remove old kernel packages
	## Using Bikeshed to Purge Old Kernels (Leave 2)
	echo
    sudo apt-get -y install -y debian-goodies byobu
    sudo purge-old-kernels

	echo "Finished purging kernels (Leaving Current plus Previous Only)"
	echo

	## Removes unused config files
	#echo -e "${WHITE}Removing unused config files: ${RESET}"
	#echo
	#sudo deborphan -n --find-config | xargs sudo apt-get -y --purge autoremove;

	## Removes package files that can no longer be downloaded and everything except
	## the lock file in /var/cache/apt/archives, including directories.
	
	echo
	echo -e "${WHITE}Clean downloaded temporary packages ${RESET}"
	echo
	sudo apt-get -y autoclean; sudo apt-get -y clean;

	echo
	echo -e "${WHITE}Checking to see if a reboot is required ${RESET}"
	echo
	## Check to see if a reboot is required
	if [ -f /var/run/reboot-required ]; then
 		echo
   		echo -e "${RED}Reboot Required ${RESET}"
   		else echo "No Reboot Required"
	fi


}

function UPGRADE_EOL_TO_NEXT {

cp "/etc/apt/sources.list" "/etc/apt/sources.eol_${DATE}"
cat <<EOT > /etc/apt/sources.list
deb http://old-releases.ubuntu.com/ubuntu/ $DIST_CODENAME main restricted universe multiverse
deb http://old-releases.ubuntu.com/ubuntu/ $DIST_CODENAME-updates main restricted universe multiverse
deb http://old-releases.ubuntu.com/ubuntu/ $DIST_CODENAME-security main restricted universe multiverse

EOT

sudo apt-get install update-manager-core
sudo NEEDRESTART_MODE=a apt-get dist-upgrade --yes
sudo do-release-upgrade
}

function UPGRADE_TO_NEXT_RELEASE {

	echo -e "${WHITE}UPGRADE TO NEXT RELEASE ${RESET}"
	do-release-upgrade
}

function UPGRADE_TO_DEVEL_RELEASE {

	echo -e "${WHITE}UPGRADE TO NEXR DEV RELEASE ${RESET}"
	do-release-upgrade -d
}

function SHOW_HELP {
	cat << EOF

	UBUPDATE: All-in-one system update and maintenance app ${RESET}"
	 
	Usage: sudo ubupdate <parameter> "
	 
	If no parameter is specified, it will just do the regular"
	maintenance:"
	 	
		 * Updates the list of available packages"
		 * Downloads and installs the available updates"
		 * Checks if there are older Linux kernels on the system and removes"
		   them. However it keeps the current and the previous kernel." 
		 * Cleans the downloaded packages cache"
		 * Removes obsolete and orphan packages"
		 * Deletes package configuration files from removed packages."
		
		 Parameter:"	 
			 -h          display this help and exit"
	 		 
			 -u          Upgrade to the next release."
			             Note if you are on a regular release, "
			             it will upgrade to the next one."
			             If you are on LTS, it will only upgrade"
					     to the next LTS."
	 		             
			 -d          Upgrade to the next development release"
	 
			 -eol        CAUTION: Do not use this if your Ubuntu has not" 
	  	        	 	 reached its End of life support."
	  	     			 This option is for Ubuntu releases that have"
	  	 	     		 reached their EOL and the user wants to upgrade"
	 		       		 it to the next supported version."
	
EOF
}

function COMPLETED {
echo
echo -e "${RED}#######################################${RESET}"
echo -e "${RED}#             ${WHITE}COMPLETED               ${RED}#${RESET}"
echo -e "${RED}#######################################${RESET}"
echo
	## End of script
}

# The main process starts
while [ "$1" != "" ]; do
    case $1 in
        -u | --upgrade )     INTRO && MAINTENANCE && UPGRADE_TO_NEXT_RELEASE
                             exit
                                ;;
        -d | --development ) INTRO && MAINTENANCE && UPGRADE_TO_DEVEL_RELEASE
                             exit
                                ;;
        -h | --help )        SHOW_HELP
                             exit
                                ;;
        -eol | --end-of-life-upgrade ) UPGRADE_EOL_TO_NEXT
                             exit
                                ;;
        * )                  SHOW_HELP
                             exit 1
    esac
done
## If no parameter is given just do the regular maintenance
MAINTENANCE && COMPLETED
