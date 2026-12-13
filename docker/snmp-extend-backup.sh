#!/bin/sh
# Queried over SNMP via NET-SNMP-EXTEND-MIB (extend "backup" in
# snmpd.conf). Dumps a real config-backup file nobody scoped SNMP
# read-access away from -- the credential leak for this box.
cat /opt/switchyard/switch_backup.cfg
