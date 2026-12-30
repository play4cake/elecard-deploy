#!/usr/bin/env bash
# EN: generate.sh with a stand-in probe folder: all three kinds of deploy files, a kept monitor.cfg, --dry-run.
#   Nothing is installed and nothing is started.
# RU: generate.sh с подставной папкой пробы: все три вида файлов развёртывания, сохранённый monitor.cfg, --dry-run.
#   Ничего не устанавливается и не запускается.
set -euo pipefail
cd "$(dirname "$0")/.."
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }
mkdir "$t/lin64" "$t/units" "$t/quadlet"
printf '#!/bin/sh\n' > "$t/lin64/streamMonitor"; chmod +x "$t/lin64/streamMonitor"
echo "stand-in key" > "$t/key"

before=$(find "$t" | sort)
for kind in systemd docker podman; do
  ./generate.sh "$kind" --probe-dir "$t/lin64" --authkey "$t/key" --dry-run >/dev/null 2>&1 || fail "$kind --dry-run"
done
[ "$(find "$t" | sort)" = "$before" ] || fail "--dry-run wrote something"

./generate.sh systemd --probe-dir "$t/lin64" --authkey "$t/key" --description "first" --unit-dir "$t/units" >/dev/null
[ -s "$t/units/boro-probe.service" ] || fail "no systemd unit"
[ "$(stat -c %a "$t/lin64/authkey.pub")" = 600 ] || fail "authkey.pub is readable by others"
grep -q first "$t/lin64/monitor.cfg" || fail "no description in monitor.cfg"
sum=$(sha256sum "$t/lin64/monitor.cfg")

./generate.sh docker --probe-dir "$t/lin64" --description "second" --out "$t/docker" >/dev/null 2>&1
[ -s "$t/docker/compose.yaml" ] && [ -s "$t/docker/Dockerfile" ] || fail "no Docker files"
./generate.sh podman --probe-dir "$t/lin64" --quadlet-dir "$t/quadlet" >/dev/null 2>&1
[ -s "$t/quadlet/boro-probe.container" ] || fail "no Quadlet file"
[ "$(sha256sum "$t/lin64/monitor.cfg")" = "$sum" ] || fail "monitor.cfg was overwritten"
if ./generate.sh systemd --probe-dir "$t/nothing" --unit-dir "$t/units" >/dev/null 2>&1; then fail "a missing probe folder is accepted"; fi
if command -v docker >/dev/null && docker compose version >/dev/null 2>&1; then
  docker compose -f "$t/docker/compose.yaml" config -q || fail "compose.yaml"
fi
echo "generate.sh: all tests passed"
