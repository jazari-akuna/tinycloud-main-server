#!/bin/bash
# Host network tuning. Run once as root; safe to run again (idempotent).
#
# What it does: BBR congestion control with fq pacing, for every outbound TCP connection
# this server makes.
#
# Why: the owner often reaches this server from the other side of the world, over a path
# that loses packets for reasons that have nothing to do with congestion. Cubic, the Linux
# default, reads each lost packet as "the pipe is full" and cuts its window, and with a
# quarter-second round trip it climbs back far too slowly. Measured on 2026-12-03, same
# load, 20 MB over SSH: cubic 52 s, BBR 8.8 s.
#
# Trade-off: BBR is the more assertive of the two when it shares a bottleneck with cubic
# flows, and it keeps sending into a link that really is congested. On this server, whose
# traffic is mostly its owner's, that is the right side of the trade.
#
# To undo: rm /etc/sysctl.d/95-network-tuning.conf /etc/modules-load.d/bbr.conf && sysctl --system
set -eu
[ "$(id -u)" = 0 ] || { echo "run as root" >&2; exit 1; }
modprobe tcp_bbr || true
printf 'tcp_bbr\n' > /etc/modules-load.d/bbr.conf
cat > /etc/sysctl.d/95-network-tuning.conf <<'CONF'
# Congestion control for long, lossy paths. Installed by ops/host-network.sh.
net.core.default_qdisc = fq
net.ipv4.tcp_congestion_control = bbr
CONF
sysctl --system >/dev/null
sysctl net.ipv4.tcp_congestion_control net.core.default_qdisc
