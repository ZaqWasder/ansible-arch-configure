# Установка и настройка Arch Linux

## Установка

Загрузиться с Arch ISO в режиме UEFI (Secure Boot выключен), подключить сеть и клонировать репозиторий:

```bash
git clone -b archinstall-refactor https://github.com/ZaqWasder/ansible-arch-configure.git
cd ansible-arch-configure
```

Проверить `machine.conf` и `install/.env`. Убедиться, что `/mnt` свободен. От root в Live-среде:

```bash
lsblk -d -o PATH,SIZE,MODEL,SERIAL
./install/arch-install.sh /dev/nvme0n1  # подставить нужный диск
```

**Выбранный диск будет полностью стёрт.** После установки загрузиться без ISO и войти созданным пользователем. Для Wi-Fi: `nmcli --ask device wifi connect '<SSID>'`.

## Настройка

После загрузки снова клонировать репозиторий или перенести его из Live-среды. Проверить `machine.conf`. Запускать из каталога репозитория **без `sudo`**:

```bash
make                                  # список шагов
make 08_packages                      # один шаг
make all                              # всё по порядку
```

Шаги `14_gpg` и `15_ssh_import` запрашивают пароль Vault каждый отдельно.

Полный прогон запускать с локальной консоли: он меняет firewall и заменяет `~/.ssh/id_rsa` и `~/.ssh/id_rsa.pub`. Для входа по SSH отдельно добавить публичный ключ в `~/.ssh/authorized_keys`. После смены `ssh_port` в `machine.conf` выполнить `make 17_ssh_server 22_firewall` с локальной консоли.
