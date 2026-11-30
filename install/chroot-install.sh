#!/usr/bin/env bash
set -euo pipefail

# Вызывается из arch-install.sh внутри целевой системы.
script_dir=$(dirname -- "${BASH_SOURCE[0]}")
# shellcheck source=install/.env
source "$script_dir/.env"
# shellcheck source=machine.conf
source "$script_dir/machine.conf"

ln -sf "/usr/share/zoneinfo/$TIMEZONE" /etc/localtime
hwclock --systohc
locale_pattern=${LOCALE//./\\.}
sed -i "s/^#\(${locale_pattern}[[:space:]]\)/\1/" /etc/locale.gen
locale-gen
printf 'LANG=%s\n' "$LOCALE" > /etc/locale.conf
printf 'KEYMAP=%s\n' "$KEYMAP" > /etc/vconsole.conf
printf '%s\n' "$HOSTNAME" > /etc/hostname

grub-install --target=x86_64-efi --efi-directory="$EFI_DIRECTORY" --bootloader-id="$BOOTLOADER_ID"
grub-mkconfig -o /boot/grub/grub.cfg
systemctl enable NetworkManager

useradd -m -G wheel -s "$USER_SHELL" -- "$user_name"
passwd -- "$user_name" </dev/tty
printf '%%wheel ALL=(ALL:ALL) ALL\n' > /etc/sudoers.d/10-wheel
chmod 0440 /etc/sudoers.d/10-wheel
visudo -c
passwd -l root
