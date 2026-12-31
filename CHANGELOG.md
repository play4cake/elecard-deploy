# Changelog

## Unreleased

## 1.0.2 — 2026-12-31

- `generate.sh` keeps an existing `monitor.cfg`, warns about it and goes on, so one probe folder can be used for several
  kinds of deployment. Before, it stopped.
- CI: ShellCheck, `generate.sh` with a stand-in probe, a search for secrets. Dependabot keeps the GitHub Actions up to date.
- `SECURITY.md`: how to report a vulnerability.
- README: pictures, how to run without compose, the same content in English and Russian.
- Comments in the code are in English and Russian.

## 1.0.1 — 2026-12-16

First release.

- `generate.sh` writes the files to run the Elecard Boro probe as a systemd service, in Docker or in Podman (Quadlet);
  `--dry-run` changes nothing.
- Two scripts to install and remove the probe as a Windows service.
- Example configs.
