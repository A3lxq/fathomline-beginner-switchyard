#!/bin/bash
set -e

: "${CTF_SECRET:?CTF_SECRET must be set}"
export CTF_SECRET

flag() { python3 /opt/generate_flags.py "$1"; }

SVC_PASSWORD="Fathom-Net2024!"  # fixed/narrative -- discoverable via the SNMP-exposed config backup, same for every team by design

echo "[*] Initializing Fathomline Switchyard Management Agent..."

# --- Linux account (also the SSH foothold) -------------------------------
if ! id svc_netops &>/dev/null; then
    useradd -m -s /bin/bash svc_netops
fi
echo "svc_netops:${SVC_PASSWORD}" | chpasswd

mkdir -p /run/sshd

# --- snmpd.conf: flags 1-3 substituted in place --------------------------
sed -i "s/FLAG1_PLACEHOLDER/$(flag 1)/" /etc/snmp/snmpd.conf
sed -i "s/FLAG2_PLACEHOLDER/$(flag 2)/" /etc/snmp/snmpd.conf
sed -i "s/FLAG3_PLACEHOLDER/$(flag 3)/" /etc/snmp/snmpd.conf

# --- extend-script content: flags 4-5 + the leaked credential ------------
sed "s/FLAG4_PLACEHOLDER/$(flag 4)/" /opt/switchyard/inventory.txt.template > /opt/switchyard/inventory.txt
sed -e "s/FLAG5_PLACEHOLDER/$(flag 5)/" -e "s/FATHOM_NETOPS_PASSWORD_PLACEHOLDER/${SVC_PASSWORD}/" \
    /opt/switchyard/switch_backup.cfg.template > /opt/switchyard/switch_backup.cfg
chmod +r /opt/switchyard/inventory.txt /opt/switchyard/switch_backup.cfg

# --- svc_netops' home: SSH foothold (flag 6) + GTFOBins hint (flag 7) ----
HOME_DIR="/home/svc_netops"
echo "$(flag 6)" > "$HOME_DIR/user.txt"

cat << EOF > "$HOME_DIR/notes.txt"
To-do:
- Stop reusing the switchyard password everywhere (yeah, right).
- IT gave me passwordless sudo on 'env' ages ago so I can run the
  monitoring scripts with a clean environment without bugging ops
  for root. Never got around to asking for anything narrower.

Flag 7: $(flag 7)
EOF
chown -R svc_netops:svc_netops "$HOME_DIR"
chmod 600 "$HOME_DIR/user.txt"
chmod 644 "$HOME_DIR/notes.txt"

# --- A root-only log, reachable via the 'env' GTFOBins escape (flag 8) --
mkdir -p /var/log
cat << EOF > /var/log/switchyard_ops.log
[ops] snmpd extend scripts added for monitoring convenience, never reviewed
[ops] svc_netops password unchanged since the agent was first deployed

Flag 8: $(flag 8)
EOF
chown root:root /var/log/switchyard_ops.log
chmod 600 /var/log/switchyard_ops.log

# --- sudoers: svc_netops may run 'env' as root, no password --------------
cat << 'EOF' > /etc/sudoers.d/svc_netops
svc_netops ALL=(ALL) NOPASSWD: /usr/bin/env
EOF
chmod 440 /etc/sudoers.d/svc_netops

# --- Post-escalation checkpoint (flag 9) + final root flag (flag 10) ----
mkdir -p /root
cat << EOF > /root/decommission_notes.txt
This switchyard agent was supposed to move to the new monitoring
stack two migrations ago. It never did -- which is probably how you
got this far.

Flag 9: $(flag 9)
EOF
chmod 600 /root/decommission_notes.txt

echo "$(flag 10)" > /root/root.txt
chmod 600 /root/root.txt

ssh-keygen -A

snmpd -Lsd -f &
exec /usr/sbin/sshd -D -e
