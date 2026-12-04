# Installing and configuring Arch Linux

## Installation

Boot the Arch ISO in UEFI mode with Secure Boot disabled, connect to the network, and clone the repository:

```bash
git clone -b archinstall-refactor https://github.com/ZaqWasder/ansible-arch-configure.git
cd ansible-arch-configure
```

Review `machine.conf` and `install/.env`. Make sure nothing is mounted at `/mnt`. Run the following as root in the live environment:

```bash
lsblk -d -o PATH,SIZE,MODEL,SERIAL
./install/arch-install.sh /dev/nvme0n1  # replace with the target disk
```

**The selected disk will be completely erased.** After installation, boot without the ISO and sign in with the account created during installation. To connect to Wi-Fi, run `nmcli --ask device wifi connect '<SSID>'`.

## Configuration

After booting, clone the repository again or copy it from the live environment. Review `machine.conf`. Run these commands from the repository directory **without `sudo`**:

```bash
make                                  # list available steps
make 08_packages                      # run a single step
make all                              # run all steps in order
```

The `14_gpg` and `15_ssh_import` steps each prompt separately for the Vault password.

Run all steps from the local console: they change the firewall and replace `~/.ssh/id_rsa` and `~/.ssh/id_rsa.pub`. To allow SSH login, add the public key to `~/.ssh/authorized_keys` separately. After changing `ssh_port` in `machine.conf`, run `make 17_ssh_server 22_firewall` from the local console.

## Btrfs maintenance

`make 23_systemd` enables a monthly scrub for `/` and enables `fstrim.timer`. To check the filesystem manually:

```bash
sudo btrfs filesystem usage /  # used and allocated space
sudo btrfs device stats /      # cumulative device error counts
sudo btrfs scrub status /      # last scrub result or current scrub progress
```

If the error counts increase, check your backups, the system journal, and the health of the disk. Snapshots on the same disk are not a substitute for backups. `/home` is a separate ext4 filesystem and is not checked by these commands.

If you run into space allocation issues, you can rebalance only the data block groups that are less than 10% full:

```bash
sudo btrfs balance start -dusage=10 /
```

Do not run `balance` without filters or on a schedule.
