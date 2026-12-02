#!/bin/bash
# =====================================================================
# PC-ADMIN-1325 (Ubuntu) - IP fija y algoritmos SSH para IOS 15
# =====================================================================
sudo hostnamectl set-hostname pc-admin-1325
echo 'network: {config: disabled}' | sudo tee /etc/cloud/cloud.cfg.d/99-disable-network-config.cfg
sudo tee /etc/netplan/50-cloud-init.yaml > /dev/null <<'EOF'
network:
  version: 2
  ethernets:
    ens3:
      addresses: [10.13.25.20/24]
      routes:
        - to: default
          via: 10.13.25.1
EOF
sudo chmod 600 /etc/netplan/50-cloud-init.yaml
sudo netplan apply

# Algoritmos que ofrecen el router y el switch IOS 15
mkdir -p ~/.ssh
cat >> ~/.ssh/config <<'EOF'
Host 10.13.25.*
  KexAlgorithms +diffie-hellman-group14-sha1,diffie-hellman-group-exchange-sha1
  HostKeyAlgorithms +ssh-rsa
  PubkeyAcceptedAlgorithms +ssh-rsa
  Ciphers +aes128-cbc,aes256-cbc
EOF
chmod 600 ~/.ssh/config

ping -c 4 10.13.25.1
ping -c 4 10.13.25.2
ping -c 4 10.13.25.10
