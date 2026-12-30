#!/usr/bin/env bash
# EN: Elecard Boro probe: deploy file generator.
#
#     ./generate.sh systemd --probe-dir /opt/boro/lin64 [options]
#     ./generate.sh docker  --probe-dir /opt/boro/lin64 [options]
#     ./generate.sh podman  --probe-dir /opt/boro/lin64 [options]
#
#   Nothing here is tied to a specific server or project. You pass your own values,
#   the script writes the files. --dry-run prints them and changes nothing.
# RU: Проба Elecard Boro: генератор файлов развёртывания.
#
#     ./generate.sh systemd --probe-dir /opt/boro/lin64 [параметры]
#     ./generate.sh docker  --probe-dir /opt/boro/lin64 [параметры]
#     ./generate.sh podman  --probe-dir /opt/boro/lin64 [параметры]
#
#   Здесь нет привязки к конкретному серверу или проекту. Вы передаёте свои значения,
#   скрипт записывает файлы. --dry-run выводит их на экран и ничего не меняет.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

usage() {
  cat <<'EOF'
Usage: ./generate.sh <systemd|docker|podman> --probe-dir DIR [options]

Required:
  --probe-dir DIR        unpacked lin64 folder from your probe archive (absolute path)

Common options:
  --name NAME            service / container name (default: boro-probe)
  --authkey FILE         copy this authkey.pub into the probe folder (mode 600)
  --description TEXT     probe name on the dashboard (AppDescription), written to monitor.cfg
  --server URL           Boro API server (default: https://api.boro.elecard.com)
  --proxy URL            HTTP proxy for the probe, for example http://proxy.example:3128
  --allow-pcap-download  let the dashboard download Pcap records (off by default)
  --force-config         overwrite an existing monitor.cfg (it holds your tasks!)
  --dry-run              print what would be written, change nothing
  -h, --help             this help

systemd:
  --unit-dir DIR         where to put the unit (default: /etc/systemd/system)
  --restart-sec SEC      pause before a restart (default: 120)

docker:
  --out DIR              where to put compose.yaml + Dockerfile (default: ./deploy/<name>)

podman:
  --quadlet-dir DIR      where to put the .container file (default: /etc/containers/systemd)
  --image NAME           runtime image tag (default: localhost/boro-probe-runtime:1)

An existing monitor.cfg is kept, because the probe stores its tasks in it. Then
--description, --server, --proxy and --allow-pcap-download are not applied, and
the script says so. --force-config writes a fresh file and drops the tasks.
EOF
}

die()  { echo "error: $*" >&2; exit 1; }
info() { echo ">> $*" >&2; }

# --- arguments · аргументы ---
MODE="${1:-}"; [[ -n "$MODE" ]] || { usage; exit 2; }
case "$MODE" in -h|--help) usage; exit 0 ;; systemd|docker|podman) shift ;; *) usage; exit 2 ;; esac

NAME="boro-probe"; PROBE_DIR=""; AUTHKEY=""; DESCRIPTION=""; SERVER=""; PROXY=""
ALLOW_PCAP=""; FORCE_CONFIG=0; DRY_RUN=0
UNIT_DIR="/etc/systemd/system"; RESTART_SEC=120
OUT=""; QUADLET_DIR="/etc/containers/systemd"; IMAGE="localhost/boro-probe-runtime:1"

need() { [[ $# -ge 2 && -n "$2" ]] || die "$1 needs a value"; }
while [[ $# -gt 0 ]]; do
  case "$1" in
    --name)                need "$@"; NAME="$2"; shift 2 ;;
    --probe-dir)           need "$@"; PROBE_DIR="${2%/}"; shift 2 ;;
    --authkey)             need "$@"; AUTHKEY="$2"; shift 2 ;;
    --description)         need "$@"; DESCRIPTION="$2"; shift 2 ;;
    --server)              need "$@"; SERVER="$2"; shift 2 ;;
    --proxy)               need "$@"; PROXY="$2"; shift 2 ;;
    --allow-pcap-download) ALLOW_PCAP=1; shift ;;
    --force-config)        FORCE_CONFIG=1; shift ;;
    --dry-run)             DRY_RUN=1; shift ;;
    --unit-dir)            need "$@"; UNIT_DIR="$2"; shift 2 ;;
    --restart-sec)         need "$@"; RESTART_SEC="$2"; shift 2 ;;
    --out)                 need "$@"; OUT="$2"; shift 2 ;;
    --quadlet-dir)         need "$@"; QUADLET_DIR="$2"; shift 2 ;;
    --image)               need "$@"; IMAGE="$2"; shift 2 ;;
    -h|--help)             usage; exit 0 ;;
    *) die "unknown option: $1 (see --help)" ;;
  esac
done

# --- checks · проверки ---
[[ -n "$PROBE_DIR" ]] || die "--probe-dir is required"
[[ "$PROBE_DIR" == /* ]] || die "--probe-dir must be an absolute path"
[[ "$NAME" =~ ^[A-Za-z0-9][A-Za-z0-9_.-]*$ ]] || die "--name: letters, digits, '.', '_', '-' only"
[[ "$RESTART_SEC" =~ ^[0-9]+$ ]] || die "--restart-sec must be a number"
if [[ -n "$DESCRIPTION" && "$DESCRIPTION" == *[\"\<\>]* ]]; then
  die "--description must not contain \" < >"
fi
if [[ ! -x "$PROBE_DIR/streamMonitor" ]]; then
  if [[ "$DRY_RUN" == 1 ]]; then
    info "warning: $PROBE_DIR/streamMonitor not found (ok for --dry-run)"
  else
    die "$PROBE_DIR/streamMonitor not found. Unpack the lin64 folder from your probe archive there first."
  fi
fi
if [[ -n "$AUTHKEY" && ! -f "$AUTHKEY" ]]; then die "--authkey: file not found: $AUTHKEY"; fi
[[ -z "$OUT" ]] && OUT="$HERE/deploy/$NAME"

# --- helpers · вспомогательное ---
# EN: put_file <path> <mode>  (content from stdin)
# RU: put_file <путь> <права>  (содержимое из stdin)
put_file() {
  local path="$1" mode="$2" content
  content="$(cat)"
  if [[ "$DRY_RUN" == 1 ]]; then
    printf '\n===== %s (mode %s) =====\n%s\n' "$path" "$mode" "$content"
    return
  fi
  mkdir -p "$(dirname "$path")"
  printf '%s\n' "$content" > "$path"
  chmod "$mode" "$path"
  info "wrote $path"
}

# EN: JSON string escaping for monitor.cfg values
# RU: экранирование строк JSON для значений monitor.cfg
json_str() { local s="${1//\\/\\\\}"; s="${s//\"/\\\"}"; printf '"%s"' "$s"; }

write_config() {
  local cfg="$PROBE_DIR/monitor.cfg" skipped=""
  if [[ -f "$cfg" && "$FORCE_CONFIG" != 1 ]]; then
    info "monitor.cfg: keeping the existing file, the probe stores its tasks in it"
    [[ -n "$DESCRIPTION" ]] && skipped+=" --description"
    [[ -n "$SERVER" ]] && skipped+=" --server"
    [[ -n "$PROXY" ]] && skipped+=" --proxy"
    [[ -n "$ALLOW_PCAP" ]] && skipped+=" --allow-pcap-download"
    [[ -n "$skipped" ]] && info "warning: not applied:$skipped. Stop the probe and edit monitor.cfg by hand"
    return 0
  fi
  local desc="${DESCRIPTION:-$(hostname -s 2>/dev/null || echo probe)}"
  local server="${SERVER:-https://api.boro.elecard.com}"
  local pcap=false; [[ -n "$ALLOW_PCAP" ]] && pcap=true
  local proxy_line='//  "proxy": "http://proxy.example:3128", // proxy to reach the Boro server'
  [[ -n "$PROXY" ]] && proxy_line="  \"proxy\": $(json_str "$PROXY"),"
  put_file "$cfg" 644 <<EOF
{"config": {
  "AppDescription": $(json_str "$desc"),
  "server": $(json_str "$server"),
$proxy_line
  "allowDownloadPcapDump": $pcap
}}
EOF
}

copy_authkey() {
  local dst="$PROBE_DIR/authkey.pub"
  if [[ -n "$AUTHKEY" ]]; then
    if [[ "$DRY_RUN" == 1 ]]; then
      info "would copy $AUTHKEY -> $dst (mode 600)"
    else
      install -m 600 "$AUTHKEY" "$dst"
      info "copied authkey.pub (mode 600)"
    fi
  elif [[ ! -f "$dst" ]]; then
    info "warning: $dst is missing. The probe will not connect without it."
  fi
}

# --- systemd unit · юнит systemd ---
gen_systemd() {
  put_file "$UNIT_DIR/$NAME.service" 644 <<EOF
# EN: Generated by elecard-deploy (generate.sh systemd)
# RU: Создано elecard-deploy (generate.sh systemd)
[Unit]
Description=Elecard Boro probe ($NAME)
Documentation=https://boro.elecard.com
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
# EN: Root on purpose: without it the probe loses Ethernet-level metrics
#   (IAT, MLR/DF, TOS/DSCP, TTL, MAC), Pcap recording, sniffer capture
#   and multicast on ports below 1024.
# RU: Root намеренно: без него проба теряет метрики уровня Ethernet
#   (IAT, MLR/DF, TOS/DSCP, TTL, MAC), запись Pcap, захват сниффером
#   и multicast на портах ниже 1024.
User=root
WorkingDirectory=$PROBE_DIR
# EN: SELinux hosts: label the binary so systemd may run it. '-' ignores the error elsewhere.
# RU: Хосты с SELinux: метка на файле, чтобы systemd мог его запустить. '-' пропускает ошибку на остальных.
ExecStartPre=-!/usr/bin/chcon -t bin_t $PROBE_DIR/streamMonitor $PROBE_DIR/webrtc
ExecStart=$PROBE_DIR/streamMonitor
# EN: The probe writes monitor.cfg, .stored.cache and record/ into its own folder.
#   Kept like the vendor unit: no private /tmp.
# RU: Проба пишет monitor.cfg, .stored.cache и record/ в свою папку.
#   Как в юните производителя: без отдельного /tmp.
PrivateTmp=false
Restart=always
RestartSec=${RESTART_SEC}s
# EN: The probe starts worker copies of itself; stop them all together.
# RU: Проба запускает рабочие копии самой себя; останавливаем их все вместе.
KillMode=control-group
TimeoutStopSec=30

[Install]
WantedBy=multi-user.target
EOF
  if [[ "$DRY_RUN" != 1 ]]; then
    cat >&2 <<EOF

Next:
  systemctl daemon-reload
  systemctl enable --now $NAME
  systemctl status $NAME
  journalctl -u $NAME -f
EOF
  fi
}

# --- docker files · файлы docker ---
gen_docker() {
  put_file "$OUT/Dockerfile" 644 < "$HERE/docker/Dockerfile"
  put_file "$OUT/compose.yaml" 644 <<EOF
# EN: Generated by elecard-deploy (generate.sh docker)
#   The image is only a runtime (Debian + CA certificates). The probe itself stays
#   in your folder on the host, so updates work the same way as without Docker.
# RU: Создано elecard-deploy (generate.sh docker)
#   Образ это только среда запуска (Debian + сертификаты CA). Сама проба остаётся
#   в вашей папке на хосте, поэтому обновляется так же, как без Docker.
services:
  $NAME:
    build: .
    image: boro-probe-runtime:1
    container_name: $NAME
    restart: unless-stopped
    # EN: Host network: the probe needs to see multicast (udp://, rtp://) on your real
    #   interfaces, and its workers talk over abstract unix sockets.
    # RU: Сеть хоста: пробе нужно видеть multicast (udp://, rtp://) на настоящих
    #   интерфейсах, а её рабочие процессы общаются через абстрактные сокеты unix.
    network_mode: host
    # EN: Raw sockets for Ethernet-level metrics, Pcap and sniffer capture.
    # RU: Сырые сокеты для метрик уровня Ethernet, Pcap и захвата сниффером.
    cap_add:
      - NET_RAW
      - NET_ADMIN
    volumes:
      # EN: read-write: the probe keeps monitor.cfg, .stored.cache and record/ here
      # RU: чтение и запись: проба хранит здесь monitor.cfg, .stored.cache и record/
      - $PROBE_DIR:/opt/boro/lin64
    working_dir: /opt/boro/lin64
    command: ["/opt/boro/lin64/streamMonitor"]
    init: true
    stop_grace_period: 30s
    healthcheck:
      test: ["CMD", "pgrep", "-x", "streamMonitor"]
      interval: 60s
      timeout: 10s
      start_period: 60s
      retries: 3
    logging:
      driver: json-file
      options:
        max-size: "10m"
        max-file: "3"
EOF
  if [[ "$DRY_RUN" != 1 ]]; then
    cat >&2 <<EOF

Next:
  cd $OUT
  docker compose up -d --build
  docker compose ps
  docker compose logs -f
EOF
  fi
}

# --- podman unit · юнит podman ---
gen_podman() {
  put_file "$QUADLET_DIR/$NAME.container" 644 <<EOF
# EN: Generated by elecard-deploy (generate.sh podman)
#   Quadlet unit: systemd turns this file into $NAME.service.
# RU: Создано elecard-deploy (generate.sh podman)
#   Юнит Quadlet: systemd превращает этот файл в $NAME.service.
[Unit]
Description=Elecard Boro probe ($NAME, Podman)
Documentation=https://boro.elecard.com
After=network-online.target
Wants=network-online.target

[Container]
ContainerName=$NAME
Image=$IMAGE
# EN: Host network: multicast on your real interfaces + abstract unix sockets of the workers.
# RU: Сеть хоста: multicast на настоящих интерфейсах + абстрактные сокеты unix рабочих процессов.
Network=host
AddCapability=NET_RAW NET_ADMIN
# EN: read-write: the probe keeps monitor.cfg, .stored.cache and record/ here.
#   :Z relabels the folder for SELinux (needed on Fedora/RHEL family).
# RU: чтение и запись: проба хранит здесь monitor.cfg, .stored.cache и record/.
#   :Z меняет метку папки для SELinux (нужно в семействе Fedora/RHEL).
Volume=$PROBE_DIR:/opt/boro/lin64:Z
WorkingDir=/opt/boro/lin64
Exec=/opt/boro/lin64/streamMonitor
RunInit=true
HealthCmd=pgrep -x streamMonitor
HealthInterval=60s
HealthTimeout=10s
HealthStartPeriod=60s
HealthRetries=3
LogDriver=journald

[Service]
Restart=always
RestartSec=${RESTART_SEC}s
TimeoutStopSec=30

[Install]
WantedBy=multi-user.target default.target
EOF
  if [[ "$DRY_RUN" != 1 ]]; then
    cat >&2 <<EOF

Next:
  podman build -t $IMAGE $HERE/docker
  systemctl daemon-reload
  systemctl start $NAME
  systemctl status $NAME
  journalctl -u $NAME -f
EOF
  fi
}

# --- run · запуск ---
[[ "$DRY_RUN" == 1 ]] && info "dry run: nothing is written"
copy_authkey
write_config
case "$MODE" in
  systemd) gen_systemd ;;
  docker)  gen_docker ;;
  podman)  gen_podman ;;
esac
