#!/usr/bin/env bash
set -euo pipefail

# Вызывается из arch-install.sh внутри целевой системы.
script_dir=$(dirname -- "${BASH_SOURCE[0]}")
# shellcheck source=install/.env
source "$script_dir/.env"
# shellcheck source=machine.conf
source "$script_dir/machine.conf"

ln -sf "/usr/share/zoneinfo/$timezone" /etc/localtime
hwclock --systohc
locale_pattern=${locale//./\\.}
sed -i "s/^#\(${locale_pattern}[[:space:]]\)/\1/" /etc/locale.gen
locale-gen
printf 'LANG=%s\n' "$locale" > /etc/locale.conf
printf 'KEYMAP=%s\n' "$keymap" > /etc/vconsole.conf
printf '%s\n' "$hostname" > /etc/hostname

grub-install --target=x86_64-efi --efi-directory="$efi_directory" --bootloader-id="$bootloader_id"
grub-mkconfig -o /boot/grub/grub.cfg
systemctl enable NetworkManager

useradd -m -G wheel -s "$user_shell" -- "$user_name"
passwd -- "$user_name" </dev/tty
printf '%%wheel ALL=(ALL:ALL) ALL\n' > /etc/sudoers.d/10-wheel
chmod 0440 /etc/sudoers.d/10-wheel
visudo -c
passwd -l root
