# EN: Runtime image for the Elecard Boro probe.
#   It holds no vendor files: the probe folder (lin64) is mounted from the host.
#   The probe ships its own libraries (RUNPATH $ORIGIN), it only needs glibc,
#   CA certificates for HTTPS to the Boro server, and pgrep for the healthcheck.
# RU: Образ среды запуска для пробы Elecard Boro.
#   Файлов производителя в нём нет: папка пробы (lin64) подключается с хоста.
#   Свои библиотеки проба несёт с собой (RUNPATH $ORIGIN), ей нужны только glibc,
#   сертификаты CA для HTTPS к серверу Boro и pgrep для проверки состояния.
FROM debian:13-slim

RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates procps tzdata \
 && rm -rf /var/lib/apt/lists/*

WORKDIR /opt/boro/lin64
CMD ["/opt/boro/lin64/streamMonitor"]
