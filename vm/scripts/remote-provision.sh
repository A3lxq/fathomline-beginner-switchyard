#!/usr/bin/env bash
# remote-provision.sh — runs INSIDE the guest (invoked by provision.sh
# over SSH as ctfbuilder, with sudo). Native build: real snmpd +
# openssh-server, no Docker anywhere -- a direct translation of this
# same box's own docker/entrypoint.sh. Idempotent.
#
# Flags are STATIC (same convention as every other box's VM on this
# platform): derived once from a fixed release secret at provisioning
# time, baked into this image -- not per-deployment-secret like the
# Docker build. Reuses the box's own real flags/generate_flags.py
# verbatim (scp'd in by provision.sh), so there's exactly one place
# the HMAC formula lives, not two.
set -euo pipefail

: "${RELEASE_SECRET:?RELEASE_SECRET must be passed in (never hardcode it here -- this script is public)}"
export CTF_SECRET="$RELEASE_SECRET"
SVC_PASSWORD="Fathom-Net2024!"  # fixed/narrative -- discoverable via the SNMP-exposed config backup, same for every team by design (matches the Docker build exactly)

flag() { python3 /tmp/generate_flags.py "$1"; }

echo "[*] Initializing Fathomline Switchyard Management Agent..."

echo "== svc_netops account (the SSH foothold) =="
sudo id -u svc_netops >/dev/null 2>&1 || sudo useradd -m -s /bin/bash svc_netops
echo "svc_netops:${SVC_PASSWORD}" | sudo chpasswd

echo "== snmpd configuration (flags 1-3 substituted in place) =="
sudo mkdir -p /opt/switchyard
sudo tee /etc/snmp/snmpd.conf >/dev/null <<EOF
agentaddress  udp:161

# Weak/guessable community string -- brute-forceable with a small
# wordlist (onesixtyone / snmp-check / hydra's snmp module), not one of
# the trivial defaults ("public"/"private") -- this is the box's own
# "SNMP community-string brute force" front door.
rocommunity fleetops default

sysdescr    Fathomline Shipping -- Switchyard Management Agent (core switch stack). $(flag 1)
syscontact  Fathomline NetOps <netops@fathomline.example> -- $(flag 2)
syslocation Shoreside Switchyard, Rack 4 -- unlisted switches reachable via this agent's own extend scripts, see 'inventory'. $(flag 3)

extend inventory /opt/switchyard/snmp-extend-inventory.sh
extend backup     /opt/switchyard/snmp-extend-backup.sh
EOF

echo "== extend scripts + content (flags 4-5 + the leaked credential) =="
sudo tee /opt/switchyard/snmp-extend-inventory.sh >/dev/null <<'SCRIPT'
#!/bin/sh
cat /opt/switchyard/inventory.txt
SCRIPT
sudo tee /opt/switchyard/snmp-extend-backup.sh >/dev/null <<'SCRIPT'
#!/bin/sh
cat /opt/switchyard/switch_backup.cfg
SCRIPT
sudo chmod +x /opt/switchyard/snmp-extend-inventory.sh /opt/switchyard/snmp-extend-backup.sh

sudo tee /opt/switchyard/inventory.txt >/dev/null <<EOF
Fathomline Shipping -- Switchyard Inventory (via NET-SNMP-EXTEND-MIB)
======================================================================
Reachable switches on this agent's management segment:
  core-sw-01 (this agent)
  core-sw-02
  shore-rack-04-sw

Inventory flag: $(flag 4)

Note to self: config backups for this stack are exposed through the
same extend mechanism -- see the "backup" extend name.
EOF

sudo tee /opt/switchyard/switch_backup.cfg >/dev/null <<EOF
# core-sw-01-backup.cfg -- last known-good config backup
# Backup flag: $(flag 5)
[management]
account = svc_netops
# TODO: rotate before go-live. Nobody ever did.
password = ${SVC_PASSWORD}
notes = Same account, same password, used for interactive SSH login
        on the switchyard management host itself -- against policy.
EOF
sudo chmod +r /opt/switchyard/inventory.txt /opt/switchyard/switch_backup.cfg

echo "== svc_netops' home: SSH foothold (flag 6) + GTFOBins hint (flag 7) =="
HOME_DIR="/home/svc_netops"
flag 6 | sudo tee "$HOME_DIR/user.txt" >/dev/null

sudo tee "$HOME_DIR/notes.txt" >/dev/null <<EOF
To-do:
- Stop reusing the switchyard password everywhere (yeah, right).
- IT gave me passwordless sudo on 'env' ages ago so I can run the
  monitoring scripts with a clean environment without bugging ops
  for root. Never got around to asking for anything narrower.

Flag 7: $(flag 7)
EOF

sudo chown -R svc_netops:svc_netops "$HOME_DIR"
sudo chmod 755 "$HOME_DIR"
sudo chmod 600 "$HOME_DIR/user.txt"
sudo chmod 644 "$HOME_DIR/notes.txt"

echo "== A root-only log, reachable via the 'env' GTFOBins escape (flag 8) =="
sudo mkdir -p /var/log
sudo tee /var/log/switchyard_ops.log >/dev/null <<EOF
[ops] snmpd extend scripts added for monitoring convenience, never reviewed
[ops] svc_netops password unchanged since the agent was first deployed

Flag 8: $(flag 8)
EOF
sudo chown root:root /var/log/switchyard_ops.log
sudo chmod 600 /var/log/switchyard_ops.log

echo "== sudoers: svc_netops may run 'env' as root, no password =="
echo "svc_netops ALL=(ALL) NOPASSWD: /usr/bin/env" | sudo tee /etc/sudoers.d/svc_netops >/dev/null
sudo chmod 440 /etc/sudoers.d/svc_netops

echo "== Post-escalation checkpoint (flag 9) + final root flag (flag 10) =="
sudo mkdir -p /root
sudo tee /root/decommission_notes.txt >/dev/null <<EOF
This switchyard agent was supposed to move to the new monitoring
stack two migrations ago. It never did -- which is probably how you
got this far.

Flag 9: $(flag 9)
EOF
sudo chmod 600 /root/decommission_notes.txt

flag 10 | sudo tee /root/root.txt >/dev/null
sudo chmod 600 /root/root.txt

echo "== Enabling SSH password auth for svc_netops only (everyone else stays key-only) =="
sudo tee /etc/ssh/sshd_config.d/90-svc-netops-password-auth.conf >/dev/null <<'EOF'
Match User svc_netops
    PasswordAuthentication yes
EOF
sudo chmod 644 /etc/ssh/sshd_config.d/90-svc-netops-password-auth.conf
sudo sshd -t

echo "== Restarting services =="
sudo systemctl restart snmpd
sudo systemctl enable snmpd

# Same sshd socket-activation gotcha seen on other boxes' VM builds:
# kill any stray listener before restarting, or roughly half of new
# connections can be served by a stale process running an old sshd_config.
sudo pkill -9 -f 'sshd: /usr/sbin/sshd -D \[listener\]' 2>/dev/null || true
sleep 1
sudo systemctl restart ssh
sudo systemctl enable ssh

echo "Done."
