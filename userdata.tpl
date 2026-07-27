#! /bin/bash

set -eux

echo "### HARDENING DOCKER"
# AL2 used /etc/sysconfig/docker; AL2023 ECS AMI may use different paths — only patch if present.
if [ -f /etc/sysconfig/docker ]; then
  sed -i "s/1024:4096/65535:65535/g" "/etc/sysconfig/docker"
elif [ -f /etc/docker/daemon.json ]; then
  echo "docker config present at /etc/docker/daemon.json (skip AL2 ulimit sed)"
else
  echo "no AL2-style /etc/sysconfig/docker — skip docker ulimit sed"
fi

echo "### HARDENING EC2 INSTANCE"
# rc.local is not always present/enabled on AL2023
touch /etc/rc.d/rc.local 2>/dev/null || touch /etc/rc.local
chmod +x /etc/rc.d/rc.local 2>/dev/null || chmod +x /etc/rc.local || true
RC_LOCAL=/etc/rc.local
[ -f /etc/rc.d/rc.local ] && RC_LOCAL=/etc/rc.d/rc.local
echo "ulimit -u unlimited" >> "$${RC_LOCAL}"
echo "ulimit -n 1048576" >> "$${RC_LOCAL}"
echo "vm.max_map_count=262144" >> /etc/sysctl.conf
echo "fs.file-max=65536" >> /etc/sysctl.conf
/sbin/sysctl -p /etc/sysctl.conf


echo "### INSTALL PACKAGES"
# AL2023: dnf; yum is often a symlink. Prefer dnf when available.
if command -v dnf >/dev/null 2>&1; then
  dnf update -y
  dnf install -y amazon-efs-utils
else
  yum update -y
  yum install -y amazon-efs-utils
fi
# aws-cli v2 is typically preinstalled on AL2023 ECS AMI — install only if missing
if ! command -v aws >/dev/null 2>&1; then
  if command -v dnf >/dev/null 2>&1; then
    dnf install -y awscli || dnf install -y aws-cli || true
  else
    yum install -y aws-cli || true
  fi
fi


echo "### SETUP EFS"
EFS_DIR=/mnt/efs
EFS_ID=${tf_efs_id}

mkdir -p $${EFS_DIR}
echo "$${EFS_ID}:/ $${EFS_DIR} efs tls,_netdev" >> /etc/fstab

for i in $(seq 1 20); do mount -a -t efs defaults && break || sleep 60; done

echo "### SETUP AGENT"

echo "ECS_CLUSTER=${tf_cluster_name}" >> /etc/ecs/ecs.config
echo "ECS_ENABLE_SPOT_INSTANCE_DRAINING=true" >> /etc/ecs/ecs.config

echo "### EXTRA USERDATA"
${userdata_extra}
