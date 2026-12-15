<p align="center"><img src="docs/banner.png" alt="Elecard Boro probe · deploy" width="100%"></p>

<p align="center"><b>English</b> · <a href="README.ru.md">Русский</a></p>

# 📡 Elecard Boro probe · deploy kit

Ready-made files to run the [Elecard Boro](https://boro.elecard.com) probe on Linux as a **systemd service**, in **Docker** or in **Podman**. There are also two small scripts for a **Windows service**.

Boro is a cloud service that checks the quality of video streams (`udp://`, `rtp://`, `http(s)://`, `file://`). The probe runs on your machine, watches the streams and sends the results to the Boro dashboard.

> This repo has no probe files from Elecard. You download the probe from your own Boro project, and these scripts help you run it.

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

## 📥 1. Get the probe

1. Sign up or log in at [boro.elecard.com](https://boro.elecard.com/users/sign_up).
2. Open your project (or click **Add Project**), then click **Get Probe**.
3. Copy the zip to your server and unpack it. You need the `lin64/` folder. For example: `/opt/boro/lin64`.

> 📌 The archive works only with the project you downloaded it from.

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

## 🧭 3. Pick a way

| Way | Pick it when |
|---|---|
| 🧩 **systemd** | Plain server, no containers. Simplest, same as the vendor's own setup |
| 🐳 **Docker** | Your server already runs things with Docker Compose |
| 🦭 **Podman** | Fedora / RHEL / Rocky / Alma, or you like Quadlet units |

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

## 🧩 4a. systemd

```sh
sudo ./generate.sh systemd --probe-dir /opt/boro/lin64 \
  --authkey ~/authkey.pub --description "probe-01"
sudo systemctl daemon-reload
sudo systemctl enable --now boro-probe
```

You get `/etc/systemd/system/boro-probe.service`. It restarts the probe if it falls, waits 2 minutes between tries, and on SELinux systems it labels the binary so systemd can start it.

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

## 🦭 4c. Podman

```sh
sudo podman build -t localhost/boro-probe-runtime:1 docker/
sudo ./generate.sh podman --probe-dir /opt/boro/lin64 \
  --authkey ~/authkey.pub --description "probe-01"
sudo systemctl daemon-reload
sudo systemctl start boro-probe
```

You get `/etc/containers/systemd/boro-probe.container`. Quadlet turns it into `boro-probe.service`, and it starts on boot by itself. The folder is mounted with `:Z`, so SELinux is fine with it.

## 🪟 Windows

1. Install [Npcap](https://npcap.com/) first. In the installer turn on **WinPcap API-compatible Mode** and **Support Loopback Traffic**.
2. Copy the `win64/` folder from the archive to its final place. Put `authkey.pub` next to `streamMonitor.exe`.
3. Copy `windows/install-service.bat` and `windows/uninstall-service.bat` into the same folder.
4. Run `install-service.bat` as Administrator. It registers the service (`Boro_service` by default), adds firewall rules and starts it.

Want two probes on one PC? Make a second copy of the folder and give it another name: `install-service.bat Boro_service2`.

If you prefer to do it by hand: `streamMonitor.exe -RBoro_service` installs the service, `streamMonitor.exe -UBoro_service` removes it. There is no space after `-R` and `-U`.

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

⚠️ After the first start the probe writes its tasks into this file. The generator never overwrites an existing `monitor.cfg` unless you add `--force-config`.

## 🛡️ Why root

Without root the probe still runs, but it loses:

- Ethernet-level metrics: IAT, MLR/DF, TOS/DSCP, TTL, MAC addresses
- recording streams to Pcap
- sniffer capture of mirrored traffic
- multicast on ports below 1024

## 🩺 Check that it works

1. Open your project on [boro.elecard.com](https://boro.elecard.com). The probe shows up in the left panel soon after the start.
2. Click it, then **Add task**, and add a stream URL.
3. Logs:

| Way | Command |
|---|---|
| systemd, Podman | `journalctl -u boro-probe -f` |
| Docker | `docker compose logs -f` |

## 🔥 Firewall

- **Outgoing:** `443/tcp` to the Boro server, `53` for DNS, `3478/udp` and `19302/udp` for STUN (the probe has a WebRTC part). Most servers allow outgoing traffic already.
- **Incoming:** only the ports your streams come to (UDP/RTP), plus `162/udp` if you use SNMP traps. Open just what you use.

## 🔄 Update

1. Download a fresh archive with **Get Probe**.
2. Stop the service or container.
3. Replace the files in your `lin64` folder. Keep your `monitor.cfg` and `authkey.pub`.
4. Start it again.

## 🧹 Remove

| Way | Commands |
|---|---|
| systemd | `systemctl disable --now boro-probe` → delete `/etc/systemd/system/boro-probe.service` → `systemctl daemon-reload` |
| Docker | `docker compose down` in `deploy/boro-probe` |
| Podman | `systemctl stop boro-probe` → delete `/etc/containers/systemd/boro-probe.container` → `systemctl daemon-reload` |
| Windows | run `uninstall-service.bat` as Administrator |

## ❓ Problems

- 🚫 **The probe is not on the dashboard.** Check that `authkey.pub` is in the probe folder and belongs to this project. Check that the server can reach `https://api.boro.elecard.com`.
- 📉 **A multicast stream has no data.** The probe must run on the host network (all ways here do this). Check that the stream really comes to this network card, and set the card's IP in the task (**Network interface IP**).
- 🔐 **systemd says permission denied on SELinux.** The unit labels the binary on every start. If it still fails, run `chcon -t bin_t streamMonitor webrtc` in the probe folder and restart.
- 🔁 **The probe restarts every 2 minutes.** Read the logs. Most often it's a wrong or missing `authkey.pub`.

## 📄 License

The scripts and docs in this repo are under the [MIT license](LICENSE). The Boro probe is commercial software by Elecard; it comes with its own license and third-party notices inside the archive.
