#!/bin/bash
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
apt-get -o Acquire::Retries=3 update
apt-get -o Acquire::Retries=3 install -y docker.io docker-compose-v2 git make python3 python3-boto3
systemctl enable --now docker
if ! snap list amazon-ssm-agent >/dev/null 2>&1; then
    snap install amazon-ssm-agent --classic
fi
snap start --enable amazon-ssm-agent
if [ ! -e /swapfile ]; then
    umask 077
    fallocate -l 4G /swapfile
    chmod 600 /swapfile
    mkswap /swapfile
fi
grep -q '^/swapfile ' /etc/fstab || echo '/swapfile none swap sw 0 0' >> /etc/fstab
swapon --all
install -d -m 0750 -o ubuntu -g ubuntu /opt/iq-product-agents
touch /etc/iq-product-agents-ec2
