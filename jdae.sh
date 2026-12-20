#!/bin/bash

logfile="/tmp/jdae.log"
echo "Installation started: $(date)" > $logfile
umount -Rv /mnt &>> $logfile
swapoff -av &>> $logfile
cryptsetup close -v /dev/mapper/root &>> $logfile

setlocale(){
    loop=1
    clear
    while [[ $loop == 1 ]]; do
        choice=$(gum choose "Tiny" "Small (HD default)" "Regular" "Large (4K default)" "Huge" "Colossal" "Done" --header="Select a font size, then select Done to continue: ")
        case $choice in
            "Tiny")
                setfont drdos8x8
                clear
                ;;
            "Small (HD default)")
                setfont
                clear
                ;;
            "Regular")
                setfont ter-124b
                clear
                ;;
            "Large (4K default)")
                setfont ter-132b
                clear
                ;;
            "Huge")
                setfont ter-124b -d
                clear
                ;;
            "Colossal")
                setfont ter-132b -d
                clear
                ;;
            "Done")
                if (( $(tput cols) < 90 )); then
                    clear
                    echo
                    echo "The screen must be at least 90 characters wide!"
                    echo "Please choose a smaller font!"
                    echo
                else
                    loop=0
                fi
                ;;
        esac
    done
    keymaps=$(localectl list-keymaps)
    locales=$(ls /usr/share/i18n/locales)
    timezones=$(timedatectl list-timezones)
    loop=1
    while [[ $loop == 1 ]]; do
        clear
        choice=$(gum choose "United Kingdom (default)" "United States" "Other" --header="Select your keyboard layout:")
        case $choice in
            "United Kingdom (default)")
                keys="uk"
                loop=0
                ;;
            "United States")
                keys="us"
                loop=0
                ;;
            "Other")
                clear
                keys="uk"
                submenu=1
                while [[ $submenu == 1 ]]; do
                    choice=$(gum choose "Select a keyboard layout" "List all available layouts (press q to stop viewing)" --header="Choose an option:")
                    case $choice in
                        "Select a keyboard layout")
                            clear
                            keys=$(gum input --prompt="Enter a keyboard layout: " --placeholder="uk")
                            if [[ $keys == "" ]]; then
                                keys=uk
                            fi
                            if [[ $keymaps != *"$keys"* ]]; then
                                clear
                                echo
                                echo "You did not select a valid keyboard layout!"
                            else
                                loadkeys $keys
                                submenu=0
                                loop=0
                            fi
                            ;;
                        "List all available layouts (press q to stop viewing)")
                            clear
                            localectl list-keymaps
                            clear
                            ;;
                        *)
                            ;;
                    esac
                done
                ;;
            *)
                ;;
        esac
    done
    loadkeys $keys
    loop=1
    while [[ $loop == 1 ]]; do
        clear
        choice=$(gum choose "English - United Kingdom (default)" "English - United States" "Other" --header="Select your locale:")
        case $choice in
            "English - United Kingdom (default)")
                locale="en_GB"
                loop=0
                ;;
            "English - United States")
                locale="en_US"
                loop=0
                ;;
            "Other")
                clear
                locale="en_GB"
                submenu=1
                while [[ $submenu == 1 ]]; do
                    choice=$(gum choose "Select a locale" "List all available locales (press q to stop viewing)" --header="Choose an option:")
                    case $choice in
                        "Select a locale")
                            clear
                            locale=$(gum input --prompt="Enter a locale: " --placeholder="en_GB")
                            if [[ $locale == "" ]]; then
                                locale="en_GB"
                            fi
                            if [[ $locales != *"$locale"* ]]; then
                                clear
                                echo
                                echo "You did not select a valid locale!"
                            else
                                submenu=0
                                loop=0
                            fi
                            ;;
                        "List all available locales (press q to stop viewing)")
                            clear
                            ls /usr/share/i18n/locales | less
                            clear
                            ;;
                        *)
                            ;;
                    esac
                done
                ;;
            *)
                ;;
        esac
    done
    loop=1
    while [[ $loop == 1 ]]; do
        clear
        choice=$(gum choose "London (default)" "New York" "Other" --header="Select your timezone:")
        case $choice in
            "London (default)")
                timezone="Europe/London"
                loop=0
                ;;
            "New York")
                timezone="US/Eastern"
                loop=0
                ;;
            "Other")
                clear
                timezone="Europe/London"
                submenu=1
                while [[ $submenu == 1 ]]; do
                    choice=$(gum choose "Select a timezone" "List all available timezones (press q to stop viewing)" --header="Choose an option:")
                    case $choice in
                        "Select a timezone")
                            clear
                            timezone=$(gum input --prompt="Enter a timezone: " --placeholder="Europe/London")
                            if [[ $locale == "" ]]; then
                                timezone="Europe/London"
                            fi
                            if [[ $timezones != *"$timezone"* ]]; then
                                clear
                                echo
                                echo "You did not select a valid timezone!"
                            else
                                submenu=0
                                loop=0
                            fi
                            ;;
                        "List all available timezones (press q to stop viewing)")
                            clear
                            timedatectl list-timezones
                            clear
                            ;;
                        *)
                            ;;
                    esac
                done
                ;;
            *)
                ;;
        esac
    done
}

diskpart(){
    loop=1
    clear
    while [[ $loop == 1 ]]; do
        echo "Available disks:"
        echo
        # List available disks
        #lsblk -d -o NAME,SIZE,LABEL
        hwinfo --disk --short
        echo
        echo "Recommended minimum disk space: 64GB for VMs, 128GB for real hardware"
        disk=$(gum input --prompt="The disk to install to is /dev/___: ")

        # Check that disk exists and is writable
        if ! [[ -b /dev/$disk ]]; then
            clear
            echo
            echo "Disk /dev/$disk does not exist!"
            echo
        else
            if ! [[ -w /dev/$disk ]]; then
                clear
                echo
                echo "Disk /dev/$disk is not writable!"
                echo "Check that the disk is not in use!"
                echo
            else
                disksize=$(blockdev --getsize64 /dev/$disk)
                if (( $disksize < $mindisk )); then
                    echo
                    echo -e '\e[31m'"WARNING: This disk is too small for your selected set of packages!"'\e(B\e[m'
                    echo -e '\e[31m'"The minimum required disk size for your set of packages is ${mingb}GB!"
                    echo -e '\e[31m'"It is very likely that you will encounter errors during installation!"
                    echo -e '\e[31m'"Choose another set of packages if you cannot use another disk!"
                fi
                echo
                echo -e '\e[3m'"The contents of disk /dev/$disk will be changed or erased!"'\e(B\e[m'
                echo -e '\e[3m'"Double check that you have selected the correct disk!"'\e(B\e[m'
                choice=$(gum choose "I understand, continue" "Choose another disk" "Cancel the installation (power off)" --header="Are you sure you want to continue?")
                case $choice in
                    "I understand, continue")
                        loop=0
                        ;;
                    "Cancel the installation (power off)")
                        poweroff
                        exit 1
                        ;;
                    *)
                        clear
                        ;;
                esac
            fi
        fi
    done
    loop=1
    while [[ $loop == 1 ]]; do
        clear
        choice=$(gum choose "Automatic partition layout (uses entire disk)" "Manual configuration" --header="Choose a partitioning method:")
        case $choice in
            "Automatic partition layout (uses entire disk)")
                rootno=3
                bootno=1
                swapno=2
                formboot=1
                manpart=0
                loop=0
                ;;
            "Manual configuration")
                manpart=1
                loop=0
                ;;
            *)
                ;;
        esac
    done
    loop=1
    while [[ $loop == 1 ]]; do
        clear
        choice=$(gum choose "ext4 (default)" "btrfs" "xfs" "f2fs" "Help" --header="Choose a root filesystem:")
        case $choice in
            "ext4 (default)")
                rootfs="ext4"
                loop=0
                ;;
            "btrfs")
                rootfs="btrfs"
                loop=0
                ;;
            "xfs")
                rootfs="xfs"
                loop=0
                ;;
            "f2fs")
                rootfs="f2fs"
                loop=0
                ;;
            "Help")
                clear
                echo -e '\e[3m'"Help page: Filesystems"'\e(B\e[m'
                echo
                echo -e '\e[35m'"ext4"'\e(B\e[m'":"
                echo "The default option. Balances performance and simplicity."
                echo
                echo -e '\e[35m'"btrfs"'\e(B\e[m'":"
                echo "Has copy-on-write functionality to easily make backups. Good for data integrity, but may run slightly slower."
                echo
                echo -e '\e[35m'"xfs"'\e(B\e[m'":"
                echo "High performance filesystem. Good for servers and large drives, but cannot be shrunk."
                echo
                echo -e '\e[35m'"f2fs"'\e(B\e[m'":"
                echo "A filesystem designed for flash storage and SSDs. Can improve your SSD's lifespan, but is slightly less stable."
                echo
                echo -e '\e[3m'"Press any key to continue..."'\e(B\e[m'
                read -n 1
                ;;
            *)
                ;;
        esac
    done
    loop=1
    while [[ $loop == 1 ]]; do
        clear
        choice=$(gum choose "Yes" "No" "Help" --header="Would you like to encrypt your root partition?")
        case $choice in
            "Yes")
                crypt=1
                clear
                valid=0
                while [[ $valid == 0 ]]; do
                    cryptpass=$(gum input --prompt="Enter the encryption password: " --password)
                    if [[ $cryptpass == "" ]]; then
                        clear
                        echo "Password cannot be blank!"
                        echo
                    else
                        clear
                        cryptconf=$(gum input --prompt="Confirm password: " --password)
                        if [[ $cryptconf == $cryptpass ]]; then
                            clear
                            printf -v cryptstar '%*s' "${#cryptpass}" ''
                            cryptstar=${cryptstar// /*}
                            valid=1
                        else
                            clear
                            echo "Passwords do not match!"
                            echo
                        fi
                    fi
                done
                loop=0
                ;;
            "No")
                crypt=0
                loop=0
                ;;
            "Help")
                clear
                echo -e '\e[3m'"Help page: Disk Encryption"'\e(B\e[m'
                echo
                echo "This will ask you for an encryption password every time you start your machine."
                echo "Files on your main partition will be inaccessible without the key, making your system more secure."
                echo "This may cause issues with some boot animations, and your main partition cannot be unlocked if you forget the key."
                echo
                echo -e '\e[3m'"Press any key to continue..."'\e(B\e[m'
                read -n 1
                ;;
            *)
                ;;
        esac
    done
}

pkgs(){
    loop=1
    while [[ $loop == 1 ]]; do
        clear
        choice=$(gum choose "Desktop with Plasma (default)" "Desktop with Hyprland" "Desktop with Xfce" "Desktop with LXQt" "Command line" "Minimal" "Help" --header="Choose a set of packages:")
        case $choice in
            "Desktop with Plasma (default)")
                pkglist="base linux linux-firmware linux-headers filelight flatpak screenfetch fastfetch tree htop btop partitionmanager plymouth dolphin discover packagekit packagekit-qt6 plasma sddm vlc vlc-plugins-all iwd git nano kate ark konsole dialog limine sudo efibootmgr networkmanager network-manager-applet base-devel btrfs-progs dosfstools e2fsprogs xfsprogs f2fs-tools power-profiles-daemon man-db man-pages sl wget bash-completion fwupd fd parallel pipewire-alsa sof-firmware pavucontrol"
                profile="Desktop (Plasma)"
                loop=0
                ;;
            "Desktop with Hyprland")
                pkglist="base linux linux-firmware linux-headers filelight flatpak screenfetch fastfetch tree htop btop xdg-user-dirs partitionmanager plymouth dolphin discover packagekit packagekit-qt6 vlc vlc-plugins-all iwd hyprland kitty wofi waybar hyprpaper git nano kate ark konsole dialog sddm limine sudo efibootmgr networkmanager network-manager-applet base-devel blueman dunst wireplumber noto-fonts pipewire-pulse nerd-fonts sof-firmware sddm-kcm plymouth-kcm systemsettings breeze breeze-cursors breeze-plymouth flatpak-kcm plasma-integration btrfs-progs dosfstools e2fsprogs xfsprogs f2fs-tools man-db man-pages sl wget bash-completion fwupd fd parallel pipewire-alsa sof-firmware"
                profile="Desktop (Hyprland)"
                loop=0
                ;;
            "Desktop with Xfce")
                pkglist="base linux linux-firmware linux-headers filelight flatpak screenfetch fastfetch tree htop btop xfce4 xfce4-goodies xdg-user-dirs gparted plymouth thunar gvfs discover packagekit packagekit-qt6 vlc vlc-plugins-all iwd git nano ark dialog lightdm lightdm-gtk-greeter lightdm-gtk-greeter-settings limine sudo efibootmgr networkmanager network-manager-applet base-devel btrfs-progs dosfstools e2fsprogs xfsprogs f2fs-tools pulseaudio pavucontrol man-db man-pages sl wget bash-completion fwupd fd parallel pipewire-alsa sof-firmware"
                profile="Desktop (Xfce)"
                loop=0
                ;;
            "Desktop with LXQt")
                pkglist="base linux linux-firmware linux-headers filelight flatpak screenfetch fastfetch tree htop btop partitionmanager plymouth thunar gvfs discover packagekit packagekit-qt6 lxqt vlc vlc-plugins-all iwd git nano kate ark dialog lightdm lightdm-gtk-greeter lightdm-gtk-greeter-settings limine sudo efibootmgr networkmanager network-manager-applet base-devel btrfs-progs dosfstools e2fsprogs xfsprogs f2fs-tools man-db man-pages sl wget bash-completion fwupd fd parallel pipewire-alsa sof-firmware"
                profile="Desktop (LXQt)"
                loop=0
                ;;
            "Command line")
                pkglist="base linux linux-firmware linux-headers screenfetch fastfetch tree htop plymouth iwd python git nano dialog limine sudo efibootmgr networkmanager base-devel btrfs-progs dosfstools e2fsprogs xfsprogs f2fs-tools man-db man-pages sl wget bash-completion fwupd fd parallel pipewire-alsa sof-firmware"
                profile="Command line"
                loop=0
                ;;
            "Minimal")
                pkglist="base linux linux-firmware git iwd python nano limine sudo efibootmgr networkmanager base-devel"
                profile="Minimal"
                loop=0
                ;;
            "Help")
                clear
                echo -e '\e[3m'"Help page: Package Sets and Desktop Environments"'\e(B\e[m'
                echo
                echo -e '\e[35m'"Desktop (Plasma)"'\e(B\e[m'":"
                echo "An easy-to-use Windows-like desktop which is highly customisable and stable."
                echo "This is the best option for beginners, although it may run slower on old systems."
                echo
                echo -e '\e[35m'"Desktop (Hyprland)"'\e(B\e[m'":"
                echo "An extremely lightweight and configurable tiling window manager."
                echo "It is very complicated and may be unstable, especially on virtual machines."
                echo
                echo -e '\e[35m'"Desktop (Xfce)"'\e(B\e[m'":"
                echo "A somewhat Mac-like desktop which is fast and customisable."
                echo "It is slightly more complicated than Plasma."
                echo
                echo -e '\e[35m'"Desktop (LXQt)"'\e(B\e[m'":"
                echo "A more advanced but very lightweight Windows-like desktop."
                echo "Ideal for low-end machines."
                echo
                echo -e '\e[35m'"Command line"'\e(B\e[m'":"
                echo "A simple text interface with some basic utilities."
                echo "This option is ideal if you wish to install a different desktop environment."
                echo
                echo -e '\e[35m'"Minimal"'\e(B\e[m'":"
                echo "The most basic set of packages with no extras."
                echo "This is recommended for servers or extremely slow machines."
                echo
                echo -e '\e[3m'"Press any key to continue..."'\e(B\e[m'
                read -n 1
                ;;
            *)
                ;;
        esac
    done

    clear
    echo "==> Calculating the minimum required disk space..."

    echo " -> Retrieving list of packages..."
    expkglist=$(
        for pkg in $pkglist; do
            if pacman -Sgq "$pkg" >/dev/null 2>&1; then
                pacman -Sgq "$pkg"
            else
                printf '%s\n' "$pkg"
            fi
        done | sort -u | xargs
    )

    echo " -> Calculating total download size..."
    dlsize=$(pacman -Si $expkglist | awk '/Download Size/ {sum += $4 * ($5 == "MiB" ? 1024*1024 : $5 == "KiB" ? 1024 : 1)} END {print int(sum)}')
    echo " -> Calculating total install size..."
    insize=$(pacman -Si $expkglist | awk '/Installed Size/ {sum += $4 * ($5 == "MiB" ? 1024*1024 : $5 == "KiB" ? 1024 : 1)} END {print int(sum)}')
    echo " -> Calculating swap size..."
    ram=$(grep MemTotal /proc/meminfo | awk '{print $2 * 1024}')
    mindisk=$((dlsize+insize+ram+9487198679))
    mingb=$(awk -v num="$mindisk" 'BEGIN { print int((num / (1024^3)) + 0.5) }')

    kernel="linux"
    browser="Firefox"
    browserpkg="firefox firefox-i18n-uk firefox-ublock-origin"
    getwinfs=0
    getapplefs=0
    getjfs=0
    getudf=0
    getzfs=0
    getsteam=0
    getlutris=0
    getwinboat=0
    getbottles=0
    gpudrv=0
    gpuconf="None"
    gettimeshift=0
    getclamav=1
    getvpn=0

    loop=1
    while [[ $loop == 1 ]]; do
        clear
        echo -e '\e[3m'"--------------Extra packages menu----------------"'\e(B\e[m'
        echo -e '\e[3m'"Select an option to change whether to install it."'\e(B\e[m'
        echo -e '\e[3m'"It's strongly recommended to select a GPU driver."'\e(B\e[m'
        echo -e '\e[3m'"-------------------------------------------------"'\e(B\e[m'
        echo
        echo -e '\e[36m'"[1]" '\e(B\e[m'"Kernel: $kernel"
        echo -e '\e[36m'"[2]" '\e(B\e[m'"Web browser: $browser"
        echo -e '\e[36m'"[3]" '\e(B\e[m'"Filesystem utilities:"
        if [[ $getwinfs == 0 ]]; then
            echo -e '\e[35m'"==>" '\e(B\e[m'"Windows filesystems (NTFS and exFAT): No"
        else
            echo -e '\e[35m'"==>" '\e(B\e[m'"Windows filesystems (NTFS and exFAT): Yes"
        fi
        if [[ $getapplefs == 0 ]]; then
            echo -e '\e[35m'"==>" '\e(B\e[m'"macOS filesystems (HFS and APFS): No"
        else
            echo -e '\e[35m'"==>" '\e(B\e[m'"macOS filesystems (HFS and APFS): Yes"
        fi
        if [[ $getzfs == 0 ]]; then
            echo -e '\e[35m'"==>" '\e(B\e[m'"ZFS (high performance filesystem): No"
        else
            echo -e '\e[35m'"==>" '\e(B\e[m'"ZFS (high performance filesystem): Yes"
        fi
        if [[ $getudf == 0 ]]; then
            echo -e '\e[35m'"==>" '\e(B\e[m'"UDF (DVD filesystem): No"
        else
            echo -e '\e[35m'"==>" '\e(B\e[m'"UDF (DVD filesystem): Yes"
        fi
        if [[ $getjfs == 0 ]]; then
            echo -e '\e[35m'"==>" '\e(B\e[m'"JFS (IBM filesystem): No"
        else
            echo -e '\e[35m'"==>" '\e(B\e[m'"JFS (IBM filesystem): Yes"
        fi
        echo -e '\e[36m'"[4]" '\e(B\e[m'"Gaming packages:"
        if [[ $getsteam == 0 ]]; then
            echo -e '\e[35m'"==>" '\e(B\e[m'"Steam: No"
        else
            echo -e '\e[35m'"==>" '\e(B\e[m'"Steam: Yes"
        fi
        if [[ $getlutris == 0 ]]; then
            echo -e '\e[35m'"==>" '\e(B\e[m'"Lutris (game manager): No"
        else
            echo -e '\e[35m'"==>" '\e(B\e[m'"Lutris (game manager): Yes"
        fi
        if [[ $getwinboat == 0 ]]; then
            echo -e '\e[35m'"==>" '\e(B\e[m'"Winboat (run Windows apps on Linux): No"
        else
            echo -e '\e[35m'"==>" '\e(B\e[m'"Winboat (run Windows apps on Linux): Yes"
        fi
        echo -e '\e[36m'"[5]" '\e(B\e[m'"GPU Driver: $gpuconf"
        if [[ $gettimeshift == 0 ]]; then
            echo -e '\e[36m'"[6]" '\e(B\e[m'"Timeshift (backup utility): No"
        else
            echo -e '\e[36m'"[6]" '\e(B\e[m'"Timeshift (backup utility): Yes"
        fi
        if [[ $getclamav == 0 ]]; then
            echo -e '\e[36m'"[7]" '\e(B\e[m'"ClamAV (antivirus + threat scanner): No"
        else
            echo -e '\e[36m'"[7]" '\e(B\e[m'"ClamAV (antivirus + threat scanner): Yes"
        fi
        echo
        echo -e '\e[36m'"[0]" '\e(B\e[m'"Done"
        read -n 1 choice
        case $choice in
            1)
                clear
                choice=$(gum choose "Standard kernel (default)" "Zen kernel" "CachyOS kernel" "Hardened kernel" "Help" --header="Select a kernel:")
                case $choice in
                    "Standard kernel (default)")
                        kernel="linux"
                        ;;
                    "Zen kernel")
                        kernel="linux-zen"
                        ;;
                    "CachyOS kernel")
                        clear
                        echo -e '\e[3m'"You have chosen the CachyOS kernel."'\e(B\e[m'
                        echo -e '\e[3m'"Using this kernel can noticeably improve your performance in games."'\e(B\e[m'
                        echo -e '\e[3m'"However, it can also be unstable and unsupported by some software and hardware."'\e(B\e[m'
                        choice=$(gum choose "I understand, continue" "No, choose another kernel" --header="Are you sure you want to use this kernel?")
                        case $choice in
                            "I understand, continue")
                                kernel="linux-cachyos"
                                ;;
                            "No, keep my current kernel")
                                ;;
                            *)
                                ;;
                        esac
                        ;;
                    "Hardened kernel")
                        kernel="linux-hardened"
                        ;;
                    "Help")
                        clear
                        echo -e '\e[3m'"Help page: Kernels"'\e(B\e[m'
                        echo
                        echo -e '\e[35m'"Standard Kernel"'\e(B\e[m'":"
                        echo "The regular Linux kernel, extremely stable and best for general use."
                        echo "It is strongly recommended to choose this option if you have no reason to use another kernel."
                        echo
                        echo -e '\e[35m'"Zen Kernel"'\e(B\e[m'":"
                        echo "Like the standard kernel, but with optimisations focused towards desktop responsiveness."
                        echo "Can make your experience smoother and improve game performance, but can use more power."
                        echo
                        echo -e '\e[35m'"CachyOS Kernel"'\e(B\e[m'":"
                        echo "Has many optimisations specific to x86_64 CPUs which can greatly increase performance."
                        echo "You may see higher FPS from using this kernel, but you may experience compatibility issues."
                        echo
                        echo -e '\e[35m'"Hardened Kernel"'\e(B\e[m'":"
                        echo "Has extra mitigations for security exploits, which can prevent malware or cyberattacks."
                        echo "Very good for a more secure system, but may cause compatibility and performance issues."
                        echo
                        echo -e '\e[3m'"Press any key to continue..."'\e(B\e[m'
                        read -n 1
                        ;;
                esac
                ;;
            2)
                clear
                choice=$(gum choose "Firefox (default)" "LibreWolf" "Waterfox" "Floorp" "Midori" "Zen Browser" "Thorium" "Ungoogled Chromium" "Helium Browser" "Brave" "Vivaldi" "Tor Browser" "Mullvad Browser" "None" --header="Choose a web browser:")
                case $choice in
                    "Firefox (default)")
                        browser="Firefox"
                        browserpkg="firefox firefox-i18n-uk firefox-ublock-origin"
                        ;;
                    "LibreWolf")
                        browser="LibreWolf"
                        browserpkg="librewolf firefox-ublock-origin"
                        ;;
                    "Waterfox")
                        browser="Waterfox"
                        browserpkg="waterfox-bin firefox-ublock-origin"
                        ;;
                    "Floorp")
                        browser="Floorp"
                        browserpkg="floorp-bin firefox-ublock-origin"
                        ;;
                    "Midori")
                        browser="Midori"
                        browserpkg="midori-bin firefox-ublock-origin"
                        ;;
                    "Zen Browser")
                        browser="Zen Browser"
                        browserpkg="zen-browser-bin firefox-ublock-origin"
                        ;;
                    "Thorium")
                        browser="Thorium"
                        browserpkg="thorium-browser-bin ublock-origin"
                        ;;
                    "Ungoogled Chromium")
                        browser="Ungoogled Chromium"
                        browserpkg="ungoogled-chromium-bin ublock-origin"
                        ;;
                    "Helium Browser")
                        browser="Helium Browser"
                        browserpkg="helium-browser-bin ublock-origin"
                        ;;
                    "Brave")
                        browser="Brave"
                        browserpkg="brave-bin ublock-origin"
                        ;;
                    "Vivaldi")
                        browser="Vivaldi"
                        browserpkg="vivaldi ublock-origin"
                        ;;
                    "Tor Browser")
                        browser="Tor Browser"
                        browserpkg="tor-browser-bin firefox-ublock-origin"
                        ;;
                    "Mullvad Browser")
                        browser="Mullvad Browser"
                        browserpkg="mullvad-browser-bin firefox-ublock-origin"
                        ;;
                    "None")
                        browser="None"
                        browserpkg=""
                        ;;
                esac
                ;;
            3)
                submenu=1
                while [[ $submenu == 1 ]]; do
                    clear
                    echo -e '\e[3m'"Filesystem utilities:"'\e(B\e[m'
                    echo
                    if [[ $getwinfs == 0 ]]; then
                        echo -e '\e[36m'"[1]" '\e(B\e[m'"Windows filesystems (NTFS and exFAT): No"
                    else
                        echo -e '\e[36m'"[1]" '\e(B\e[m'"Windows filesystems (NTFS and exFAT): Yes"
                    fi
                    if [[ $getapplefs == 0 ]]; then
                        echo -e '\e[36m'"[2]" '\e(B\e[m'"macOS filesystems (HFS and APFS): No"
                    else
                        echo -e '\e[36m'"[2]" '\e(B\e[m'"macOS filesystems (HFS and APFS): Yes"
                    fi
                    if [[ $getzfs == 0 ]]; then
                        echo -e '\e[36m'"[3]" '\e(B\e[m'"ZFS (high performance filesystem): No"
                    else
                        echo -e '\e[36m'"[3]" '\e(B\e[m'"ZFS (high performance filesystem): Yes"
                    fi
                    if [[ $getudf == 0 ]]; then
                        echo -e '\e[36m'"[4]" '\e(B\e[m'"UDF (DVD filesystem): No"
                    else
                        echo -e '\e[36m'"[4]" '\e(B\e[m'"UDF (DVD filesystem): Yes"
                    fi
                    if [[ $getjfs == 0 ]]; then
                        echo -e '\e[36m'"[5]" '\e(B\e[m'"JFS (IBM filesystem): No"
                    else
                        echo -e '\e[36m'"[5]" '\e(B\e[m'"JFS (IBM filesystem): Yes"
                    fi
                    echo -e '\e[36m'"[6]" '\e(B\e[m'"Yes to all"
                    echo -e '\e[36m'"[7]" '\e(B\e[m'"No to all"
                    echo
                    echo -e '\e[36m'"[0]" '\e(B\e[m'"Go back"
                    read -n 1 choice
                    case $choice in
                        1)
                            getwinfs=$((1 - getwinfs))
                            ;;
                        2)
                            getapplefs=$((1 - getapplefs))
                            ;;
                        3)
                            getzfs=$((1 - getzfs))
                            ;;
                        4)
                            getudf=$((1 - getudf))
                            ;;
                        5)
                            getjfs=$((1 - getjfs))
                            ;;
                        6)
                            getwinfs=1
                            getapplefs=1
                            getjfs=1
                            getudf=1
                            getzfs=1
                            ;;
                        7)
                            getwinfs=0
                            getapplefs=0
                            getjfs=0
                            getudf=0
                            getzfs=0
                            ;;
                        0)
                            submenu=0
                            ;;
                    esac
                done
                ;;
            4)
                submenu=1
                while [[ $submenu == 1 ]]; do
                    clear
                    echo -e '\e[3m'"Gaming packages:"'\e(B\e[m'
                    echo
                    if [[ $getsteam == 0 ]]; then
                        echo -e '\e[36m'"[1]" '\e(B\e[m'"Steam: No"
                    else
                        echo -e '\e[36m'"[1]" '\e(B\e[m'"Steam: Yes"
                    fi
                    if [[ $getlutris == 0 ]]; then
                        echo -e '\e[36m'"[2]" '\e(B\e[m'"Lutris (game manager): No"
                    else
                        echo -e '\e[36m'"[2]" '\e(B\e[m'"Lutris (game manager): Yes"
                    fi
                    if [[ $getwinboat == 0 ]]; then
                        echo -e '\e[36m'"[3]" '\e(B\e[m'"Winboat (run Windows apps on Linux): No"
                    else
                        echo -e '\e[36m'"[3]" '\e(B\e[m'"Winboat (run Windows apps on Linux): Yes"
                    fi
                    echo -e '\e[36m'"[4]" '\e(B\e[m'"Yes to all"
                    echo -e '\e[36m'"[5]" '\e(B\e[m'"No to all"
                    echo
                    echo -e '\e[36m'"[0]" '\e(B\e[m'"Go back"
                    read -n 1 choice
                    case $choice in
                        1)
                            getsteam=$((1 - getsteam))
                            ;;
                        2)
                            getlutris=$((1 - getlutris))
                            ;;
                        3)
                            getwinboat=$((1 - getwinboat))
                            ;;
                        4)
                            getsteam=1
                            getlutris=1
                            getwinboat=1
                            ;;
                        5)
                            getsteam=0
                            getlutris=0
                            getwinboat=0
                            ;;
                        0)
                            submenu=0
                            ;;
                    esac
                done
                ;;
            5)
                submenu=1
                while [[ $submenu == 1 ]]; do
                    clear
                    echo -e '\e[3m'"Select your graphics card driver."'\e(B\e[m'
                    echo -e '\e[3m'"For Nvidia, open source drivers are better for more recent cards (GTX 1650 or newer)."'\e(B\e[m'
                    echo -e '\e[3m'"If your machine has no graphics card, select your CPU manufacturer."'\e(B\e[m'
                    choice=$(gum choose "Intel" "AMD (Radeon)" "Nvidia (Open Source)" "Nvidia (Proprietary)" "No Driver" --header="")
                    case $choice in
                        "Intel")
                            gpudrv=1
                            gpupkg="vulkan-intel xf86-video-intel lib32-vulkan-intel"
                            gpuconf="Intel"
                            submenu=0
                            ;;
                        "AMD (Radeon)")
                            gpudrv=1
                            gpupkg="vulkan-radeon xf86-video-amdgpu lib32-vulkan-radeon"
                            gpuconf="AMD (Radeon)"
                            submenu=0
                            ;;
                        "Nvidia (Open Source)")
                            gpudrv=1
                            gpupkg="vulkan-nouveau xf86-video-nouveau lib32-vulkan-nouveau nvidia-utils nvidia-open-dkms lib32-nvidia-utils nvidia-settings"
                            gpuconf="Nvidia (Open Source)"
                            submenu=0
                            ;;
                        "Nvidia (Proprietary)")
                            gpudrv=1
                            gpupkg="vulkan-nouveau xf86-video-nouveau lib32-vulkan-nouveau nvidia-utils nvidia-dkms lib32-nvidia-utils nvidia-settings"
                            gpuconf="Nvidia (Proprietary)"
                            submenu=0
                            ;;
                        "No Driver")
                            gpudrv=0
                            gpupkg=""
                            gpuconf="None"
                            submenu=0
                            ;;
                        *)
                            ;;
                    esac
                done
                ;;
            6)
                gettimeshift=$((1 - gettimeshift))
                ;;
            7)
                getclamav=$((1 - getclamav))
                ;;
            0)
                loop=0
                ;;
            *)
                ;;
        esac
    done
}

sethostname(){
    clear
    valid=0
    while [[ $valid == 0 ]]; do
        hname=$(gum input --prompt="Name your machine (letters, numbers and dashes): " --char-limit=32 --placeholder="archlinux")
        if [[ "$hname" == "" ]]; then
            hname="archlinux"
        fi
        if [[ "$hname" =~ ^[a-zA-Z0-9-]+$ ]]; then
            valid=1
        else
            clear
            echo "Invalid hostname!"
        fi
    done
}

user(){
    clear
    valid=0
    while [[ $valid == 0 ]]; do
        rootpass=$(gum input --prompt="Enter the root password: " --password)
        if [[ $rootpass == "" ]]; then
            clear
            echo
            echo "This will disable the root account! Are you sure?"
            rootconf=$(gum input --prompt="Enter \"Yes, I understand\" to continue, or anything else to go back: " --placeholder="Yes, I understand")
            if [[ $rootconf == "Yes, I understand" ]]; then
                clear
                valid=1
            else
                clear
            fi
        else
            clear
            rootconf=$(gum input --prompt="Confirm password: " --password)
            if [[ $rootconf == $rootpass ]]; then
                clear
                printf -v rootstar '%*s' "${#rootpass}" ''
                rootstar=${rootstar// /*}
                valid=1
            else
                clear
                echo "Passwords do not match!"
                echo
            fi
        fi
    done
    clear
    valid=0
    while [[ $valid == 0 ]]; do
        uname=$(gum input --prompt="Name your user (single word, lowercase): " --char-limit=32)
        if [[ "$uname" =~ ^[a-z_][a-z0-9_-]*$ ]]; then
            valid=1
        else
            clear
            echo "Invalid username!"
        fi
    done
    clear
    fullname=$(gum input --prompt="Enter your user's full name (can be multiple words): ")
    if [[ $fullname == "" ]]; then
        fullname=$uname
    fi
    clear
    valid=0
    while [[ $valid == 0 ]]; do
        pass=$(gum input --prompt="Enter your user's password: " --password)
        if [[ $pass == "" ]]; then
            clear
            echo "Password cannot be blank!"
            echo
        else
            clear
            passconf=$(gum input --prompt="Confirm password: " --password)
            if [[ $passconf == $pass ]]; then
                clear
                printf -v star '%*s' "${#pass}" ''
                star=${star// /*}
                valid=1
            else
                clear
                echo "Passwords do not match!"
                echo
            fi
        fi
    done
}

bootent(){
    loop=1
    while [[ $loop == 1 ]]; do
        clear
        echo -e '\e[3m'"Show boot menu?"'\e(B\e[m'
        echo -e '\e[3m'"This allows you to select another system (such as Windows) when you start your machine."'\e(B\e[m'
        echo -e '\e[3m'"To detect other boot entries, install limine-entry-tool and run limine-scan."'\e(B\e[m'
        choice=$(gum choose "Yes" "No" --header="")
        case $choice in
            "Yes")
                bootmenu=1
                loop=0
                ;;
            "No")
                bootmenu=0
                loop=0
                ;;
            *)
                ;;
        esac
    done
    loop=1
    while [[ $loop == 1 ]]; do
        clear
        echo -e '\e[3m'"If you don't know what this means, just choose Yes."'\e(B\e[m'
        echo -e '\e[3m'"This machine is currently booted in $bootmode mode."'\e(B\e[m'
        choice=$(gum choose "Yes" "No" --header="Would you like to make your system bootable in both BIOS and UEFI mode?")
        case $choice in
            "Yes")
                if [[ $bootmode == "BIOS" ]]; then
                    uefiboot=1
                else
                    biosboot=1
                fi
                loop=0
                ;;
            "No")
                if [[ $bootmode == "BIOS" ]]; then
                    uefiboot=0
                else
                    biosboot=0
                fi
                loop=0
                ;;
            *)
                ;;
        esac
    done
}

intchk(){
    echo "Checking internet connection..."
    # Attempt to sync databases
    pacman -Syy &>/dev/null
    connect=$?
    if [[ $connect == 0 ]]; then
        echo "Connection test successful."
        quit=0
    else
        loop=1
        while [[ $loop == 1 ]]; do
            clear
            echo -e '\e[3m'"Internet connection not found! Would you like to connect to a wireless network?"'\e(B\e[m'
            echo -e '\e[3m'"If you are definitely connected to the internet, the Arch Linux servers may be down."'\e(B\e[m'
            choice=$(gum choose "List available wireless networks" "Cancel installation" "Attempt to continue anyway" --header="")
            case $choice in
                "List available wireless networks")
                    clear
                    iwlist=1
                    while [[ $iwlist == 1 ]]; do
                        # List available wireless networks
                        iface=$(iw dev | awk '$1=="Interface"{print $2; exit}')
                        if [[ $iface == "" ]]; then
                            echo "No wireless devices found!"
                            quit=1
                            loop=0
                            iwlist=0
                        else
                            iwctl station "$iface" get-networks
                            ssid=$(gum input --prompt="Enter the name of the network you wish to connect to: ")
                            # Connect to the selected network
                            iwctl station "$iface" connect "$ssid"
                            case $? in
                                0)
                                    echo
                                    echo "Connected successfully. Waiting 10 seconds for network configuration to finish..."
                                    echo "If the 'connection not found' error persists, you may attempt to continue anyway."
                                    echo "Only do this if you are sure you have an internet connection!"
                                    sleep 10
                                    iwlist=0
                                    ;;
                                *)
                                    clear
                                    echo
                                    echo "Could not connect to $ssid"
                                    echo "Please check that the network name and password were typed correctly."
                                    echo
                                    ;;
                            esac
                            quit=2
                            loop=0
                        fi
                    done
                    ;;
                "Cancel installation")
                    quit=1
                    loop=0
                    ;;
                "Attempt to continue anyway")
                    quit=0
                    loop=0
                    ;;
                *)
                    ;;
            esac
        done
    fi
}

echolr(){
    coll=$1
    left=$2
    colr=$3
    right=$4
    width=$(($(tput cols)-(${#left}+${#right})))
    blank=$(printf "%${width}s\n")
    echo -e "${coll}${left}\e(B\e[m${blank}${colr}${right}\e(B\e[m"
}

quickins(){
    insmode=$1
    case $insmode in
        "Desktop")
            pkglist="base linux linux-firmware linux-headers filelight flatpak screenfetch fastfetch tree htop btop partitionmanager plymouth dolphin discover packagekit packagekit-qt6 plasma sddm vlc vlc-plugins-all iwd git nano kate ark konsole dialog limine sudo efibootmgr networkmanager network-manager-applet base-devel btrfs-progs dosfstools e2fsprogs xfsprogs f2fs-tools power-profiles-daemon man-db man-pages sl wget bash-completion fwupd fd parallel pipewire-alsa sof-firmware"
            profile="Desktop (Plasma)"
            ;;
        "Gaming")
            pkglist="base linux linux-firmware linux-headers filelight flatpak screenfetch fastfetch tree htop btop partitionmanager plymouth dolphin discover packagekit packagekit-qt6 plasma sddm vlc vlc-plugins-all iwd git nano kate ark konsole dialog limine sudo efibootmgr networkmanager network-manager-applet base-devel btrfs-progs dosfstools e2fsprogs xfsprogs f2fs-tools power-profiles-daemon man-db man-pages sl wget bash-completion fwupd fd parallel pipewire-alsa sof-firmware"
            profile="Desktop (Plasma)"
            ;;
        "Security")
            pkglist="base linux linux-firmware linux-headers filelight flatpak screenfetch fastfetch tree htop btop xfce4 xfce4-goodies xdg-user-dirs gparted plymouth thunar gvfs discover packagekit packagekit-qt6 vlc vlc-plugins-all iwd git nano ark dialog lightdm lightdm-gtk-greeter lightdm-gtk-greeter-settings limine sudo efibootmgr networkmanager network-manager-applet base-devel btrfs-progs dosfstools e2fsprogs xfsprogs f2fs-tools pulseaudio pavucontrol man-db man-pages sl wget bash-completion fwupd fd parallel pipewire-alsa sof-firmware"
            profile="Desktop (Xfce)"
            loop=0
            ;;
        "Lightweight")
            pkglist="base linux linux-firmware linux-headers filelight flatpak screenfetch fastfetch tree htop btop partitionmanager plymouth thunar gvfs discover packagekit packagekit-qt6 lxqt vlc vlc-plugins-all iwd git nano kate ark dialog lightdm lightdm-gtk-greeter lightdm-gtk-greeter-settings limine sudo efibootmgr networkmanager network-manager-applet base-devel btrfs-progs dosfstools e2fsprogs xfsprogs f2fs-tools man-db man-pages sl wget bash-completion fwupd fd parallel pipewire-alsa sof-firmware"
            profile="Desktop (LXQt)"
            loop=0
            ;;
    esac

    clear
    echo "==> Calculating the minimum required disk space..."

    echo " -> Retrieving list of packages..."
    expkglist=$(
        for pkg in $pkglist; do
            if pacman -Sgq "$pkg" >/dev/null 2>&1; then
                pacman -Sgq "$pkg"
            else
                printf '%s\n' "$pkg"
            fi
        done | sort -u | xargs
    )

    echo " -> Calculating total download size..."
    dlsize=$(pacman -Si $expkglist | awk '/Download Size/ {sum += $4 * ($5 == "MiB" ? 1024*1024 : $5 == "KiB" ? 1024 : 1)} END {print int(sum)}')
    echo " -> Calculating total install size..."
    insize=$(pacman -Si $expkglist | awk '/Installed Size/ {sum += $4 * ($5 == "MiB" ? 1024*1024 : $5 == "KiB" ? 1024 : 1)} END {print int(sum)}')
    echo " -> Calculating swap size..."
    ram=$(grep MemTotal /proc/meminfo | awk '{print $2 * 1024}')
    mindisk=$((dlsize+insize+ram+9487198679))
    mingb=$(awk -v num="$mindisk" 'BEGIN { print int((num / (1024^3)) + 0.5) }')

    case $insmode in
        "Desktop")
            kernel="linux-zen"
            browser="Firefox"
            browserpkg="firefox firefox-i18n-uk firefox-ublock-origin"
            getwinfs=1
            getapplefs=0
            getjfs=0
            getudf=0
            getzfs=0
            getsteam=0
            getlutris=0
            getwinboat=0
            getbottles=0
            gettimeshift=1
            getclamav=1
            ;;
        "Gaming")
            kernel="linux-cachyos"
            browser="Firefox"
            browserpkg="firefox firefox-i18n-uk firefox-ublock-origin"
            getwinfs=1
            getapplefs=0
            getjfs=0
            getudf=0
            getzfs=0
            getsteam=1
            getlutris=1
            getwinboat=1
            getbottles=1
            gettimeshift=1
            getclamav=1
            ;;
        "Lightweight")
            kernel="linux"
            browser="Firefox"
            browserpkg="firefox firefox-i18n-uk firefox-ublock-origin"
            getwinfs=0
            getapplefs=0
            getjfs=0
            getudf=0
            getzfs=0
            getsteam=0
            getlutris=0
            getwinboat=0
            getbottles=0
            gettimeshift=0
            getclamav=0
            ;;
        "Security")
            kernel="linux-hardened"
            browser="Mullvad Browser"
            browserpkg="mullvad-browser-bin firefox-ublock-origin"
            getwinfs=1
            getapplefs=1
            getjfs=1
            getudf=1
            getzfs=1
            getsteam=0
            getlutris=0
            getwinboat=0
            getbottles=0
            gettimeshift=1
            getclamav=1
            ;;
    esac

    submenu=1
    while [[ $submenu == 1 ]]; do
        clear
        echo -e '\e[3m'"Select your graphics card driver."'\e(B\e[m'
        echo -e '\e[3m'"For Nvidia, open source drivers are better for more recent cards (GTX 1650 or newer)."'\e(B\e[m'
        echo -e '\e[3m'"If your machine has no graphics card, select your CPU manufacturer."'\e(B\e[m'
        choice=$(gum choose "Intel" "AMD (Radeon)" "Nvidia (Open Source)" "Nvidia (Proprietary)" "No Driver" --header="")
        case $choice in
            "Intel")
                gpudrv=1
                gpupkg="vulkan-intel xf86-video-intel lib32-vulkan-intel"
                gpuconf="Intel"
                submenu=0
                ;;
            "AMD (Radeon)")
                gpudrv=1
                gpupkg="vulkan-radeon xf86-video-amdgpu lib32-vulkan-radeon"
                gpuconf="AMD (Radeon)"
                submenu=0
                ;;
            "Nvidia (Open Source)")
                gpudrv=1
                gpupkg="vulkan-nouveau xf86-video-nouveau lib32-vulkan-nouveau nvidia-utils nvidia-open-dkms lib32-nvidia-utils nvidia-settings"
                gpuconf="Nvidia (Open Source)"
                submenu=0
                ;;
            "Nvidia (Proprietary)")
                gpudrv=1
                gpupkg="vulkan-nouveau xf86-video-nouveau lib32-vulkan-nouveau nvidia-utils nvidia-dkms lib32-nvidia-utils nvidia-settings"
                gpuconf="Nvidia (Proprietary)"
                submenu=0
                ;;
            "No Driver")
                gpudrv=0
                gpupkg=""
                gpuconf="None"
                submenu=0
                ;;
            *)
                ;;
        esac
    done

    loop=1
    clear
    while [[ $loop == 1 ]]; do
        echo "Available disks:"
        echo
        # List available disks
        #lsblk -d -o NAME,SIZE,LABEL
        hwinfo --disk --short
        echo
        echo "Recommended minimum disk space: 64GB for VMs, 128GB for real hardware"
        disk=$(gum input --prompt="The disk to install to is /dev/___: ")

        # Check that disk exists and is writable
        if ! [[ -b /dev/$disk ]]; then
            clear
            echo
            echo "Disk /dev/$disk does not exist!"
            echo
        else
            if ! [[ -w /dev/$disk ]]; then
                clear
                echo
                echo "Disk /dev/$disk is not writable!"
                echo "Check that the disk is not in use!"
                echo
            else
                disksize=$(blockdev --getsize64 /dev/$disk)
                if (( $disksize < $mindisk )); then
                    echo
                    echo -e '\e[31m'"WARNING: This disk is too small for your selected set of packages!"'\e(B\e[m'
                    echo -e '\e[31m'"The minimum required disk size for your set of packages is ${mingb}GB!"
                    echo -e '\e[31m'"It is very likely that you will encounter errors during installation!"
                    echo -e '\e[31m'"Choose another set of packages if you cannot use another disk!"
                fi
                echo
                echo -e '\e[3m'"The contents of disk /dev/$disk will be changed or erased!"'\e(B\e[m'
                echo -e '\e[3m'"Double check that you have selected the correct disk!"'\e(B\e[m'
                choice=$(gum choose "I understand, continue" "Choose another disk" "Cancel the installation (power off)" --header="Are you sure you want to continue?")
                case $choice in
                    "I understand, continue")
                        loop=0
                        ;;
                    "Cancel the installation (power off)")
                        poweroff
                        exit 1
                        ;;
                    *)
                        clear
                        ;;
                esac
            fi
        fi
    done

    rootno=3
    bootno=1
    swapno=2
    formboot=1
    manpart=0

    case $insmode in
        "Desktop")
            rootfs="ext4"
            crypt=0
            ;;
        "Gaming")
            rootfs="xfs"
            crypt=0
            ;;
        "Lightweight")
            rootfs="f2fs"
            crypt=0
            ;;
        "Security")
            rootfs="btrfs"
            crypt=1
            ;;
    esac

    sethostname

    clear
    valid=0
    while [[ $valid == 0 ]]; do
        uname=$(gum input --prompt="Name your user (single word, lowercase): " --char-limit=32)
        if [[ "$uname" =~ ^[a-z_][a-z0-9_-]*$ ]]; then
            valid=1
        else
            clear
            echo "Invalid username!"
        fi
    done
    clear
    fullname=$(gum input --prompt="Enter your user's full name (can be multiple words): ")
    if [[ $fullname == "" ]]; then
        fullname=$uname
    fi
    clear
    valid=0
    while [[ $valid == 0 ]]; do
        pass=$(gum input --prompt="Enter your password: " --password)
        if [[ $pass == "" ]]; then
            clear
            echo "Password cannot be blank!"
            echo
        else
            clear
            passconf=$(gum input --prompt="Confirm password: " --password)
            if [[ $passconf == $pass ]]; then
                clear
                printf -v star '%*s' "${#pass}" ''
                star=${star// /*}
                valid=1
            else
                clear
                echo "Passwords do not match!"
                echo
            fi
        fi
    done
    cryptpass=$pass
    rootpass=$pass
    cryptstar=$star
    rootstar=$star
    bootmenu=0
    biosboot=1
    uefiboot=1
}

clear
setlocale
# Check boot mode
if [[ -d "/sys/firmware/efi" ]]; then
    echo "The system is booted in UEFI mode."
    bootmode="UEFI"
    uefiboot=1
    biosboot=0
else
    echo "The system is booted in BIOS mode."
    bootmode="BIOS"
    uefiboot=0
    biosboot=1
fi
# Check internet connection
quit=0
intchk
if [[ $quit == 1 ]]; then
    exit 2
fi
while [[ $quit == 2 ]]; do
    intchk
    if [[ $quit == 1 ]]; then
        exit 2
    fi
done
# Edit pacman config
sed -i "s/#Color/Color/" /etc/pacman.conf
sed -i "s/ParallelDownloads = 5/ParallelDownloads = 1/" /etc/pacman.conf
sed -i "s/#NoProgressBar/ILoveCandy/" /etc/pacman.conf

clear
choice=$(gum choose "Standard installation" "Quick install (Desktop)" "Quick install (Gaming)" "Quick install (Lightweight)" "Quick install (Security)" --header "Choose an installation option:")
if [[ $? != 0 ]]; then
    exit 1
fi
case $choice in
    "Standard installation")
        # Get options
        pkgs
        diskpart
        sethostname
        user
        bootent
        ;;
    "Quick install (Desktop)")
        quickins Desktop
        ;;
    "Quick install (Gaming)")
        quickins Gaming
        ;;
    "Quick install (Lightweight)")
        quickins Lightweight
        ;;
    "Quick install (Security)")
        quickins Security
        ;;
esac

# Show options and ask for confirmation
menu=1
while [[ $menu == 1 ]]; do
    clear
    echo "Locale:                 $locale"
    echo "Timezone:               $timezone"
    echo "Disk:                   $disk"
    case $manpart in
        0)
            echo "Partitioning:           Automatic (using entire disk)"
            ;;
        1)
            echo "Partitioning:           Manual"
            ;;
    esac
    echo "Filesystem:             $rootfs"
    case $crypt in
        0)
            echo "Disk encryption:        Disabled"
            ;;
        1)
            echo "Disk encryption:        Enabled"
            echo "Encryption password:    $cryptstar"
            ;;
    esac
    echo "Profile:                $profile"
    echo "GPU Driver:             $gpuconf"
    echo "Hostname:               $hname"
    if [[ $rootpass == "" ]]; then
        echo "Root account:           Disabled"
    else
        echo "Root password:          $rootstar"
    fi
    echo "Username:               $uname"
    echo "Full name:              $fullname"
    echo "Password:               $star"
    case $bootmenu in
        0)
            echo "Boot menu:              Hidden"
            ;;
        1)
            echo "Boot menu:              Shown"
            ;;
    esac
    case $uefiboot in
        0)
            echo "Boot mode:              BIOS only"
            ;;
        1)
            case $biosboot in
                0)
                    echo "Boot mode:              UEFI only"
                    ;;
                1)
                    echo "Boot mode:              BIOS and UEFI"
                    ;;
            esac
            ;;
    esac
    echo
    echo "----------------------------------------------------------------"
    echo
    choice=$(gum choose "Begin installation" "Cancel installation (power off)" "Exit to shell" "Change locale" "Change partitioning and encryption" "Change packages and drivers" "Change hostname" "Change username and authentication" "Change boot options" --header="Install with these options?")
    case $choice in
        "Begin installation")
            menu=0
            ;;
        "Cancel installation (power off)")
            poweroff
            ;;
        "Exit to shell")
            exit 1
            ;;
        "Change locale")
            setlocale
            ;;
        "Change partitioning and encryption")
            diskpart
            ;;
        "Change packages and drivers")
            pkgs
            ;;
        "Change hostname")
            sethostname
            ;;
        "Change username and authentication")
            user
            ;;
        "Change boot options")
            bootent
            ;;
        *)
            ;;
    esac
done

# Make child scripts executable and add echolr function
echo "#!/bin/bash" > jdai-efi-2.sh
echo "#!/bin/bash" > jdai-usr.sh
chmod +x jdai-efi-2.sh
chmod +x jdai-usr.sh
cat >> jdai-efi-2.sh << "EOF"
echolr(){
    coll=$1
    left=$2
    colr=$3
    right=$4
    width=$(($(tput cols)-(${#left}+${#right})))
    blank=$(printf "%${width}s\n")
    echo -e "${coll}${left}\e(B\e[m${blank}${colr}${right}\e(B\e[m"
}
EOF
cat >> jdai-usr.sh << "EOF"
echolr(){
    coll=$1
    left=$2
    colr=$3
    right=$4
    width=$(($(tput cols)-(${#left}+${#right})))
    blank=$(printf "%${width}s\n")
    echo -e "${coll}${left}\e(B\e[m${blank}${colr}${right}\e(B\e[m"
}
EOF

# Set timezone
echo "ln -svf /usr/share/zoneinfo/$timezone /etc/localtime &>> $logfile" >> jdai-efi-2.sh
echo "hwclock --systohc &>> $logfile" >> jdai-efi-2.sh
cat >> jdai-efi-2.sh << "EOF"
mkdir -p /tmp
touch /tmp/jdae.log
# Generate locale
echolr "\e[36m" "Generating locale..." "" "In progress"
locale-gen &>> /tmp/jdae.log
tput cuu 1
echolr "\e[36m" "Generating locale..." "\e[32m" "Done"
# Generate initramfs
echolr "\e[36m" "Generating initramfs..." "" "Starting build"
mkinitcpio -vP 2>&1 | while IFS= read -r line; do
EOF
echo "    echo \"\$line\" >> ~/jdae.log" >> jdai-efi-2.sh
echo "    if [[ \"\$line\" == *\"build hook\"* ]]; then" >> jdai-efi-2.sh
echo "        tput cuu 1" >> jdai-efi-2.sh
echo "        echolr \"\e[36m\" \"Generating initramfs...\" \"\" \"\$line\"" >> jdai-efi-2.sh
echo "    fi" >> jdai-efi-2.sh
echo "    if [[ \"\$line\" == *\"==>\"* ]]; then" >> jdai-efi-2.sh
echo "        tput cuu 1" >> jdai-efi-2.sh
echo "        echolr \"\e[36m\" \"Generating initramfs...\" \"\" \"\$line\"" >> jdai-efi-2.sh
echo "    fi" >> jdai-efi-2.sh
cat >> jdai-efi-2.sh << "EOF"
done
tput cuu 1
echolr "\e[36m" "Generating initramfs..." "\e[32m" "Done"
echolr "\e[36m" "Enabling system services..." "" "In progress"
# Enable system services
systemctl enable ip6tables iptables iwd NetworkManager-dispatcher NetworkManager systemd-network-generator systemd-networkd wpa_supplicant &>> /tmp/jdae.log
systemctl enable accounts-daemon &>> /tmp/jdae.log
systemctl enable udisks2 &>> /tmp/jdae.log
systemctl enable upower &>> /tmp/jdae.log
systemctl enable bluetooth &>> /tmp/jdae.log
systemctl enable sddm &>> /tmp/jdae.log
systemctl enable lightdm &>> /tmp/jdae.log
systemctl enable wireplumber &>> /tmp/jdae.log
systemctl enable fwupd-refresh.timer &>> /tmp/jdae.log
tput cuu 1
echolr "\e[36m" "Enabling system services..." "\e[32m" "Done"
echolr "\e[36m" "Setting up bootloader..." "" "In progress"
EOF
# Create boot entry
if [[ $uefiboot == 1 ]]; then
    echo "tput cuu 1" >> jdai-efi-2.sh
    echo "echolr \"\e[36m\" \"Setting up bootloader...\" \"\" \"Creating UEFI boot entry\"" >> jdai-efi-2.sh
    echo "mkdir -pv /boot/EFI/BOOT &>> $logfile" >> jdai-efi-2.sh
    echo "cp -rv /boot/BOOTX64.EFI /boot/EFI/BOOT &>> $logfile" >> jdai-efi-2.sh
    echo "efibootmgr --create --disk /dev/${disk} --part 1 --label \"Arch Linux\" --loader '\\EFI\\BOOT\\BOOTX64.EFI' --unicode &>> $logfile" >> jdai-efi-2.sh
fi
if [[ $biosboot == 1 ]]; then
    echo "tput cuu 1" >> jdai-efi-2.sh
    echo "echolr \"\e[36m\" \"Setting up bootloader...\" \"\" \"Creating BIOS boot entry\"" >> jdai-efi-2.sh
    echo "limine bios-install /dev/$disk &>> $logfile" >> jdai-efi-2.sh
fi
echo "tput cuu 1" >> jdai-efi-2.sh
echo "echolr \"\e[36m\" \"Setting up bootloader...\" \"\e[32m\" \"Done\"" >> jdai-efi-2.sh
# Copy child scripts
echo "cp -v jdai-usr.sh /home/$uname &>> $logfile" >> jdai-efi-2.sh
# Switch to newly created user
echo "cd /home/$uname" >> jdai-efi-2.sh
# Run child script as new user
echo "su $uname -c ./jdai-usr.sh" >> jdai-efi-2.sh
echo "if [[ \$? != 0 ]]; then" >> jdai-efi-2.sh
echo "    exit 1" >> jdai-efi-2.sh
echo "fi" >> jdai-efi-2.sh

cat >> jdai-usr.sh << EOF
# Clone and build yay
yaystatus=0
echolr "\e[36m" "Installing yay..." "" "Synchronising package databases"
sudo pacman -Syy &>> ~/jdae.log
tput cuu 1
echolr "\e[36m" "Installing yay..." "" "Cloning AUR repo"
git clone https://aur.archlinux.org/yay-bin.git &>> ~/jdae.log || {
        yaystatus=1
        tput cuu 1
        echolr "\e[36m" "Installing yay..." "\e[31m" "Failed to clone repo, skipping"
    }
EOF
echo "if [[ \$yaystatus == 0 ]]; then" >> jdai-usr.sh
cat >> jdai-usr.sh << EOF
    cd yay-bin
    tput cuu 1
    echolr "\e[36m" "Installing yay..." "" "Building package"
    makepkg -si --noconfirm &>> ~/jdae.log || {
        yaystatus=1
        tput cuu 1
        echolr "\e[36m" "Installing yay..." "\e[31m" "Failed to build package, skipping"
    }
fi
EOF
echo "if [[ \$yaystatus == 0 ]]; then" >> jdai-usr.sh
cat >> jdai-usr.sh << EOF
    cd ..
    tput cuu 1
    echolr "\e[36m" "Installing yay..." "" "Cleaning up"
    rm -rvf yay-bin &>> ~/jdae.log
    tput cuu 1
    echolr "\e[36m" "Installing yay..." "\e[32m" "Done"
else
    echo -e "\e[33m""WARNING: yay has failed to install!"
    echo -e "\e[33m""This is usually due to a firewall or filter blocking the AUR."
    echo -e "\e[33m""Address to whitelist: aur.archlinux.org"
    echo -e "\e[33m""Any selected extra packages will NOT be installed!"
    echo -e "\e[33m""You can press Ctrl+C to cancel the installation at any time."
fi
# Install chaotic-aur
caurstatus=0
echolr "\e[36m" "Installing chaotic-aur..." "" "Retrieving key"
sudo pacman-key --recv-key 3056513887B78AEB --keyserver keyserver.ubuntu.com &>> ~/jdae.log || {
        caurstatus=1
        tput cuu 1
        echolr "\e[36m" "Installing chaotic-aur..." "\e[31m" "Failed to retrieve key, skipping"
    }
EOF
echo "if [[ \$caurstatus == 0 ]]; then" >> jdai-usr.sh
cat >> jdai-usr.sh << EOF
    tput cuu 1
    echolr "\e[36m" "Installing chaotic-aur..." "" "Signing key"
    sudo pacman-key --lsign-key 3056513887B78AEB &>> ~/jdae.log || {
        caurstatus=1
        tput cuu 1
        echolr "\e[36m" "Installing chaotic-aur..." "\e[31m" "Failed to sign key, skipping"
    }
fi
EOF
echo "if [[ \$caurstatus == 0 ]]; then" >> jdai-usr.sh
cat >> jdai-usr.sh << EOF
    tput cuu 1
    echolr "\e[36m" "Installing chaotic-aur..." "" "Installing keyring"
    sudo pacman -U --noconfirm 'https://cdn-mirror.chaotic.cx/chaotic-aur/chaotic-keyring.pkg.tar.zst' &>> ~/jdae.log || {
        caurstatus=1
        tput cuu 1
        echolr "\e[36m" "Installing chaotic-aur..." "\e[31m" "Failed to install keyring, skipping"
    }
fi
EOF
echo "if [[ \$caurstatus == 0 ]]; then" >> jdai-usr.sh
cat >> jdai-usr.sh << EOF
    tput cuu 1
    echolr "\e[36m" "Installing chaotic-aur..." "" "Installing mirror list"
    sudo pacman -U --noconfirm 'https://cdn-mirror.chaotic.cx/chaotic-aur/chaotic-mirrorlist.pkg.tar.zst' &>> ~/jdae.log || {
        caurstatus=1
        tput cuu 1
        echolr "\e[36m" "Installing chaotic-aur..." "\e[31m" "Failed to install mirror list, skipping"
    }
fi
EOF
echo "if [[ \$caurstatus == 0 ]]; then" >> jdai-usr.sh
cat >> jdai-usr.sh << EOF
    echo "[chaotic-aur]" | sudo tee -a /etc/pacman.conf &>/dev/null
    echo "Include = /etc/pacman.d/chaotic-mirrorlist" | sudo tee -a /etc/pacman.conf &>/dev/null
    tput cuu 1
    echolr "\e[36m" "Installing chaotic-aur..." "" "Synchronising package databases"
    yay -Syy &>> ~/jdae.log
    tput cuu 1
    echolr "\e[36m" "Installing chaotic-aur..." "\e[32m" "Done"
else
    echo -e "\e[33m""WARNING: chaotic-aur has failed to install!"
    echo -e "\e[33m""This is usually due to a firewall or filter blocking the key server."
    echo -e "\e[33m""Addresses to whitelist: keyserver.ubuntu.com and cdn-mirror.chaotic.cx"
    echo -e "\e[33m""Some program installations may fail or take much longer!"
    echo -e "\e[33m""You can press Ctrl+C to cancel the installation at any time."
fi
# Install an alternative kernel if selected
EOF
echo "if [[ $kernel != \"linux\" && \$yaystatus == 0 ]]; then" >> jdai-usr.sh
echo "    echolr \"\e[36m\" \"Installing $kernel kernel...\" \"\" \"In progress\"" >> jdai-usr.sh
echo "    yay -S --noconfirm $kernel $kernel-headers  2>&1 | while IFS= read -r line; do" >> jdai-usr.sh
echo "    echo \"\$line\" >> ~/jdae.log" >> jdai-usr.sh
echo "    if [[ \"\$line\" == *\"downloading...\"* ]]; then" >> jdai-usr.sh
echo "        tput cuu 1" >> jdai-usr.sh
echo "        echolr \"\e[36m\" \"Installing $kernel kernel...\" \"\" \"\$line\"" >> jdai-usr.sh
echo "    fi" >> jdai-usr.sh
echo "    if [[ \"\$line\" == *\"installing\"*\"...\"* ]]; then" >> jdai-usr.sh
echo "        tput cuu 1" >> jdai-usr.sh
echo "        echolr \"\e[36m\" \"Installing $kernel kernel...\" \"\" \"\$line\"" >> jdai-usr.sh
echo "    fi" >> jdai-usr.sh
echo "    if [[ \"\$line\" == *\"(\"*\"/\"*\")\"* ]]; then" >> jdai-usr.sh
echo "        tput cuu 1" >> jdai-usr.sh
echo "        echolr \"\e[36m\" \"Installing $kernel kernel...\" \"\" \"\$line\"" >> jdai-usr.sh
echo "    fi" >> jdai-usr.sh
echo "    if [[ \"$line\" == *\"==>\"* ]]; then" >> jdai-usr.sh
echo "        tput cuu 1" >> jdai-usr.sh
echo "        echolr \"\e[36m\" \"Installing $kernel kernel...\" \"\" \"\$line\"" >> jdai-usr.sh
echo "    fi" >> jdai-usr.sh
echo "    if [[ \"$line\" == *\"::\"* ]]; then" >> jdai-usr.sh
echo "        tput cuu 1" >> jdai-usr.sh
echo "        echolr \"\e[36m\" \"Installing $kernel kernel...\" \"\" \"\$line\"" >> jdai-usr.sh
echo "    fi" >> jdai-usr.sh
echo "    if [[ \"$line\" == *\"checking\"* ]]; then" >> jdai-usr.sh
echo "        tput cuu 1" >> jdai-usr.sh
echo "        echolr \"\e[36m\" \"Installing $kernel kernel...\" \"\" \"\$line\"" >> jdai-usr.sh
echo "    fi" >> jdai-usr.sh
echo "done" >> jdai-usr.sh
echo "    tput cuu 1" >> jdai-usr.sh
echo "    echolr \"\e[36m\" \"Installing $kernel kernel...\" \"\e[32m\" \"Done\"" >> jdai-usr.sh
echo "fi" >> jdai-usr.sh

# Install selected extra packages
extrapkgs=""
extraflat=""
if [[ $browserpkg != "" ]]; then
    extrapkgs="$extrapkgs $browserpkg"
fi
if [[ $getwinfs == 1 ]]; then
    extrapkgs="$extrapkgs exfatprogs ntfs-3g ntfsprogs"
fi
if [[ $getapplefs == 1 ]]; then
    extrapkgs="$extrapkgs hfsprogs apfsprogs"
fi
if [[ $getzfs == 1 ]]; then
    extrapkgs="$extrapkgs zfs-utils"
fi
if [[ $getudf == 1 ]]; then
    extrapkgs="$extrapkgs udftools"
fi
if [[ $getjfs == 1 ]]; then
    extrapkgs="$extrapkgs jfsutils"
fi
if [[ $getsteam == 1 ]]; then
    extrapkgs="$extrapkgs steam gamescope mesa"
fi
if [[ $getlutris == 1 ]]; then
    extrapkgs="$extrapkgs lutris"
fi
if [[ $getwinboat == 1 ]]; then
    extrapkgs="$extrapkgs winboat-bin docker docker-compose"
fi
if [[ $gpudrv == 1 ]]; then
    extrapkgs="$extrapkgs $gpupkg"
fi
if [[ $gettimeshift == 1 ]]; then
    extrapkgs="$extrapkgs timeshift btrfs-assistant btrfsmaintenance"
fi
if [[ $getclamav == 1 ]]; then
    extrapkgs="$extrapkgs clamav clamtk"
fi
if [[ $extrapkgs != "" ]]; then
    echo "echolr \"\e[36m\" \"Installing additional packages...\" \"\" \"Preparing to install\"" >> jdai-usr.sh
    echo "yay -S --needed --noconfirm$extrapkgs 2>&1 | while IFS= read -r line; do" >> jdai-usr.sh
    echo "    echo \"\$line\" >> ~/jdae.log" >> jdai-usr.sh
    echo "    if [[ \"\$line\" == *\"downloading...\"* ]]; then" >> jdai-usr.sh
    echo "        tput cuu 1" >> jdai-usr.sh
    echo "        echolr \"\e[36m\" \"Installing additional packages...\" \"\" \"\$line\"" >> jdai-usr.sh
    echo "    fi" >> jdai-usr.sh
    echo "    if [[ \"\$line\" == *\"installing\"*\"...\"* ]]; then" >> jdai-usr.sh
    echo "        tput cuu 1" >> jdai-usr.sh
    echo "        echolr \"\e[36m\" \"Installing additional packages...\" \"\" \"\$line\"" >> jdai-usr.sh
    echo "    fi" >> jdai-usr.sh
    echo "    if [[ \"\$line\" == *\"(\"*\"/\"*\")\"* ]]; then" >> jdai-usr.sh
    echo "        tput cuu 1" >> jdai-usr.sh
    echo "        echolr \"\e[36m\" \"Installing additional packages...\" \"\" \"\$line\"" >> jdai-usr.sh
    echo "    fi" >> jdai-usr.sh
    echo "    if [[ \"$line\" == *\"==>\"* ]]; then" >> jdai-usr.sh
    echo "        tput cuu 1" >> jdai-usr.sh
    echo "        echolr \"\e[36m\" \"Installing additional packages...\" \"\" \"\$line\"" >> jdai-usr.sh
    echo "    fi" >> jdai-usr.sh
    echo "    if [[ \"$line\" == *\"::\"* ]]; then" >> jdai-usr.sh
    echo "        tput cuu 1" >> jdai-usr.sh
    echo "        echolr \"\e[36m\" \"Installing additional packages...\" \"\" \"\$line\"" >> jdai-usr.sh
    echo "    fi" >> jdai-usr.sh
    echo "    if [[ \"$line\" == *\"checking\"* ]]; then" >> jdai-usr.sh
    echo "        tput cuu 1" >> jdai-usr.sh
    echo "        echolr \"\e[36m\" \"Installing additional packages...\" \"\" \"\$line\"" >> jdai-usr.sh
    echo "    fi" >> jdai-usr.sh
    echo "done" >> jdai-usr.sh
    echo "tput cuu 1" >> jdai-usr.sh
    echo "echolr \"\e[36m\" \"Installing additional packages...\" \"\e[32m\" \"Done\"" >> jdai-usr.sh
fi
if [[ $extrapkgs == *"docker"* ]]; then
    echo "echolr \"\e[36m\" \"Enabling Docker...\" \"\" \"In progress\"" >> jdai-usr.sh
    echo "sudo usermod -aG docker $uname &>> ~/jdae.log" >> jdai-usr.sh
    echo "sudo systemctl enable docker &>> ~/jdae.log" >> jdai-usr.sh
    echo "tput cuu 1" >> jdai-usr.sh
    echo "echolr \"\e[36m\" \"Enabling Docker...\" \"\e[32m\" \"Done\"" >> jdai-usr.sh
fi
if [[ $getclamav == 1 ]]; then
    echo "echolr \"\e[36m\" \"Enabling ClamAV...\" \"\" \"Enabling system services\"" >> jdai-usr.sh
    echo "sudo systemctl enable clamav-clamonacc clamav-daemon clamav-freshclam &>> ~/jdae.log" >> jdai-usr.sh
    echo "tput cuu 1" >> jdai-usr.sh
    echo "echolr \"\e[36m\" \"Enabling ClamAV...\" \"\" \"Updating protection databases\"" >> jdai-usr.sh
    echo "sudo freshclam &>> ~/jdae.log" >> jdai-usr.sh
    echo "tput cuu 1" >> jdai-usr.sh
    echo "echolr \"\e[36m\" \"Enabling ClamAV...\" \"\e[32m\" \"Done\"" >> jdai-usr.sh
fi
# Install Plasma configuration files
if [[ $profile == "Desktop (Plasma)" ]]; then
    cat >> jdai-usr.sh << "EOF"
echolr "\e[36m" "Configuring the desktop environment..." "" "In progress"
git clone https://github.com/JaredDinosaur/plasmaconf &>> ~/jdae.log
cd plasmaconf
mv -v kde_settings.conf .. &>> ~/jdae.log
cp -v ./* ~/.config &>> ~/jdae.log
mv -v ../kde_settings.conf . &>> ~/jdae.log
sudo cp -v kde_settings.conf /etc/sddm.conf.d &>> ~/jdae.log
sudo mv -v /etc/sddm.conf.d /etc/sddm.conf &>> ~/jdae.log
yay -R --noconfirm plasma-bigscreen &>> ~/jdae.log
cd ..
rm -rvf plasmaconf &>> ~/jdae.log
tput cuu 1
echolr "\e[36m" "Configuring the desktop environment..." "\e[32m" "Done"
EOF
fi
# Install Hyprland configuration files
if [[ $profile == "Desktop (Hyprland)" ]]; then
    cat >> jdai-usr.sh << "EOF"
echolr "\e[36m" "Configuring the desktop environment..." "" "In progress"
git clone https://github.com/JaredDinosaur/hyprconf &>> ~/jdae.log
cd hyprconf
mkdir -vp ~/.config/hypr &>> ~/jdae.log
mkdir -vp ~/.config/kitty &>> ~/jdae.log
cp -v hyprland.conf ~/.config/hypr &>> ~/jdae.log
cp -v kitty.conf ~/.config/kitty &>> ~/jdae.log
sudo cp -v config.jsonc /etc/xdg/waybar &>> ~/jdae.log
sudo cp -v style.css /etc/xdg/waybar &>> ~/jdae.log
cd ..
rm -rvf hyprconf &>> ~/jdae.log
tput cuu 1
echolr "\e[36m" "Configuring the desktop environment..." "\e[32m" "Done"
EOF
fi
# Install Xfce configuration files
if [[ $profile == "Desktop (Xfce)" ]]; then
    cat >> jdai-usr.sh << "EOF"
echolr "\e[36m" "Configuring the desktop environment..." "" "In progress"
git clone https://github.com/JaredDinosaur/xfceconf &>> ~/jdae.log
cd xfceconf
mv -v org.kde.discover.notifier.desktop .. &>> ~/jdae.log
mv -v battery-13.rc .. &>> ~/jdae.log
mv -v xfce4-clipman-actions.xml .. &>> ~/jdae.log
mkdir -vp ~/.config/autostart &>> ~/jdae.log
mkdir -vp ~/.config/xfce4/panel &>> ~/jdae.log
mkdir -vp ~/.config/xfce4/xfconf/xfce-perchannel-xml &>> ~/jdae.log
cp -v ./* ~/.config/xfce4/xfconf/xfce-perchannel-xml &>> ~/jdae.log
mv -v ../org.kde.discover.notifier.desktop . &>> ~/jdae.log
mv -v ../battery-13.rc . &>> ~/jdae.log
mv -v ../xfce4-clipman-actions.xml . &>> ~/jdae.log
cp -v org.kde.discover.notifier.desktop ~/.config/autostart &>> ~/jdae.log
cp -v battery-13.rc ~/.config/xfce4/panel &>> ~/jdae.log
cp -v xfce4-clipman-actions.xml ~/.config/xfce4/panel &>> ~/jdae.log
cd ..
rm -rvf xfceconf &>> ~/jdae.log
tput cuu 1
echolr "\e[36m" "Configuring the desktop environment..." "\e[32m" "Done"
EOF
fi

echo "cat ~/jdae.log | sudo tee -a /tmp/jdae.log &>/dev/null" >> jdai-usr.sh

## Scan for other boot entries
#if [[ $bootmenu == 1 ]]; then
#cat >> jdai-usr.sh << "EOF"
#echo
#echo
#echo
#sudo limine-scan
#fi

case $manpart in
    0)
        clear
        echo "Starting installation in 5 seconds..."
        sleep 1
        tput cuu 1
        echo "Starting installation in 4 seconds..."
        sleep 1
        tput cuu 1
        echo "Starting installation in 3 seconds..."
        sleep 1
        tput cuu 1
        echo "Starting installation in 2 seconds..."
        sleep 1
        tput cuu 1
        echo "Starting installation in 1 second..."
        sleep 1
        tput cuu 1
        # Handles different partition names (sda/vda vs nvme/mmcblk)
        if [[ "$disk" == *"d"* ]]; then
            root="${disk}${rootno}"
            boot="${disk}${bootno}"
            swap="${disk}${swapno}"
        else
            root="${disk}p${rootno}"
            boot="${disk}p${bootno}"
            swap="${disk}p${swapno}"
        fi
        # Get system RAM amount
        ram=$(grep MemTotal /proc/meminfo | awk '{print int($2/1024)}')
        ## Wipe partition information from disk
        #wipefs -a /dev/$disk
        #blkdiscard /dev/$disk
        # Partition disk:
        # /boot  | 1GB
        # [SWAP] | Same as RAM
        # /      | rest of disk
        fdisk /dev/$disk <<EOF
o
n
p
1

+1G
y
t
ef
n
p
2

+${ram}M
y
t
2
82
n
p
3


w
EOF
if [[ $? != 0 ]]; then
    exit 1
fi
        ;;
    1)
        menu=1
        while [[ $menu == 1 ]]; do
            echo
            echo "If your boot mode is not UEFI only, your disk must have an MBR partition table."
            echo "The following partitions are required:"
            echo
            echo " Type | Size"
            echo "------|----------------------------"
            echo " Boot | 256MB to 1GB"
            echo " Swap | Ideally the same as your RAM size (optional)"
            echo " Root | 8GB min, 32GB+ recommended"
            echo 
            echo "Press any key to open cfdisk."
            echo "Remember to write your changes before exiting!"
            read -n 1
            # Open TUI partition manager
            cfdisk /dev/$disk
            clear
            loop=1
            while [[ $loop == 1 ]]; do
                rootno=$(gum input --prompt="Which partition number should be used for root? ")
                if [[ "$disk" == *"d"* ]]; then
                    root="${disk}${rootno}"
                else
                    root="${disk}p${rootno}"
                fi
                if ! [[ -e "/dev/$root" ]]; then
                    clear
                    echo
                    echo "Partition /dev/$root does not exist!"
                    echo
                else
                    loop=0
                fi
            done
            clear
            loop=1
            while [[ $loop == 1 ]]; do
                bootno=$(gum input --prompt="Which partition number should be used for boot? (usually 1) ")
                if [[ "$disk" == *"d"* ]]; then
                    boot="${disk}${bootno}"
                else
                    boot="${disk}p${bootno}"
                fi
                if ! [[ -e "/dev/$boot" ]]; then
                    clear
                    echo
                    echo "Partition /dev/$boot does not exist!"
                    echo
                else
                    loop=0
                fi
            done
            clear
            loop=1
            while [[ $loop == 1 ]]; do
                swapno=$(gum input --prompt="Which partition number should be used for swap? (enter 0 to disable swap) ")
                if [[ $swapno != 0 ]]; then
                    if [[ "$disk" == *"d"* ]]; then
                        swap="${disk}${swapno}"
                    else
                        swap="${disk}p${swapno}"
                    fi
                    if ! [[ -e "/dev/$swap" ]]; then
                        clear
                        echo
                        echo "Partition /dev/$swap does not exist!"
                        echo
                    else
                        loop=0
                    fi
                fi
            done
            loop=1
            while [[ $loop == 1 ]]; do
                clear
                choice=$(gum choose "Yes, format it" "No, keep existing data" --header="Format the boot partition? This will remove all data on the partition!")
                case $choice in
                    "Yes, format it")
                        formboot=1
                        loop=0
                        ;;
                    "No, keep existing data")
                        formboot=0
                        loop=0
                        ;;
                    *)
                        ;;
                esac
            done
            loop=1
            while [[ $loop == 1 ]]; do
                clear
                echo "Root partition: /dev/$root"
                echo "Boot partition: /dev/$boot"
                if [[ $swapno != 0 ]]; then
                    echo "Swap partition: /dev/$swap"
                else
                    echo "Swap partition: Disabled"
                fi
                case $formboot in
                    0)
                        echo "Format boot partition: No"
                        ;;
                    1)
                        echo "Format boot partition: Yes"
                        ;;
                esac
                echo
                choice=$(gum choose "Yes, continue" "No, change my options" "Cancel installation" --header="Are you sure these options are correct?")
                case $choice in
                    "Yes, continue")
                        menu=0
                        loop=0
                        ;;
                    "No, change my options")
                        loop=0
                        ;;
                    "Cancel installation")
                        exit 1
                        ;;
                    *)
                        ;;
                esac
            done
        done
        clear
        echo "Starting installation in 5 seconds..."
        sleep 1
        tput cuu 1
        echo "Starting installation in 4 seconds..."
        sleep 1
        tput cuu 1
        echo "Starting installation in 3 seconds..."
        sleep 1
        tput cuu 1
        echo "Starting installation in 2 seconds..."
        sleep 1
        tput cuu 1
        echo "Starting installation in 1 second..."
        sleep 1
        tput cuu 1
        ;;
esac

clear
echo -e '\e[37m'"A log is available at $logfile with full installation details."'\e(B\e[m'

case $crypt in
    0)
        # Format root partition (no encryption)
        echolr "\e[36m" "Formatting disk..." "" "Formatting root partition"
        if [[ $rootfs == "ext4" ]]; then
            # Remove existing fs signatures (prevent "are you sure?" dialog)
            wipefs -a /dev/$root &>> $logfile
            mkfs.$rootfs /dev/$root &>> $logfile
            formrv=$?
        else
            mkfs.$rootfs -f /dev/$root &>> $logfile
            formrv=$?
        fi
        if [[ $formrv != 0 ]]; then
            tput cuu 1
            echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format root partition! Retrying in 5..."
            sleep 1
            tput cuu 1
            echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format root partition! Retrying in 4..."
            sleep 1
            tput cuu 1
            echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format root partition! Retrying in 3..."
            sleep 1
            tput cuu 1
            echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format root partition! Retrying in 2..."
            sleep 1
            tput cuu 1
            echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format root partition! Retrying in 1..."
            sleep 1
            tput cuu 1
            echolr "\e[36m" "Formatting disk..." "" "Formatting root partition (retry 1/2)"
            wipefs -a /dev/$root &>> $logfile
            mkfs.$rootfs /dev/$root &>> $logfile
            if [[ $? != 0 ]]; then
                tput cuu 1
                echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format root partition! Retrying in 10..."
                sleep 1
                tput cuu 1
                echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format root partition! Retrying in 9..."
                sleep 1
                tput cuu 1
                echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format root partition! Retrying in 8..."
                sleep 1
                tput cuu 1
                echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format root partition! Retrying in 7..."
                sleep 1
                tput cuu 1
                echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format root partition! Retrying in 6..."
                sleep 1
                tput cuu 1
                echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format root partition! Retrying in 5..."
                sleep 1
                tput cuu 1
                echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format root partition! Retrying in 4..."
                sleep 1
                tput cuu 1
                echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format root partition! Retrying in 3..."
                sleep 1
                tput cuu 1
                echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format root partition! Retrying in 2..."
                sleep 1
                tput cuu 1
                echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format root partition! Retrying in 1..."
                sleep 1
                tput cuu 1
                echolr "\e[36m" "Formatting disk..." "" "Formatting root partition (retry 2/2)"
                blkdiscard /dev/$root &>> $logfile
                mkfs.$rootfs /dev/$root &>> $logfile
                if [[ $? != 0 ]]; then
                    tput cuu 1
                    echolr "\e[36m" "Formatting disk..." "\e[31m" "Failed to format root partition"
                    exit 1
                fi
            fi
        fi
        # Mount root partition to /mnt
        mount /dev/$root /mnt -v &>> $logfile
        if [[ $? != 0 ]]; then
            tput cuu 1
            echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to mount root partition! Retrying in 5..."
            sleep 1
            tput cuu 1
            echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to mount root partition! Retrying in 4..."
            sleep 1
            tput cuu 1
            echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to mount root partition! Retrying in 3..."
            sleep 1
            tput cuu 1
            echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to mount root partition! Retrying in 2..."
            sleep 1
            tput cuu 1
            echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to mount root partition! Retrying in 1..."
            sleep 1
            mount /dev/$root /mnt -v &>> $logfile
            if [[ $? != 0 ]]; then
                tput cuu 1
                echolr "\e[36m" "Formatting disk..." "\e[31m" "Failed to mount root partition"
                exit 1
            fi
        fi
        ;;
    1)
        # Format and encrypt root partition
        echolr "\e[36m" "Formatting disk..." "" "Setting up LUKS on root partition"
        printf "%s" "$cryptpass" | cryptsetup -v --batch-mode luksFormat /dev/$root - &>> $logfile
        tput cuu 1
        echolr "\e[36m" "Formatting disk..." "" "Mounting LUKS volume"
        printf "%s" "$cryptpass" | cryptsetup -v open /dev/$root root - &>> $logfile
        tput cuu 1
        echolr "\e[36m" "Formatting disk..." "" "Formatting root partition"
        mkfs.$rootfs /dev/mapper/root &>> $logfile
        if [[ $? != 0 ]]; then
            tput cuu 1
            echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format root partition! Retrying in 5..."
            sleep 1
            tput cuu 1
            echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format root partition! Retrying in 4..."
            sleep 1
            tput cuu 1
            echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format root partition! Retrying in 3..."
            sleep 1
            tput cuu 1
            echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format root partition! Retrying in 2..."
            sleep 1
            tput cuu 1
            echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format root partition! Retrying in 1..."
            sleep 1
            tput cuu 1
            echolr "\e[36m" "Formatting disk..." "" "Formatting root partition (retry 1/2)"
            wipefs -a /dev/mapper/root &>> $logfile
            mkfs.$rootfs /dev/mapper/root &>> $logfile
            if [[ $? != 0 ]]; then
                tput cuu 1
                echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format root partition! Retrying in 10..."
                sleep 1
                tput cuu 1
                echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format root partition! Retrying in 9..."
                sleep 1
                tput cuu 1
                echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format root partition! Retrying in 8..."
                sleep 1
                tput cuu 1
                echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format root partition! Retrying in 7..."
                sleep 1
                tput cuu 1
                echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format root partition! Retrying in 6..."
                sleep 1
                tput cuu 1
                echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format root partition! Retrying in 5..."
                sleep 1
                tput cuu 1
                echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format root partition! Retrying in 4..."
                sleep 1
                tput cuu 1
                echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format root partition! Retrying in 3..."
                sleep 1
                tput cuu 1
                echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format root partition! Retrying in 2..."
                sleep 1
                tput cuu 1
                echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format root partition! Retrying in 1..."
                sleep 1
                tput cuu 1
                echolr "\e[36m" "Formatting disk..." "" "Formatting root partition (retry 2/2)"
                blkdiscard /dev/mapper/root &>> $logfile
                mkfs.$rootfs /dev/mapper/root &>> $logfile
                if [[ $? != 0 ]]; then
                    tput cuu 1
                    echolr "\e[36m" "Formatting disk..." "\e[31m" "Failed to format root partition"
                    exit 1
                fi
            fi
        fi
        # Mount root partition to /mnt
        mount /dev/mapper/root /mnt -v &>> $logfile
        if [[ $? != 0 ]]; then
            tput cuu 1
            echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to mount root partition! Retrying in 5..."
            sleep 1
            tput cuu 1
            echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to mount root partition! Retrying in 4..."
            sleep 1
            tput cuu 1
            echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to mount root partition! Retrying in 3..."
            sleep 1
            tput cuu 1
            echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to mount root partition! Retrying in 2..."
            sleep 1
            tput cuu 1
            echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to mount root partition! Retrying in 1..."
            sleep 1
            mount /dev/mapper/root /mnt -v &>> $logfile
            if [[ $? != 0 ]]; then
                tput cuu 1
                echolr "\e[36m" "Formatting disk..." "\e[31m" "Failed to mount root partition"
                exit 1
            fi
        fi
        ;;
esac
if [[ $formboot == 1 ]]; then
    # Format ESP
    tput cuu 1
    echolr "\e[36m" "Formatting disk..." "" "Formatting boot partition"
    mkfs.fat -F32 /dev/$boot -v &>> $logfile
    if [[ $? != 0 ]]; then
        tput cuu 1
        echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format boot partition! Retrying in 5..."
        sleep 1
        tput cuu 1
        echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format boot partition! Retrying in 4..."
        sleep 1
        tput cuu 1
        echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format boot partition! Retrying in 3..."
        sleep 1
        tput cuu 1
        echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format boot partition! Retrying in 2..."
        sleep 1
        tput cuu 1
        echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format boot partition! Retrying in 1..."
        sleep 1
        tput cuu 1
        echolr "\e[36m" "Formatting disk..." "" "Formatting boot partition (retry 1/2)"
        wipefs -a /dev/$boot &>> $logfile
        mkfs.fat -F32 /dev/$boot -v &>> $logfile
        if [[ $? != 0 ]]; then
            tput cuu 1
            echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format boot partition! Retrying in 10..."
            sleep 1
            tput cuu 1
            echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format boot partition! Retrying in 9..."
            sleep 1
            tput cuu 1
            echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format boot partition! Retrying in 8..."
            sleep 1
            tput cuu 1
            echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format boot partition! Retrying in 7..."
            sleep 1
            tput cuu 1
            echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format boot partition! Retrying in 6..."
            sleep 1
            tput cuu 1
            echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format boot partition! Retrying in 5..."
            sleep 1
            tput cuu 1
            echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format boot partition! Retrying in 4..."
            sleep 1
            tput cuu 1
            echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format boot partition! Retrying in 3..."
            sleep 1
            tput cuu 1
            echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format boot partition! Retrying in 2..."
            sleep 1
            tput cuu 1
            echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to format boot partition! Retrying in 1..."
            sleep 1
            tput cuu 1
            echolr "\e[36m" "Formatting disk..." "" "Formatting boot partition (retry 2/2)"
            blkdiscard /dev/$boot &>> $logfile
            mkfs.fat -F32 /dev/$boot -v &>> $logfile
            if [[ $? != 0 ]]; then
                tput cuu 1
                echolr "\e[36m" "Formatting disk..." "\e[31m" "Failed to format boot partition"
                exit 1
            fi
        fi
    fi
fi
# Mount ESP to /mnt/boot
mount --mkdir /dev/$boot /mnt/boot -v &>> $logfile
if [[ $? != 0 ]]; then
    tput cuu 1
    echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to mount boot partition! Retrying in 5..."
    sleep 1
    tput cuu 1
    echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to mount boot partition! Retrying in 4..."
    sleep 1
    tput cuu 1
    echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to mount boot partition! Retrying in 3..."
    sleep 1
    tput cuu 1
    echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to mount boot partition! Retrying in 2..."
    sleep 1
    tput cuu 1
    echolr "\e[36m" "Formatting disk..." "\e[33m" "Failed to mount boot partition! Retrying in 1..."
    sleep 1
    mount --mkdir /dev/$boot /mnt/boot -v &>> $logfile
    if [[ $? != 0 ]]; then
        tput cuu 1
        echolr "\e[36m" "Formatting disk..." "\e[31m" "Failed to mount boot partition"
        exit 1
    fi
fi
if [[ $swapno != 0 ]]; then
    # Format and activate swap partition
    tput cuu 1
    echolr "\e[36m" "Formatting disk..." "" "Formatting swap partition"
    mkswap /dev/$swap --verbose &>> $logfile
    tput cuu 1
    echolr "\e[36m" "Formatting disk..." "" "Activating swap"
    swapon /dev/$swap -v &>> $logfile
fi
tput cuu 1
echolr "\e[36m" "Formatting disk..." "\e[32m" "Done"
# Install packages
echolr "\e[36m" "Installing the base system..." "" "Creating install root"
pacstrap -K /mnt $pkglist 2>&1 | while IFS= read -r line; do
    echo "$line" >> $logfile
    if [[ "$line" == *"downloading..."* ]]; then
        tput cuu 1
        echolr "\e[36m" "Installing the base system..." "" "$line"
    fi
    if [[ "$line" == *"installing"*"..."* ]]; then
        tput cuu 1
        echolr "\e[36m" "Installing the base system..." "" "$line"
    fi
    if [[ "$line" == *"("*"/"*")"* ]]; then
        tput cuu 1
        echolr "\e[36m" "Installing the base system..." "" "$line"
    fi
    if [[ "$line" == *"==>"* ]]; then
        tput cuu 1
        echolr "\e[36m" "Installing the base system..." "" "$line"
    fi
    if [[ "$line" == *"::"* ]]; then
        tput cuu 1
        echolr "\e[36m" "Installing the base system..." "" "$line"
    fi
    if [[ "$line" == *"checking"* ]]; then
        tput cuu 1
        echolr "\e[36m" "Installing the base system..." "" "$line"
    fi
done
if [[ $? != 0 ]]; then
    tput cuu 1
    echolr "\e[36m" "Installing the base system..." "\e[31m" "Failed"
    exit 1
fi
tput cuu 1
echolr "\e[36m" "Installing the base system..." "\e[32m" "Done"
echolr "\e[36m" "Configuring system options..." "" "Configuring regional settings"
# Configure filesystem mount points
genfstab -U /mnt >> /mnt/etc/fstab
# Set language and keyboard layout
echo "${locale}.UTF-8 UTF-8" > /mnt/etc/locale.gen
echo "LANG=${locale}.UTF-8" > /mnt/etc/locale.conf
echo "KEYMAP=${keys}" > /mnt/etc/vconsole.conf
# Set hostname
echo $hname > /mnt/etc/hostname
tput cuu 1
echolr "\e[36m" "Configuring system options..." "" "Configuring boot files"
if [[ $uefiboot == 1 ]]; then
    # Create EFI boot point
    cp -v /mnt/usr/share/limine/BOOTX64.EFI /mnt/boot/ &>> $logfile
fi
if [[ $biosboot == 1 ]]; then
    # Create BIOS boot point
    cp -v /mnt/usr/share/limine/limine-bios.sys /mnt/boot/ &>> $logfile
fi
# Get root partition UUID
uuid=$(blkid -s UUID -o value /dev/$root)
# Enable initramfs hooks
case $crypt in
    0)
        sed -i 's/^HOOKS=.*/HOOKS=(base udev autodetect keyboard keymap consolefont modconf block plymouth filesystems fsck)/' /mnt/etc/mkinitcpio.conf
        ;;
    1)
        sed -i 's/^HOOKS=.*/HOOKS=(base udev autodetect keyboard keymap consolefont modconf block plymouth encrypt filesystems fsck)/' /mnt/etc/mkinitcpio.conf
        ;;
esac
# Configure bootloader
touch /mnt/boot/limine.conf
case $bootmenu in
    0)
        echo "timeout: 0" >> /mnt/boot/limine.conf
        ;;
    1)
        echo "timeout: 10" >> /mnt/boot/limine.conf
        ;;
esac
echo "" >> /mnt/boot/limine.conf
echo "/Arch Linux" >> /mnt/boot/limine.conf
echo "    protocol: linux" >> /mnt/boot/limine.conf
echo "    path: boot():/vmlinuz-${kernel}" >> /mnt/boot/limine.conf
case $crypt in
    0)
        echo "    cmdline: root=UUID=${uuid} zswap.enabled=0 rw rootfstype=${rootfs} quiet splash" >> /mnt/boot/limine.conf
        ;;
    1)
        echo "    cmdline: cryptdevice=UUID=${uuid}:root root=/dev/mapper/root rw rootfstype=${rootfs} quiet splash" >> /mnt/boot/limine.conf
        ;;
esac
echo "    module_path: boot():/initramfs-${kernel}.img" >> /mnt/boot/limine.conf
if [[ $kernel != "linux" ]]; then
    echo "" >> /mnt/boot/limine.conf
    echo "/Arch Linux (fallback kernel)" >> /mnt/boot/limine.conf
    echo "    protocol: linux" >> /mnt/boot/limine.conf
    echo "    path: boot():/vmlinuz-linux" >> /mnt/boot/limine.conf
    case $crypt in
        0)
            echo "    cmdline: root=UUID=${uuid} zswap.enabled=0 rw rootfstype=${rootfs} quiet splash" >> /mnt/boot/limine.conf
            ;;
        1)
            echo "    cmdline: cryptdevice=UUID=${uuid}:root root=/dev/mapper/root rw rootfstype=${rootfs} quiet splash" >> /mnt/boot/limine.conf
            ;;
    esac
    echo "    module_path: boot():/initramfs-linux.img" >> /mnt/boot/limine.conf
fi
touch /mnt/etc/default/limine
echo "ESP_PATH=/boot" >> /mnt/etc/default/limine
tput cuu 1
echolr "\e[36m" "Configuring system options..." "" "Configuring package manager"
# Edit pacman configuration
sed -i "s/#Color/Color/" /mnt/etc/pacman.conf
sed -i "s/ParallelDownloads = 5/ParallelDownloads = 1/" /mnt/etc/pacman.conf
sed -i "s/#NoProgressBar/ILoveCandy/" /mnt/etc/pacman.conf
sed -i '/\[multilib\]/,/Include/ s/^#//' /mnt/etc/pacman.conf
# Edit sudo configuration
sed -i 's/^# \(%wheel ALL=(ALL:ALL) NOPASSWD: ALL\)/\1/' /mnt/etc/sudoers
tput cuu 1
echolr "\e[36m" "Configuring system options..." "" "Configuring user settings"
cp ./* /mnt
if [[ $rootpass == "" ]]; then
    # Disable root account
    arch-chroot /mnt passwd -l root
else
    # Set root password
    arch-chroot /mnt chpasswd <<< "root:$rootpass"
fi
# Add user
arch-chroot /mnt useradd -m -G wheel $uname &>> $logfile
# Set full name
arch-chroot /mnt chfn -f "$fullname" $uname &>> $logfile
# Set password
arch-chroot /mnt chpasswd <<< "$uname:$pass"
tput cuu 1
echolr "\e[36m" "Configuring system options..." "\e[32m" "Done"
# Run child script within chroot
arch-chroot /mnt bash ./jdai-efi-2.sh
if [[ $? != 0 ]]; then
    exit 1
fi

touch /mnt/tmp/jdae.log
cat /mnt/tmp/jdae.log >> $logfile

# Write support document
if [[ -d /mnt/home/${uname}/Desktop ]]; then
    supportdir=/mnt/home/${uname}/Desktop
else
    supportdir=/mnt/home/${uname}
fi
cat >> ${supportdir}/SUPPORT.txt << "EOF"

SUPPORT FOR NEW USERS

This guide is aimed towards the default Plasma desktop environment.
If you are using a different desktop environment or no desktop, some parts of this guide may be inaccurate.

======== Detecting other systems ========
If you have the boot menu set to shown, you may want to add another OS on your machine, like Windows, to it.
To do this, open the terminal (Konsole) and enter the following commands.

yay -S --needed --noconfirm limine-entry-tool
sudo limine-scan

The first command installs the needed software, and the second command looks for other systems and asks which one to add to the boot menu.


======== Installed apps ========

Ark:
Manage file archives, such as .zip files.

ClamTK:
Manage antivirus settings and scan a file or folder for threats.

Discover:
View and manage software, similar to the App Store or Microsoft Store.
Unlike Windows, Discover is the main way to manage apps and updates.
All software available in Discover can be downloaded for free, but may contain paid content.
Discover automatically checks for updates and tells you if any are available.
It's strongly recommended to update your system at least once a week, and to reboot your machine after updating your system.

Dolphin:
View and manage your files, similar to Finder or File Explorer.

Filelight:
See what's taking up space on your device.

Firefox (or another browser):
Browse the internet.
Firefox has uBlock Origin installed by default, which blocks advertisements and trackers.
It is recommended to install the Plasma Integration extension to more easily manage Firefox.

Kate:
An advanced text editor, similar to VS Code.

KDE Connect:
Link your phone or tablet with your PC.

KWrite:
A simple text editor, similar to Notepad.

Spectacle:
Take screenshots or screen recordings.

System Monitor:
View system resources and see what's using them, similar to Task Manager.

System Settings:
Manage your settings.

Timeshift:
Create and manage system backups.
It's recommended to set up automatic backup creation.

VLC Media Player:
View images and videos.


======== Gaming ========
If you're on a laptop, it's recommended to turn off the "Disable while typing" setting for your touchpad.
This can be found in System Settings > Mouse and Touchpad.

The following apps may not be installed by default, and can be installed in Discover.

Bottles:
Manage compatibility tools and run Windows games on Linux.

Heroic Launcher:
Play games from Amazon, Epic Games and GOG (for example, Rocket League).

Minecraft:
Play Minecraft: Java Edition.

Minecraft Bedrock Launcher:
Play Minecraft: Bedrock Edition.

Prism Launcher:
An all-in-one Minecraft: Java Edition launcher.
This is recommended over the regular Minecraft app to manage instances and mods.
It supports downloading or importing mods from Modrinth and CurseForge, and can run any game version.

Sober:
Play Roblox.

Steam:
It's Steam. It probably has most of your games.
Steam can take a few minutes to start when you launch it for the first time. Be patient and wait for the login screen to appear.

======== Extra information ========
The full version of this guide can be found here: https://www.github.com/JaredDinosaur/jdae/blob/main/SUPPORT.md

EOF

# Edit sudo configuration
sed -i 's/^\(%wheel ALL=(ALL:ALL) NOPASSWD: ALL\)/# \1/' /mnt/etc/sudoers
sed -i 's/^# \(%wheel ALL=(ALL:ALL) ALL\)/\1/' /mnt/etc/sudoers

echolr "\e[36m" "Cleaning up..." "" "Removing temporary files"
# Clean up temporary files
rm -v /mnt/home/${uname}/*.sh &>> $logfile
rm -v /mnt/*.sh &>> $logfile
rm -rvf /mnt/home/${uname}/.cache/yay/* &>> $logfile
rm -rvf /mnt/var/cache/pacman/pkg/* &>> $logfile
rm -rvf /mnt/tmp/* &>> $logfile
tput cuu 1
echolr "\e[36m" "Cleaning up..." "\e[32m" "Done"
sleep 1

loop=1
while [[ $loop == 1 ]]; do
    clear
    choice=$(gum choose "Reboot now" "Enter the system (as root)" "Enter the system (as your user)" "Exit to shell" "Clean up and exit" --header="Installation is complete! What would you like to do?")
    case $choice in
        "Reboot now")
            reboot
            loop=0
            ;;
        "Enter the system (as root)")
            arch-chroot /mnt
            reboot
            loop=0
            ;;
        "Enter the system (as your user)")
            arch-chroot /mnt su $uname
            reboot
            loop=0
            ;;
        "Exit to shell")
            clear
            loop=0
            ;;
        "Clean up and exit")
            umount -Rv /mnt
            swapoff -av
            cryptsetup close -v /dev/mapper/root
            clear
            loop=0
            ;;
        *)
            ;;
    esac
done
