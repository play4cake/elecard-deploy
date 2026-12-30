<p align="center"><img src="docs/banner.png" alt="Elecard Boro probe · deploy" width="100%"></p>

<p align="center"><a href="#english">🇬🇧 English</a> · <a href="#russian">🇷🇺 Русский</a></p>

<p align="center">
  <a href="https://github.com/play4cake/elecard-deploy/releases"><img src="https://img.shields.io/github/v/tag/play4cake/elecard-deploy?label=release&amp;style=flat-square&amp;color=7cc4ff&amp;labelColor=231b4a" alt="Release"></a>
  <a href="https://github.com/play4cake/elecard-deploy/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/play4cake/elecard-deploy/ci.yml?branch=main&amp;label=CI&amp;style=flat-square&amp;labelColor=231b4a" alt="CI"></a>
  <a href="LICENSE"><img src="https://img.shields.io/github/license/play4cake/elecard-deploy?style=flat-square&amp;color=a99be0&amp;labelColor=231b4a" alt="License: MIT"></a>
  <img src="docs/badges/systemd.svg" alt="systemd service">
  <img src="docs/badges/docker.svg" alt="Docker Compose">
  <img src="docs/badges/podman.svg" alt="Podman Quadlet">
  <img src="docs/badges/windows.svg" alt="Windows service">
  <img src="docs/badges/dry-run.svg" alt="--dry-run shows the files first">
</p>

<a id="contents"></a>

## 📖 Contents · Содержание

| 🇬🇧 English | 🇷🇺 Русский |
| --- | --- |
| [📡 Elecard Boro probe · deploy kit](#english) | [📡 Elecard Boro probe · набор для запуска](#russian) |
| [✨ What's inside](#en-what-s-inside) | [✨ Что внутри](#ru-what-s-inside) |
| [📥 1. Get the probe](#en-1-get-the-probe) | [📥 1. Скачать пробник](#ru-1-get-the-probe) |
| [🔑 2. `authkey.pub` is a secret](#en-2-authkey-pub-is-a-secret) | [🔑 2. `authkey.pub` это секрет](#ru-2-authkey-pub-is-a-secret) |
| [🧭 3. Pick a way](#en-3-pick-a-way) | [🧭 3. Выбрать способ](#ru-3-pick-a-way) |
| [🧩 4a. systemd](#en-4a-systemd) | [🧩 4а. systemd](#ru-4a-systemd) |
| [🐳 4b. Docker](#en-4b-docker) | [🐳 4б. Docker](#ru-4b-docker) |
| [🦭 4c. Podman](#en-4c-podman) | [🦭 4в. Podman](#ru-4c-podman) |
| [🪟 Windows](#en-windows) | [🪟 Windows](#ru-windows) |
| [⚙️ monitor.cfg](#en-monitor-cfg) | [⚙️ monitor.cfg](#ru-monitor-cfg) |
| [🛡️ Why root](#en-why-root) | [🛡️ Зачем root](#ru-why-root) |
| [🩺 Check that it works](#en-check-that-it-works) | [🩺 Проверить, что работает](#ru-check-that-it-works) |
| [🔥 Firewall](#en-firewall) | [🔥 Брандмауэр](#ru-firewall) |
| [🔄 Update](#en-update) | [🔄 Обновить](#ru-update) |
| [🧹 Remove](#en-remove) | [🧹 Удалить](#ru-remove) |
| [❓ Problems](#en-problems) | [❓ Если что-то не так](#ru-problems) |
| [📄 License](#en-license) | [📄 Лицензия](#ru-license) |

<a id="english"></a>

# 📡 Elecard Boro probe · deploy kit

Ready-made files to run the [Elecard Boro](https://boro.elecard.com) probe on Linux as a **systemd service**, in **Docker** or in **Podman**. There are also two small scripts for a **Windows service**.

Boro is a cloud service that checks the quality of video streams (`udp://`, `rtp://`, `http(s)://`, `file://`). The probe runs on your machine, watches the streams and sends the results to the Boro dashboard.

> This repo has no probe files from Elecard. You download the probe from your own Boro project, and these scripts help you run it.

<p align="center"><img src="docs/how-it-works.png" alt="How the kit works: your probe archive and authkey.pub, generate.sh, four ways to run, the probe on the host, your streams, the Boro server" width="100%"></p>

<a id="en-what-s-inside"></a>
## ✨ What's inside

| Path | What it is |
|---|---|
| `generate.sh` | 🛠️ makes the deploy files from your values (`systemd`, `docker`, `podman`) |
| `docker/Dockerfile` | 🐳 small runtime image: Debian + CA certificates, no vendor files |
| `docker/compose.example.yaml` | example of what the generator writes for Docker |
| `podman/boro-probe.container.example` | example Quadlet file for Podman |
| `systemd/boro-probe.service.example` | example systemd unit |
| `windows/*.bat` | 🪟 install and remove the Windows service |
| `config/*.example` | the shape of `monitor.cfg` and `authkey.pub` |

<a id="en-1-get-the-probe"></a>
## 📥 1. Get the probe

1. Sign up or log in at [boro.elecard.com](https://boro.elecard.com/users/sign_up).
2. Open your project (or click **Add Project**), then click **Get Probe**.
3. Copy the zip to your server and unpack it. You need the `lin64/` folder. For example: `/opt/boro/lin64`.

> 📌 The archive works only with the project you downloaded it from.

<a id="en-2-authkey-pub-is-a-secret"></a>
## 🔑 2. `authkey.pub` is a secret

The name looks like a public key, but it is not one. It is a small JSON file with a token that links the probe to your Boro project:

```json
{
  "project": "YOUR_PROJECT_NAME",
  "url": "https://boro.elecard.com/projects/YOUR_PROJECT_ID",
  "key": "YOUR_PROJECT_AUTH_KEY"
}
```

- 🙈 Never commit it and never post it. This repo's `.gitignore` already skips it.
- 🔒 Keep it readable only by root: `chmod 600 authkey.pub`.
- The file comes inside the archive, next to `streamMonitor`.

<a id="en-3-pick-a-way"></a>
## 🧭 3. Pick a way

| Way | Pick it when |
|---|---|
| 🧩 **systemd** | Plain server, no containers. Simplest, same as the vendor's own setup |
| 🐳 **Docker** | Your server already runs things with Docker Compose |
| 🦭 **Podman** | Fedora / RHEL / Rocky / Alma, or you like Quadlet units |

<p align="center"><img src="docs/ways-to-run.png" alt="systemd, Docker, Podman and Windows side by side: where the file is, how to start, where the log is, how it restarts" width="100%"></p>

All three work the same way inside: the probe stays in your folder on the host, and it runs as root with access to the host network. So updating the probe is always "replace the files and restart".

The generator takes the same options in all modes:

```sh
./generate.sh <systemd|docker|podman> --probe-dir /opt/boro/lin64 [options]
```

| Option | What it does |
|---|---|
| `--probe-dir DIR` | your unpacked `lin64` folder (required) |
| `--name NAME` | service / container name, default `boro-probe` |
| `--authkey FILE` | copies your `authkey.pub` into the probe folder with mode 600 |
| `--description TEXT` | probe name on the dashboard |
| `--server URL` | Boro API server, default `https://api.boro.elecard.com` |
| `--proxy URL` | HTTP proxy, if the probe can't go out directly |
| `--allow-pcap-download` | allow downloading Pcap records from the dashboard |
| `--dry-run` | 👀 only show the files, write nothing |

Run `./generate.sh --help` for the full list.

<details>
<summary>👀 What <code>--dry-run</code> shows</summary>
<p align="center"><img src="docs/terminal-dry-run.png" alt="Terminal: generate.sh podman with dry run prints monitor.cfg and the Quadlet file, nothing is written" width="95%"><br><sub>Shortened: … marks the lines left out</sub></p>
</details>

<a id="en-4a-systemd"></a>
## 🧩 4a. systemd

```sh
sudo ./generate.sh systemd --probe-dir /opt/boro/lin64 \
  --authkey ~/authkey.pub --description "probe-01"
sudo systemctl daemon-reload
sudo systemctl enable --now boro-probe
```

You get `/etc/systemd/system/boro-probe.service`. It restarts the probe if it falls, waits 2 minutes between tries, and on SELinux systems it labels the binary so systemd can start it.

<p align="center"><img src="docs/terminal-systemd.svg" alt="Animated terminal: generate.sh writes the unit, the service starts, a second run keeps monitor.cfg" width="95%"><br><sub>A still frame: <a href="docs/terminal-systemd.png">terminal-systemd.png</a></sub></p>

<a id="en-4b-docker"></a>
## 🐳 4b. Docker

```sh
sudo ./generate.sh docker --probe-dir /opt/boro/lin64 \
  --authkey ~/authkey.pub --description "probe-01"
cd deploy/boro-probe
sudo docker compose up -d --build
```

You get `deploy/boro-probe/compose.yaml` and a `Dockerfile` next to it.

- 🌐 `network_mode: host`, so the probe sees multicast on your real network cards.
- 🧷 `NET_RAW` and `NET_ADMIN` capabilities for Ethernet metrics and Pcap.
- 📂 The probe folder is mounted read-write: the probe saves its tasks in `monitor.cfg`, and also writes `.stored.cache` and `record/` there.
- 🩺 The healthcheck looks for a running `streamMonitor` process.

**Without compose**, one `docker run` with the same settings. `generate.sh docker` still copies `authkey.pub` and writes `monitor.cfg`; the `compose.yaml` it makes is then not needed:

```sh
sudo ./generate.sh docker --probe-dir /opt/boro/lin64 \
  --authkey ~/authkey.pub --description "probe-01"
sudo docker build -t boro-probe-runtime:1 docker/
sudo docker run -d --name boro-probe --restart unless-stopped \
  --network host --cap-add NET_RAW --cap-add NET_ADMIN --init --stop-timeout 30 \
  -v /opt/boro/lin64:/opt/boro/lin64 -w /opt/boro/lin64 \
  --health-cmd 'pgrep -x streamMonitor' --health-interval 60s --health-timeout 10s \
  --health-start-period 60s --health-retries 3 \
  --log-opt max-size=10m --log-opt max-file=3 \
  boro-probe-runtime:1 /opt/boro/lin64/streamMonitor
```

Status: `sudo docker ps` (it shows `healthy`), logs: `sudo docker logs -f boro-probe`. `--restart unless-stopped` starts it again after a reboot.

<a id="en-4c-podman"></a>
## 🦭 4c. Podman

```sh
sudo podman build -t localhost/boro-probe-runtime:1 docker/
sudo ./generate.sh podman --probe-dir /opt/boro/lin64 \
  --authkey ~/authkey.pub --description "probe-01"
sudo systemctl daemon-reload
sudo systemctl start boro-probe
```

You get `/etc/containers/systemd/boro-probe.container`. Quadlet turns it into `boro-probe.service`, and it starts on boot by itself. The folder is mounted with `:Z`, so SELinux is fine with it.

**Without Quadlet**, for a quick try: run `generate.sh docker` as in [4b](#en-4b-docker) to get `authkey.pub` and `monitor.cfg` into the folder, then:

```sh
sudo podman build -t localhost/boro-probe-runtime:1 docker/
sudo podman run -d --name boro-probe --restart always \
  --network host --cap-add NET_RAW --cap-add NET_ADMIN --init --stop-timeout 30 \
  -v /opt/boro/lin64:/opt/boro/lin64:Z -w /opt/boro/lin64 \
  --health-cmd 'pgrep -x streamMonitor' --health-interval 60s --health-timeout 10s \
  --health-start-period 60s --health-retries 3 \
  --log-driver journald \
  localhost/boro-probe-runtime:1 /opt/boro/lin64/streamMonitor
```

`podman run` alone does not start again after a reboot (only with `podman-restart.service` turned on), so for a server use the Quadlet unit above. Logs: `sudo podman logs -f boro-probe`. Remove: `sudo podman rm -f boro-probe`.

<a id="en-windows"></a>
## 🪟 Windows

1. Install [Npcap](https://npcap.com/) first. In the installer turn on **WinPcap API-compatible Mode** and **Support Loopback Traffic**.
2. Copy the `win64/` folder from the archive to its final place. Put `authkey.pub` next to `streamMonitor.exe`.
3. Copy `windows/install-service.bat` and `windows/uninstall-service.bat` into the same folder.
4. Run `install-service.bat` as Administrator. It registers the service (`Boro_service` by default), adds firewall rules and starts it.

Want two probes on one PC? Make a second copy of the folder and give it another name: `install-service.bat Boro_service2`.

If you prefer to do it by hand: `streamMonitor.exe -RBoro_service` installs the service, `streamMonitor.exe -UBoro_service` removes it. There is no space after `-R` and `-U`.

<a id="en-monitor-cfg"></a>
## ⚙️ monitor.cfg

```js
{"config": {
  "AppDescription": "probe-01",
  "server": "https://api.boro.elecard.com",
//  "proxy": "http://proxy.example:3128",
  "allowDownloadPcapDump": false
}}
```

| Key | Meaning |
|---|---|
| `AppDescription` | 🏷️ probe name on the dashboard. Don't use `"`, `<`, `>` |
| `server` | Boro API address. Change it only if you have your own Boro server |
| `proxy` | HTTP proxy. Remove `//` to turn it on |
| `allowDownloadPcapDump` | `true` lets you download Pcap records from the browser. Off by default for safety |

⚠️ After the first start the probe writes its tasks into this file. The generator keeps an existing `monitor.cfg` and still makes the other files. It warns that `--description`, `--server`, `--proxy` and `--allow-pcap-download` were not applied. `--force-config` writes a fresh file and drops the tasks.

**Moving to another way**, for example from systemd to Docker: stop the old probe first (see [Remove](#en-remove)), then run the generator with the same `--probe-dir`. Two probes must not run from one folder.

<a id="en-why-root"></a>
## 🛡️ Why root

Without root the probe still runs, but it loses:

- Ethernet-level metrics: IAT, MLR/DF, TOS/DSCP, TTL, MAC addresses
- recording streams to Pcap
- sniffer capture of mirrored traffic
- multicast on ports below 1024

<p align="center"><img src="docs/why-root.png" alt="Table: what the probe can do with root and without root" width="90%"></p>

<a id="en-check-that-it-works"></a>
## 🩺 Check that it works

1. Open your project on [boro.elecard.com](https://boro.elecard.com). The probe shows up in the left panel soon after the start.
2. Click it, then **Add task**, and add a stream URL.
3. Logs:

| Way | Command |
|---|---|
| systemd, Podman | `journalctl -u boro-probe -f` |
| Docker | `docker compose logs -f`, or `docker logs -f boro-probe` without compose |

<a id="en-firewall"></a>
## 🔥 Firewall

- **Outgoing:** `443/tcp` to the Boro server, `53` for DNS, `3478/udp` and `19302/udp` for STUN (the probe has a WebRTC part). Most servers allow outgoing traffic already.
- **Incoming:** only the ports your streams come to (UDP/RTP), plus `162/udp` if you use SNMP traps. Open just what you use.

<a id="en-update"></a>
## 🔄 Update

1. Download a fresh archive with **Get Probe**.
2. Stop the service or container.
3. Replace the files in your `lin64` folder. Keep your `monitor.cfg` and `authkey.pub`.
4. Start it again.

<a id="en-remove"></a>
## 🧹 Remove

| Way | Commands |
|---|---|
| systemd | `systemctl disable --now boro-probe` → delete `/etc/systemd/system/boro-probe.service` → `systemctl daemon-reload` |
| Docker | `docker compose down` in `deploy/boro-probe`, or `docker rm -f boro-probe` without compose |
| Podman | `systemctl stop boro-probe` → delete `/etc/containers/systemd/boro-probe.container` → `systemctl daemon-reload` |
| Windows | run `uninstall-service.bat` as Administrator |

<a id="en-problems"></a>
## ❓ Problems

- 🚫 **The probe is not on the dashboard.** Check that `authkey.pub` is in the probe folder and belongs to this project. Check that the server can reach `https://api.boro.elecard.com`.
- 📉 **A multicast stream has no data.** The probe must run on the host network (all ways here do this). Check that the stream really comes to this network card, and set the card's IP in the task (**Network interface IP**).
- 🔐 **systemd says permission denied on SELinux.** The unit labels the binary on every start. If it still fails, run `chcon -t bin_t streamMonitor webrtc` in the probe folder and restart.
- 🔁 **The probe restarts every 2 minutes.** Read the logs. Most often it's a wrong or missing `authkey.pub`.

<a id="en-license"></a>
## 📄 License

The scripts and docs in this repo are under the [MIT license](LICENSE). The Boro probe is commercial software by Elecard; it comes with its own license and third-party notices inside the archive.

<p align="right"><a href="#contents">⬆️ Contents</a></p>

---

<a id="russian"></a>

# 📡 Elecard Boro probe · набор для запуска

Готовые файлы, чтобы запустить пробник [Elecard Boro](https://boro.elecard.com) на Linux как **службу systemd**, в **Docker** или в **Podman**. Для **Windows** есть два маленьких скрипта, которые ставят пробник службой.

Boro это облачный сервис, который проверяет качество видеопотоков (`udp://`, `rtp://`, `http(s)://`, `file://`). Пробник работает на вашей машине, следит за потоками и отправляет результаты в дашборд Boro.

> Файлов пробника от Elecard здесь нет. Пробник вы скачиваете из своего проекта в Boro, а эти скрипты помогают его запустить.

<p align="center"><img src="docs/how-it-works.png" alt="Как устроен набор: ваш архив пробника и authkey.pub, generate.sh, четыре способа запуска, пробник на хосте, ваши потоки, сервер Boro" width="100%"><br><sub>Схема (подписи на английском)</sub></p>

<a id="ru-what-s-inside"></a>
## ✨ Что внутри

| Путь | Что это |
|---|---|
| `generate.sh` | 🛠️ создаёт файлы для запуска из ваших значений (`systemd`, `docker`, `podman`) |
| `docker/Dockerfile` | 🐳 маленький образ: Debian + сертификаты, без файлов вендора |
| `docker/compose.example.yaml` | пример того, что генератор пишет для Docker |
| `podman/boro-probe.container.example` | пример Quadlet-файла для Podman |
| `systemd/boro-probe.service.example` | пример юнита systemd |
| `windows/*.bat` | 🪟 установка и удаление службы Windows |
| `config/*.example` | как выглядят `monitor.cfg` и `authkey.pub` |

<a id="ru-1-get-the-probe"></a>
## 📥 1. Скачать пробник

1. Зарегистрируйтесь или войдите на [boro.elecard.com](https://boro.elecard.com/users/sign_up).
2. Откройте свой проект (или нажмите **Add Project**), затем нажмите **Get Probe**.
3. Перенесите zip на сервер и распакуйте. Нужна папка `lin64/`. Например: `/opt/boro/lin64`.

> 📌 Архив работает только с тем проектом, из которого его скачали.

<a id="ru-2-authkey-pub-is-a-secret"></a>
## 🔑 2. `authkey.pub` это секрет

По названию похоже на публичный ключ, но это не он. Это маленький JSON с токеном, который привязывает пробник к вашему проекту в Boro:

```json
{
  "project": "YOUR_PROJECT_NAME",
  "url": "https://boro.elecard.com/projects/YOUR_PROJECT_ID",
  "key": "YOUR_PROJECT_AUTH_KEY"
}
```

- 🙈 Не коммитьте его и никуда не выкладывайте. `.gitignore` этого репозитория его уже пропускает.
- 🔒 Пусть его читает только root: `chmod 600 authkey.pub`.
- Файл лежит в архиве, рядом со `streamMonitor`.

<a id="ru-3-pick-a-way"></a>
## 🧭 3. Выбрать способ

| Способ | Когда подходит |
|---|---|
| 🧩 **systemd** | Обычный сервер без контейнеров. Самый простой, так же ставит сам вендор |
| 🐳 **Docker** | На сервере уже всё крутится через Docker Compose |
| 🦭 **Podman** | Fedora / RHEL / Rocky / Alma, или вам нравятся Quadlet-юниты |

<p align="center"><img src="docs/ways-to-run.png" alt="systemd, Docker, Podman и Windows рядом: где лежит файл, как запустить, где журнал, как перезапускается" width="100%"></p>

Внутри все три способа устроены одинаково: пробник лежит в вашей папке на хосте и работает от root с доступом к сети хоста. Поэтому обновление всегда одно и то же: заменить файлы и перезапустить.

У генератора одни и те же опции во всех режимах:

```sh
./generate.sh <systemd|docker|podman> --probe-dir /opt/boro/lin64 [опции]
```

| Опция | Что делает |
|---|---|
| `--probe-dir DIR` | ваша распакованная папка `lin64` (обязательно) |
| `--name NAME` | имя службы или контейнера, по умолчанию `boro-probe` |
| `--authkey FILE` | копирует ваш `authkey.pub` в папку пробника с правами 600 |
| `--description TEXT` | имя пробника в дашборде |
| `--server URL` | сервер API Boro, по умолчанию `https://api.boro.elecard.com` |
| `--proxy URL` | HTTP-прокси, если напрямую пробник наружу не ходит |
| `--allow-pcap-download` | разрешить скачивать записи Pcap из дашборда |
| `--dry-run` | 👀 только показать файлы, ничего не записывать |

Полный список: `./generate.sh --help`.

<details>
<summary>👀 Что показывает <code>--dry-run</code></summary>
<p align="center"><img src="docs/terminal-dry-run.png" alt="Терминал: generate.sh podman с dry-run печатает monitor.cfg и Quadlet-файл, ничего не записывает" width="95%"><br><sub>Сокращено: … на месте пропущенных строк</sub></p>
</details>

<a id="ru-4a-systemd"></a>
## 🧩 4а. systemd

```sh
sudo ./generate.sh systemd --probe-dir /opt/boro/lin64 \
  --authkey ~/authkey.pub --description "probe-01"
sudo systemctl daemon-reload
sudo systemctl enable --now boro-probe
```

Получится `/etc/systemd/system/boro-probe.service`. Если пробник упадёт, служба поднимет его снова, с паузой 2 минуты между попытками. На системах с SELinux она ставит бинарнику нужную метку, чтобы systemd мог его запустить.

<p align="center"><img src="docs/terminal-systemd.svg" alt="Анимированный терминал: generate.sh пишет юнит, служба запускается, повторный запуск оставляет monitor.cfg" width="95%"><br><sub>Статичный кадр: <a href="docs/terminal-systemd.png">terminal-systemd.png</a></sub></p>

<a id="ru-4b-docker"></a>
## 🐳 4б. Docker

```sh
sudo ./generate.sh docker --probe-dir /opt/boro/lin64 \
  --authkey ~/authkey.pub --description "probe-01"
cd deploy/boro-probe
sudo docker compose up -d --build
```

Получится `deploy/boro-probe/compose.yaml` и рядом `Dockerfile`.

- 🌐 `network_mode: host`, чтобы пробник видел мультикаст на настоящих сетевых картах.
- 🧷 Права `NET_RAW` и `NET_ADMIN` нужны для метрик Ethernet и записи Pcap.
- 📂 Папка пробника подключена на запись: пробник хранит задачи в `monitor.cfg`, а ещё пишет туда `.stored.cache` и `record/`.
- 🩺 Проверка здоровья смотрит, запущен ли процесс `streamMonitor`.

**Без compose** — один `docker run` с теми же настройками. `generate.sh docker` всё равно копирует `authkey.pub` и пишет `monitor.cfg`; `compose.yaml`, который он сделает, тогда не нужен:

```sh
sudo ./generate.sh docker --probe-dir /opt/boro/lin64 \
  --authkey ~/authkey.pub --description "probe-01"
sudo docker build -t boro-probe-runtime:1 docker/
sudo docker run -d --name boro-probe --restart unless-stopped \
  --network host --cap-add NET_RAW --cap-add NET_ADMIN --init --stop-timeout 30 \
  -v /opt/boro/lin64:/opt/boro/lin64 -w /opt/boro/lin64 \
  --health-cmd 'pgrep -x streamMonitor' --health-interval 60s --health-timeout 10s \
  --health-start-period 60s --health-retries 3 \
  --log-opt max-size=10m --log-opt max-file=3 \
  boro-probe-runtime:1 /opt/boro/lin64/streamMonitor
```

Состояние: `sudo docker ps` (там будет `healthy`), журнал: `sudo docker logs -f boro-probe`. С `--restart unless-stopped` пробник снова запустится после перезагрузки.

<a id="ru-4c-podman"></a>
## 🦭 4в. Podman

```sh
sudo podman build -t localhost/boro-probe-runtime:1 docker/
sudo ./generate.sh podman --probe-dir /opt/boro/lin64 \
  --authkey ~/authkey.pub --description "probe-01"
sudo systemctl daemon-reload
sudo systemctl start boro-probe
```

Получится `/etc/containers/systemd/boro-probe.container`. Quadlet сделает из него `boro-probe.service`, и он сам запустится после перезагрузки. Папка подключена с `:Z`, так что SELinux не мешает.

**Без Quadlet**, чтобы быстро попробовать: запустите `generate.sh docker`, как в [4б](#ru-4b-docker), чтобы в папке появились `authkey.pub` и `monitor.cfg`, потом:

```sh
sudo podman build -t localhost/boro-probe-runtime:1 docker/
sudo podman run -d --name boro-probe --restart always \
  --network host --cap-add NET_RAW --cap-add NET_ADMIN --init --stop-timeout 30 \
  -v /opt/boro/lin64:/opt/boro/lin64:Z -w /opt/boro/lin64 \
  --health-cmd 'pgrep -x streamMonitor' --health-interval 60s --health-timeout 10s \
  --health-start-period 60s --health-retries 3 \
  --log-driver journald \
  localhost/boro-probe-runtime:1 /opt/boro/lin64/streamMonitor
```

Сам по себе `podman run` после перезагрузки не поднимется (только если включён `podman-restart.service`), поэтому на сервере лучше юнит Quadlet выше. Журнал: `sudo podman logs -f boro-probe`. Удалить: `sudo podman rm -f boro-probe`.

<a id="ru-windows"></a>
## 🪟 Windows

1. Сначала поставьте [Npcap](https://npcap.com/). В установщике включите **WinPcap API-compatible Mode** и **Support Loopback Traffic**.
2. Скопируйте папку `win64/` из архива туда, где она будет жить. Положите `authkey.pub` рядом со `streamMonitor.exe`.
3. В ту же папку скопируйте `windows/install-service.bat` и `windows/uninstall-service.bat`.
4. Запустите `install-service.bat` от администратора. Он зарегистрирует службу (по умолчанию `Boro_service`), добавит правила брандмауэра и запустит её.

Нужно два пробника на одном компьютере? Сделайте вторую копию папки и дайте другое имя: `install-service.bat Boro_service2`.

Если хочется руками: `streamMonitor.exe -RBoro_service` ставит службу, `streamMonitor.exe -UBoro_service` удаляет. Пробела после `-R` и `-U` нет.

<a id="ru-monitor-cfg"></a>
## ⚙️ monitor.cfg

```js
{"config": {
  "AppDescription": "probe-01",
  "server": "https://api.boro.elecard.com",
//  "proxy": "http://proxy.example:3128",
  "allowDownloadPcapDump": false
}}
```

| Ключ | Что значит |
|---|---|
| `AppDescription` | 🏷️ имя пробника в дашборде. Без `"`, `<`, `>` |
| `server` | адрес API Boro. Менять, только если у вас свой сервер Boro |
| `proxy` | HTTP-прокси. Уберите `//`, чтобы включить |
| `allowDownloadPcapDump` | `true` разрешает скачивать записи Pcap из браузера. По умолчанию выключено ради безопасности |

⚠️ После первого запуска пробник сам записывает в этот файл свои задачи. Генератор оставляет уже существующий `monitor.cfg` и всё равно создаёт остальные файлы. Он предупредит, что `--description`, `--server`, `--proxy` и `--allow-pcap-download` не применены. `--force-config` запишет файл заново, задачи пропадут.

**Переход на другой способ**, например с systemd на Docker: сначала остановите старый пробник (см. [Удалить](#ru-remove)), потом запустите генератор с тем же `--probe-dir`. Два пробника не должны работать из одной папки.

<a id="ru-why-root"></a>
## 🛡️ Зачем root

Без root пробник работает, но теряет:

- метрики на уровне Ethernet: IAT, MLR/DF, TOS/DSCP, TTL, MAC-адреса
- запись потоков в Pcap
- захват зеркалированного трафика сниффером
- мультикаст на портах ниже 1024

<p align="center"><img src="docs/why-root.png" alt="Таблица: что пробник умеет с root и без него" width="90%"></p>

<a id="ru-check-that-it-works"></a>
## 🩺 Проверить, что работает

1. Откройте свой проект на [boro.elecard.com](https://boro.elecard.com). Вскоре после запуска пробник появится в левой панели.
2. Нажмите на него, затем **Add task**, и добавьте адрес потока.
3. Логи:

| Способ | Команда |
|---|---|
| systemd, Podman | `journalctl -u boro-probe -f` |
| Docker | `docker compose logs -f`, или `docker logs -f boro-probe` без compose |

<a id="ru-firewall"></a>
## 🔥 Брандмауэр

- **Исходящие:** `443/tcp` до сервера Boro, `53` для DNS, `3478/udp` и `19302/udp` для STUN (у пробника есть часть на WebRTC). Обычно исходящие и так открыты.
- **Входящие:** только порты, на которые приходят ваши потоки (UDP/RTP), и `162/udp`, если нужны SNMP-трапы. Открывайте только то, чем пользуетесь.

<a id="ru-update"></a>
## 🔄 Обновить

1. Скачайте свежий архив кнопкой **Get Probe**.
2. Остановите службу или контейнер.
3. Замените файлы в папке `lin64`. Свои `monitor.cfg` и `authkey.pub` оставьте.
4. Запустите снова.

<a id="ru-remove"></a>
## 🧹 Удалить

| Способ | Команды |
|---|---|
| systemd | `systemctl disable --now boro-probe` → удалить `/etc/systemd/system/boro-probe.service` → `systemctl daemon-reload` |
| Docker | `docker compose down` в `deploy/boro-probe`, или `docker rm -f boro-probe` без compose |
| Podman | `systemctl stop boro-probe` → удалить `/etc/containers/systemd/boro-probe.container` → `systemctl daemon-reload` |
| Windows | запустить `uninstall-service.bat` от администратора |

<a id="ru-problems"></a>
## ❓ Если что-то не так

- 🚫 **Пробника нет в дашборде.** Проверьте, что `authkey.pub` лежит в папке пробника и он от этого проекта. Проверьте, что сервер достаёт до `https://api.boro.elecard.com`.
- 📉 **У мультикаст-потока нет данных.** Пробник должен работать в сети хоста (все способы здесь так и делают). Проверьте, что поток реально приходит на эту сетевую карту, и укажите её IP в задаче (**Network interface IP**).
- 🔐 **systemd пишет permission denied на SELinux.** Юнит ставит метку бинарнику при каждом старте. Если всё равно не запускается, выполните в папке пробника `chcon -t bin_t streamMonitor webrtc` и перезапустите.
- 🔁 **Пробник перезапускается каждые 2 минуты.** Посмотрите логи. Чаще всего дело в неверном или отсутствующем `authkey.pub`.

<a id="ru-license"></a>
## 📄 Лицензия

Скрипты и документация в этом репозитории под [лицензией MIT](LICENSE). Пробник Boro это коммерческая программа Elecard, её лицензия и сведения о сторонних компонентах лежат внутри архива.

<p align="right"><a href="#contents">⬆️ К содержанию</a></p>
