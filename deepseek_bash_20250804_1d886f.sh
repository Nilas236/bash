#!/bin/bash

# Удаляем пользователя moon (если есть)
userdel -r moon 2>/dev/null

# Настраиваем sudo для группы wheel (в Ubuntu обычно 'sudo')
sed -i '/^%sudo/d' /etc/sudoers
echo '%sudo ALL=(ALL) NOPASSWD: ALL' >> /etc/sudoers

# Настройка сети (для Ubuntu с netplan)
DOWN_CONNECTION=$(ip link show | grep 'state DOWN' | awk -F': ' '{print $2}')
if [ -n "$DOWN_CONNECTION" ]; then
    cat > /etc/netplan/01-netcfg.yaml <<EOF
network:
  version: 2
  renderer: networkd
  ethernets:
    $DOWN_CONNECTION:
      dhcp4: yes
EOF
    netplan apply
    sleep 10
fi

# Проверяем активные подключения (2 интерфейса: lo + eth0/enp0s3)
ACTIVE_CONNECTIONS=$(ip link show | grep 'state UP' | wc -l)
if [ "$ACTIVE_CONNECTIONS" -lt 2 ]; then
    clear && echo 'No 2 working network connections' && exit 1
fi

# Смена пароля root и создание пользователя moon
echo 'root:planet3' | chpasswd
adduser moon --gecos "" --disabled-password
echo 'moon:selena' | chpasswd
usermod -aG sudo moon  # В Ubuntu группа 'sudo' вместо 'wheel'

if [ $? -ne 0 ]; then
    clear && echo 'Problems with changing users' && exit 1
fi

# Обновление репозиториев и установка пакетов (для Ubuntu)
apt update && apt install -y \
    iproute2 iputils-ping net-tools sshpass pv nano expect dash bc \
    openssh-server

if [ $? -ne 0 ]; then
    clear && echo 'Problems installing packages' && exit 1
fi

# Настройка SSH (отключаем PAM)
sed -i "s/UsePAM yes/UsePAM no/g" /etc/ssh/sshd_config
systemctl restart sshd

# Копирование labs и скриптов
rm -rf /labs 2>/dev/null
mv /scripts-vm/labs /labs
mv /scripts-vm/scripts/* /usr/bin/

# Права на выполнение
chmod +x /usr/bin/* /labs/**/*.sh

echo "Done! Now log in as 'moon' with password 'selena'."