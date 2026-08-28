#!/bin/sh

red='\033[0;31m'
green='\033[0;32m'
yellow='\033[0;33m'
blue='\033[0;34m'
cyan='\033[0;36m'
bold='\033[1m'
nc='\033[0m'
clear

printf "${cyan}${bold}┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓${nc}\n"
printf "${cyan}${bold}┃         xn0furr dfu utility         ┃${nc}\n"
printf "${cyan}${bold}┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛${nc}\n\n"

os="$(uname)"
if [ "$os" = "Darwin" ]; then
    os_type="macos"
elif [ "$os" = "Linux" ]; then
    os_type="linux"
else
    printf "${red}error ┃ unsupported os: $os${nc}\n"
    exit 1
fi

check_dependency() {
    if ! command -v irecovery > /dev/null 2>&1; then
        printf "${yellow}warn ┃ 'irecovery' not found. trying to install it...${nc}\n"
        if [ "$os_type" = "macos" ]; then
            if ! command -v brew > /dev/null 2>&1; then
                printf "${red}error ┃ homebrew not installed. please install homebrew first.${nc}\n"
                exit 1
            fi
            brew install libusb
            brew install irecovery
        elif [ "$os_type" = "linux" ]; then
            if command -v apt-get > /dev/null 2>&1; then
                sudo apt-get update
                sudo apt-get install -y libusb-1.0-0-dev git autoconf automake libtool
                cd /tmp
                git clone https://github.com/libimobiledevice/libirecovery.git
                cd libirecovery
                ./autogen.sh
                make
                sudo make install
                sudo ldconfig
                cd ..
                rm -rf libirecovery
            else
                printf "${red}error ┃ unsupported package manager. you'll need to install libusb and irecovery manually.${nc}\n"
                exit 1
            fi
        fi
        printf "${green}ok ┃ dependencies installed.${nc}\n\n"
    fi
}
check_dependency

check_device_state() {
    if irecovery -q > /dev/null 2>&1; then
        state=$(irecovery -q 2>/dev/null | grep -i "mode:" | awk '{print $2}' | tr -d '\r')
        if [ -z "$state" ]; then
            state="recovery"
        elif echo "$state" | grep -qi "dfu"; then
            state="dfu"
        elif echo "$state" | grep -qi "recovery"; then
            state="recovery"
        else
            state="unknown"
        fi
        return 0
    else
        return 1
    fi
}

printf "${blue}info ┃ looking for device...${nc}\n"

if check_device_state; then
    if [ "$state" = "dfu" ]; then
        model=$(irecovery -q 2>/dev/null | grep -i "model:" | awk '{print $2}' | tr -d '\r')
        product=$(irecovery -q 2>/dev/null | grep -i "product:" | awk '{print $2}' | tr -d '\r')
        if [ -z "$model" ]; then model="unknown"; fi
        if [ -z "$product" ]; then product="unknown"; fi
        
        printf "${green}device ┃${nc} model: ${bold}${model}${nc}\n"
        printf "${green}device ┃${nc} product: ${bold}${product}${nc}\n"
        printf "${green}device ┃${nc} state: ${bold}dfu${nc}\n\n"
        printf "${yellow}info ┃ device is already in dfu mode.${nc}\n"
        printf "${green}you can restore or do whatever now.${nc}\n"
        exit 0
    elif [ "$state" = "recovery" ]; then
        model=$(irecovery -q 2>/dev/null | grep -i "model:" | awk '{print $2}' | tr -d '\r')
        product=$(irecovery -q 2>/dev/null | grep -i "product:" | awk '{print $2}' | tr -d '\r')
        if [ -z "$model" ]; then model="unknown"; fi
        if [ -z "$product" ]; then product="unknown"; fi
        
        printf "${green}device ┃${nc} model: ${bold}${model}${nc}\n"
        printf "${green}device ┃${nc} product: ${bold}${product}${nc}\n"
        printf "${green}device ┃${nc} state: ${bold}recovery${nc}\n\n"
    fi
else
    printf "${yellow}warn ┃ no device found in recovery or dfu mode.${nc}\n"
    printf "${yellow}it might be in normal mode.${nc}\n"
    printf "${yellow}please put it into recovery manually:${nc}\n"
    printf "  1. press and release volume up\n"
    printf "  2. press and release volume down\n"
    printf "  3. hold power until you see 'connect to itunes'\n"
    printf "\n${bold}press enter once it's in recovery mode...${nc} "
    read -r dummy
    
    if check_device_state && [ "$state" = "recovery" ]; then
        model=$(irecovery -q 2>/dev/null | grep -i "model:" | awk '{print $2}' | tr -d '\r')
        product=$(irecovery -q 2>/dev/null | grep -i "product:" | awk '{print $2}' | tr -d '\r')
        if [ -z "$model" ]; then model="unknown"; fi
        if [ -z "$product" ]; then product="unknown"; fi
        
        printf "${green}device ┃${nc} model: ${bold}${model}${nc}\n"
        printf "${green}device ┃${nc} product: ${bold}${product}${nc}\n"
        printf "${green}device ┃${nc} state: ${bold}recovery${nc}\n\n"
    else
        printf "${red}error ┃ device not in recovery. exiting.${nc}\n"
        exit 1
    fi
fi

printf "${cyan}${bold}pick an option:${nc}\n"
printf "  ${green}1)${nc} start dfu transition\n"
printf "  ${blue}2)${nc} exit recovery (reboot)\n"
printf "  ${red}3)${nc} exit\n"
printf "\n${bold}enter choice [1-3]:${nc} "
read -r menu_choice

if [ "$menu_choice" = "3" ]; then
    printf "${cyan}exiting. bye.${nc}\n"
    exit 0
elif [ "$menu_choice" = "2" ]; then
    printf "${blue}action ┃ exiting recovery...${nc}\n"
    irecovery -c "setenv auto-boot true" > /dev/null 2>&1
    irecovery -c "saveenv" > /dev/null 2>&1
    irecovery -c "reboot" > /dev/null 2>&1
    printf "${green}ok ┃ device is rebooting back to normal.${nc}\n"
    exit 0
elif [ "$menu_choice" != "1" ]; then
    printf "${red}error ┃ invalid choice. exiting.${nc}\n"
    exit 1
fi

printf "\n${yellow}${bold}━━━ dfu transition time ━━━${nc}\n"

printf "\n${red}${bold}warning: you're about to go into dfu.${nc}\n"
printf "${yellow}the screen will go dark. follow the button timing carefully.${nc}\n"
printf "${cyan}${bold}the countdown starts right after you press enter.${nc}\n"
printf "${bold}press enter to start...${nc} "
read -r dummy

enter_recovery() {
    printf "${blue}action ┃ resetting to recovery (screen will go dark)...${nc}\n"
    irecovery -c "setenv auto-boot false" > /dev/null 2>&1
    irecovery -c "saveenv" > /dev/null 2>&1
    irecovery -c "reboot" > /dev/null 2>&1
}

enter_recovery

home_button=0
case "$model" in
    *ipad*)
        if echo "$model" | grep -qi "pro"; then
            home_button=0
        else
            home_button=1
        fi
        ;;
    *iphone*)
        if echo "$model" | grep -qiE "iphone[ ]?[6-8]|iphone[ ]?se|iphone[ ]?5|iphone[ ]?4"; then
            home_button=1
        else
            home_button=0
        fi
        ;;
    *)
        home_button=0
        ;;
esac

printf "\n${cyan}${bold}dfu button combo${nc}\n"
if [ "$home_button" -eq 1 ]; then
    printf "${yellow}home button device detected.${nc}\n"
    printf "1. hold ${bold}power${nc} + ${bold}home${nc} for exactly 5 seconds.\n"
    printf "2. after 5 sec, release ${bold}power${nc} but keep holding ${bold}home${nc} for 10 more sec.\n"
    printf "3. release ${bold}home${nc} when the screen stays black.\n"
else
    printf "${yellow}face id device (no home button) detected.${nc}\n"
    printf "1. hold ${bold}power${nc} (side/top) + ${bold}volume down${nc} for exactly 5 seconds.\n"
    printf "2. after 5 sec, release ${bold}power${nc} but keep holding ${bold}volume down${nc} for 10 more sec.\n"
    printf "3. release ${bold}volume down${nc} when the screen stays black.\n"
fi

printf "\n${bold}press the buttons now and hold for 5 seconds:${nc}\n"
for i in 5 4 3 2 1; do
    printf "${red}%d${nc} " "$i"
    sleep 1
done

printf "\n${green}${bold}release power only!${nc} keep holding the other button for 10 seconds:\n"
for i in 10 9 8 7 6 5 4 3 2 1; do
    printf "${blue}%d${nc} " "$i"
    sleep 1
done

printf "\n${green}${bold}release all buttons now.${nc}\n"

printf "\n${blue}info ┃ checking if you're in dfu...${nc}\n"
sleep 2

if check_device_state && [ "$state" = "dfu" ]; then
    printf "${green}${bold}success ┃ you're in dfu!${nc}\n"
    printf "${cyan}you can restore or do whatever now.${nc}\n\n"
else
    printf "${red}${bold}failed ┃ not in dfu.${nc}\n"
    printf "${yellow}try again or do it manually.${nc}\n\n"
fi

printf "${green}dfu transition done.${nc}\n"