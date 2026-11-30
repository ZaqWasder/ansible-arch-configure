#!/usr/bin/env bash
set -euo pipefail

if (( $# != 1 )); then
    printf 'Проверьте machine.conf и install/.env. Использование: %s <диск>\n' "$0" >&2
    exit 1
fi

if [[ ! -d /sys/firmware/efi/efivars ]]; then
    printf 'Загрузите Live ISO в режиме UEFI\n' >&2
    exit 1
fi

script_dir=$(dirname -- "${BASH_SOURCE[0]}")
# shellcheck source=install/.env
source "$script_dir/.env"
# shellcheck source=machine.conf
source "$script_dir/../machine.conf"

if [[ -z ${user_name:-} ]]; then
    printf 'Укажите user_name в machine.conf\n' >&2
    exit 1
fi

disk="$1"
swap_mib=$(awk '/^MemTotal:/ {print int(($2 + 1023) / 1024)}' /proc/meminfo)
esp_end=$((1 + esp_mib))
root_end=$((esp_end + root_gib * 1024))
swap_end=$((root_end + swap_mib))

printf 'ВНИМАНИЕ: все данные на %s будут уничтожены.\n' "$disk" >&2
read -r -p "Для подтверждения введите $disk: " confirm
if [[ $confirm != "$disk" ]]; then
    printf 'Стирание не подтверждено\n' >&2
    exit 1
fi

parted --script --align optimal "$disk" \
    mklabel gpt \
    mkpart esp fat32 1MiB "${esp_end}MiB" set 1 esp on \
    mkpart root btrfs "${esp_end}MiB" "${root_end}MiB" \
    mkpart swap linux-swap "${root_end}MiB" "${swap_end}MiB" \
    mkpart home ext4 "${swap_end}MiB" 100%
partprobe "$disk"
udevadm settle

parts=$(lsblk -nrpo NAME,TYPE,PARTLABEL "$disk")
esp=$(awk '$2 == "part" && $3 == "esp"  {print $1}' <<< "$parts")
root=$(awk '$2 == "part" && $3 == "root" {print $1}' <<< "$parts")
swap=$(awk '$2 == "part" && $3 == "swap" {print $1}' <<< "$parts")
home=$(awk '$2 == "part" && $3 == "home" {print $1}' <<< "$parts")

mkfs.fat -F 32 "$esp"
mkfs.btrfs -f "$root"
mkswap "$swap"
mkfs.ext4 -F -m 0 "$home"

mount "$root" "$root_mountpoint"
btrfs subvolume create "$root_mountpoint/$root_subvolume"
btrfs subvolume create "$root_mountpoint/$log_subvolume"
umount "$root_mountpoint"
mount -o "subvol=$root_subvolume,compress=$btrfs_compression" "$root" "$root_mountpoint"
mount --mkdir -o "subvol=$log_subvolume,compress=$btrfs_compression" "$root" "$log_mountpoint"
mount --mkdir "$esp" "$efi_mountpoint"
mount --mkdir "$home" "$home_mountpoint"
swapon "$swap"

pacstrap -K "$root_mountpoint" base linux linux-firmware mkinitcpio \
    btrfs-progs dosfstools e2fsprogs grub efibootmgr networkmanager sudo make git
genfstab -U "$root_mountpoint" > "$root_mountpoint/etc/fstab"

stage=$(mktemp -d "$root_mountpoint/root/arch-install.XXXXXX")
install -m 0700 -- "$script_dir/chroot-install.sh" "$stage/"
install -m 0600 -- "$script_dir/.env" "$script_dir/../machine.conf" "$stage/"
arch-chroot "$root_mountpoint" "${stage#"$root_mountpoint"}/chroot-install.sh"
rm -r -- "$stage"

swapoff "$swap"
umount "$home_mountpoint" "$efi_mountpoint" "$log_mountpoint" "$root_mountpoint"
