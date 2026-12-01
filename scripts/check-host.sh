#!/usr/bin/env bash
# Conservative local hardware screening; not an official node health check.
set -u
fail=0
check() { if [ "$1" = 1 ]; then printf 'PASS %s\n' "$2"; else printf 'CHECK %s\n' "$2"; fail=1; fi; }
arch=$(uname -m)
if [ "$arch" = x86_64 ]; then check 1 "AMD64"; else check 0 "Architecture: $arch"; fi
if [ ! -r /proc/meminfo ]; then printf 'Linux host required\n'; exit 2; fi
cpu=$(getconf _NPROCESSORS_ONLN)
mem=$(awk '/^MemTotal:/ {print $2}' /proc/meminfo)
swap=$(awk '/^SwapTotal:/ {print $2}' /proc/meminfo)
target=${1:-.}
if [ ! -d "$target" ]; then printf 'Data directory does not exist\n'; exit 2; fi
disk=$(df -Pk -- "$target" | awk 'NR==2 {print $4}')
printf 'Host architecture: %s\nLogical CPUs: %s\nRAM KiB: %s\nSwap KiB: %s\nAvailable filesystem KiB: %s\n' "$arch" "$cpu" "$mem" "$swap" "$disk"
if [ "$cpu" -ge 16 ]; then check 1 "16 logical CPUs"; else check 0 "16 logical CPUs preferred"; fi
if [ "$mem" -ge 15728640 ]; then check 1 "Approximately 16 GiB RAM (allows OS reservation)"; else check 0 "Approximately 16 GiB RAM required"; fi
if [ "$disk" -ge 134217728 ]; then check 1 "128 GiB available storage"; else check 0 "128 GiB available storage"; fi
if [ "$swap" -ge 134217728 ]; then check 1 "128 GiB swap"; else check 0 "128 GiB swap planning required; additional disk may be necessary"; fi
for cmd in docker python3 curl; do
  if command -v "$cmd" >/dev/null 2>&1; then check 1 "$cmd available"; else check 0 "$cmd missing"; fi
done
printf 'Manual checks: actual CPU topology, SSD type, network bandwidth, RPC HTTP/WS, inference coverage, Clarke release and stake eligibility.\n'
exit "$fail"
