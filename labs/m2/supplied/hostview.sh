#!/usr/bin/env bash
# Show a running container the way the Docker host sees it.
# Usage: hostview.sh ns|cgroup <container name>
#   ns      the namespaces the container's main process lives in, one line per namespace with its number
#   cgroup  the cgroup folder of the container on the host, and the limits written there
#
# On Linux the Docker host is your own machine. On macOS and Windows it is a small Linux virtual machine,
# and you cannot open its files directly. So this script starts a short-lived helper container that shares
# the host's process list (--pid=host), its cgroup tree (--cgroupns=host) and its privileges (--privileged),
# and reads the files from there. The helper is removed when it exits.
set -euo pipefail

usage() { echo "Usage: $0 ns|cgroup <container name>" >&2; }

if [[ $# -ne 2 ]]; then usage; exit 2; fi
mode="$1"; name="$2"
case "$mode" in ns|cgroup) ;; *) usage; exit 2 ;; esac
docker version --format '{{.Server.Version}}' >/dev/null 2>&1 || { echo "Docker is not running" >&2; exit 2; }

pid="$(docker inspect -f '{{.State.Pid}}' "$name" 2>/dev/null || true)"
if [[ -z "$pid" || "$pid" == 0 ]]; then
  echo "container '$name' is not running" >&2
  exit 1
fi

helper=(docker run --rm --privileged --pid=host --cgroupns=host alpine:3.22 sh -c)

case "$mode" in
  ns)
    "${helper[@]}" '
      for n in cgroup ipc mnt net pid user uts; do
        printf "%-7s %s\n" "$n" "$(readlink /proc/'"$pid"'/ns/$n)"
      done'
    ;;
  cgroup)
    "${helper[@]}" '
      dir=$(sed -n "s/^0:://p" /proc/'"$pid"'/cgroup)
      echo "cgroup folder: /sys/fs/cgroup$dir"
      for f in memory.max cpu.max pids.max memory.current pids.current; do
        printf "%-15s %s\n" "$f" "$(cat /sys/fs/cgroup$dir/$f)"
      done'
    ;;
esac
