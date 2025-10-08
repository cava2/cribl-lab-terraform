#!/usr/bin/env bash
set -euxo pipefail

# Install EFS utils depending on distro
if command -v dnf >/dev/null; then
  dnf install -y amazon-efs-utils nfs-utils
elif command -v yum >/dev/null; then
  yum install -y amazon-efs-utils nfs-utils
elif command -v apt-get >/dev/null; then
  apt-get update -y && apt-get install -y amazon-efs-utils nfs-common
fi

mkdir -p /opt/cribl-efs
echo "${efs_dns}:/ /opt/cribl-efs efs _netdev,tls 0 0" >> /etc/fstab
mount -a || (echo "EFS mount failed" >&2; exit 1)
