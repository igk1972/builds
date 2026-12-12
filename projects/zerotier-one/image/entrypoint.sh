#!/bin/sh
set -eu

# zerotier-one joins every network that has a networks.d/<nwid>.conf on start.
mkdir -p /var/lib/zerotier-one/networks.d
for nwid in ${ZEROTIER_JOIN_NETWORKS:-}; do
  touch "/var/lib/zerotier-one/networks.d/${nwid}.conf"
done

exec /usr/sbin/zerotier-one "$@"
