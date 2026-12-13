#!/bin/sh
# Queried over SNMP via NET-SNMP-EXTEND-MIB (extend "inventory" in
# snmpd.conf). Real file on disk -- flags substituted into it by
# entrypoint.sh/remote-provision.sh before snmpd starts.
cat /opt/switchyard/inventory.txt
