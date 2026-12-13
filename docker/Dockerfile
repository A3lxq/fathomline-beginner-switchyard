FROM debian:12-slim

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
        snmpd \
        snmp \
        openssh-server \
        sudo \
        python3 \
        coreutils \
    && rm -rf /var/lib/apt/lists/*

RUN mkdir -p /opt/switchyard

COPY docker/snmpd.conf /etc/snmp/snmpd.conf
COPY docker/switch_backup.cfg.template /opt/switchyard/switch_backup.cfg.template
COPY docker/inventory.txt.template /opt/switchyard/inventory.txt.template
COPY docker/snmp-extend-inventory.sh /opt/switchyard/snmp-extend-inventory.sh
COPY docker/snmp-extend-backup.sh /opt/switchyard/snmp-extend-backup.sh
COPY docker/generate_flags.py /opt/generate_flags.py
COPY docker/entrypoint.sh /opt/entrypoint.sh
RUN chmod +x /opt/entrypoint.sh /opt/switchyard/snmp-extend-inventory.sh /opt/switchyard/snmp-extend-backup.sh

EXPOSE 161/udp 22

ENTRYPOINT ["/opt/entrypoint.sh"]
