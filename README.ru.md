<p align="center"><img src="docs/banner.png" alt="Elecard Boro probe · deploy" width="100%"></p>

<p align="center"><a href="README.md">English</a> · <b>Русский</b></p>

# 📡 Elecard Boro probe · набор для запуска

Готовые файлы, чтобы запустить пробник [Elecard Boro](https://boro.elecard.com) на Linux как **службу systemd**, в **Docker** или в **Podman**. Для **Windows** есть два маленьких скрипта, которые ставят пробник службой.

Boro это облачный сервис, который проверяет качество видеопотоков (`udp://`, `rtp://`, `http(s)://`, `file://`). Пробник работает на вашей машине, следит за потоками и отправляет результаты в дашборд Boro.

> Файлов пробника от Elecard здесь нет. Пробник вы скачиваете из своего проекта в Boro, а эти скрипты помогают его запустить.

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

## 📥 1. Скачать пробник

1. Зарегистрируйтесь или войдите на [boro.elecard.com](https://boro.elecard.com/users/sign_up).
2. Откройте свой проект (или нажмите **Add Project**), затем нажмите **Get Probe**.
3. Перенесите zip на сервер и распакуйте. Нужна папка `lin64/`. Например: `/opt/boro/lin64`.

> 📌 Архив работает только с тем проектом, из которого его скачали.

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

## 🧭 3. Выбрать способ

| Способ | Когда подходит |
|---|---|
| 🧩 **systemd** | Обычный сервер без контейнеров. Самый простой, так же ставит сам вендор |
| 🐳 **Docker** | На сервере уже всё крутится через Docker Compose |
| 🦭 **Podman** | Fedora / RHEL / Rocky / Alma, или вам нравятся Quadlet-юниты |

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

## 🧩 4а. systemd

```sh
sudo ./generate.sh systemd --probe-dir /opt/boro/lin64 \
  --authkey ~/authkey.pub --description "probe-01"
sudo systemctl daemon-reload
sudo systemctl enable --now boro-probe
```

Получится `/etc/systemd/system/boro-probe.service`. Если пробник упадёт, служба поднимет его снова, с паузой 2 минуты между попытками. На системах с SELinux она ставит бинарнику нужную метку, чтобы systemd мог его запустить.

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

## 🦭 4в. Podman

```sh
sudo podman build -t localhost/boro-probe-runtime:1 docker/
sudo ./generate.sh podman --probe-dir /opt/boro/lin64 \
  --authkey ~/authkey.pub --description "probe-01"
sudo systemctl daemon-reload
sudo systemctl start boro-probe
```

Получится `/etc/containers/systemd/boro-probe.container`. Quadlet сделает из него `boro-probe.service`, и он сам запустится после перезагрузки. Папка подключена с `:Z`, так что SELinux не мешает.

## 🪟 Windows

1. Сначала поставьте [Npcap](https://npcap.com/). В установщике включите **WinPcap API-compatible Mode** и **Support Loopback Traffic**.
2. Скопируйте папку `win64/` из архива туда, где она будет жить. Положите `authkey.pub` рядом со `streamMonitor.exe`.
3. В ту же папку скопируйте `windows/install-service.bat` и `windows/uninstall-service.bat`.
4. Запустите `install-service.bat` от администратора. Он зарегистрирует службу (по умолчанию `Boro_service`), добавит правила брандмауэра и запустит её.

Нужно два пробника на одном компьютере? Сделайте вторую копию папки и дайте другое имя: `install-service.bat Boro_service2`.

Если хочется руками: `streamMonitor.exe -RBoro_service` ставит службу, `streamMonitor.exe -UBoro_service` удаляет. Пробела после `-R` и `-U` нет.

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

⚠️ После первого запуска пробник сам записывает в этот файл свои задачи. Генератор не трогает уже существующий `monitor.cfg`, если не добавить `--force-config`.

## 🛡️ Зачем root

Без root пробник работает, но теряет:

- метрики на уровне Ethernet: IAT, MLR/DF, TOS/DSCP, TTL, MAC-адреса
- запись потоков в Pcap
- захват зеркалированного трафика сниффером
- мультикаст на портах ниже 1024

## 🩺 Проверить, что работает

1. Откройте свой проект на [boro.elecard.com](https://boro.elecard.com). Вскоре после запуска пробник появится в левой панели.
2. Нажмите на него, затем **Add task**, и добавьте адрес потока.
3. Логи:

| Способ | Команда |
|---|---|
| systemd, Podman | `journalctl -u boro-probe -f` |
| Docker | `docker compose logs -f` |

## 🔥 Брандмауэр

- **Исходящие:** `443/tcp` до сервера Boro, `53` для DNS, `3478/udp` и `19302/udp` для STUN (у пробника есть часть на WebRTC). Обычно исходящие и так открыты.
- **Входящие:** только порты, на которые приходят ваши потоки (UDP/RTP), и `162/udp`, если нужны SNMP-трапы. Открывайте только то, чем пользуетесь.

## 🔄 Обновить

1. Скачайте свежий архив кнопкой **Get Probe**.
2. Остановите службу или контейнер.
3. Замените файлы в папке `lin64`. Свои `monitor.cfg` и `authkey.pub` оставьте.
4. Запустите снова.

## 🧹 Удалить

| Способ | Команды |
|---|---|
| systemd | `systemctl disable --now boro-probe` → удалить `/etc/systemd/system/boro-probe.service` → `systemctl daemon-reload` |
| Docker | `docker compose down` в `deploy/boro-probe` |
| Podman | `systemctl stop boro-probe` → удалить `/etc/containers/systemd/boro-probe.container` → `systemctl daemon-reload` |
| Windows | запустить `uninstall-service.bat` от администратора |

## ❓ Если что-то не так

- 🚫 **Пробника нет в дашборде.** Проверьте, что `authkey.pub` лежит в папке пробника и он от этого проекта. Проверьте, что сервер достаёт до `https://api.boro.elecard.com`.
- 📉 **У мультикаст-потока нет данных.** Пробник должен работать в сети хоста (все способы здесь так и делают). Проверьте, что поток реально приходит на эту сетевую карту, и укажите её IP в задаче (**Network interface IP**).
- 🔐 **systemd пишет permission denied на SELinux.** Юнит ставит метку бинарнику при каждом старте. Если всё равно не запускается, выполните в папке пробника `chcon -t bin_t streamMonitor webrtc` и перезапустите.
- 🔁 **Пробник перезапускается каждые 2 минуты.** Посмотрите логи. Чаще всего дело в неверном или отсутствующем `authkey.pub`.

## 📄 Лицензия

Скрипты и документация в этом репозитории под [лицензией MIT](LICENSE). Пробник Boro это коммерческая программа Elecard, её лицензия и сведения о сторонних компонентах лежат внутри архива.
