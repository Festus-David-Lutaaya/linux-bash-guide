# 24 · Deploying scripts, tools and services

**You will learn:** how to turn scripts into an installable tool with versions; how to deploy updates
safely and roll them back; how to keep configuration and secrets out of code; how to run a program as a
long-lived service; and how containers package everything for any machine.

"Deploying" means putting software where it will run for real, on a shared server, a cluster or a
cloud machine, in a way that can be repeated, updated and undone.

## 1. Package scripts as a tool

A small tool repository usually looks like this:

```text
readqc/
├── bin/readqc              the command users run
├── lib/readqc_common.sh    shared functions
├── config/readqc.conf      default settings
├── Makefile                install / uninstall / test
├── tests/run_tests.sh
├── VERSION
└── README.md
```

This repository's `scripts/readqc/` folder is a complete small example. It counts reads, mean read
length and the share of reads containing adapter sequence for each FASTQ file:

```bash
tree scripts/readqc
cat scripts/readqc/bin/readqc
```
```text
scripts/readqc
├── Dockerfile
├── Makefile
├── README.md
├── VERSION
├── bin
│   └── readqc
├── config
│   └── readqc.conf
├── lib
│   └── readqc_common.sh
└── tests
    └── run_tests.sh

5 directories, 8 files
#!/usr/bin/env bash
#
# readqc - quick quality summary of FASTQ files (plain or gzip-compressed).
#
# For each file prints: sample, number of reads, mean read length,
# percentage of reads containing the adapter sequence, and a status
# (ok, or low when there are fewer reads than the minimum).

set -euo pipefail

VERSION="1.0.0"

# find the installed or in-repository library and configuration
here=$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)
for lib in "$here/../lib/readqc/readqc_common.sh" "$here/../lib/readqc_common.sh"; do
    # shellcheck source=/dev/null
    if [[ -f "$lib" ]]; then source "$lib"; break; fi
done
declare -F rq_stats > /dev/null || { echo "readqc: cannot find its library" >&2; exit 1; }
for conf in "$here/../etc/readqc/readqc.conf" "$here/../config/readqc.conf"; do
    # shellcheck source=/dev/null
    if [[ -f "$conf" ]]; then source "$conf"; break; fi
done

min_reads="${READQC_MIN_READS:-2000}"
... (35 more lines)
```

### Installing with `install` and a Makefile

The `install` command copies a file and sets its permissions in one step. A Makefile (lesson 28 covers
make properly) gives users simple `make install` and `make uninstall` commands, with the destination
chosen by `PREFIX`:

```bash
cat scripts/readqc/Makefile
```
```text
# Install readqc.  make install PREFIX=$HOME/.local   (default PREFIX: /usr/local)
PREFIX ?= /usr/local
VERSION := $(shell cat VERSION)

.PHONY: install uninstall test

install:
	install -d $(PREFIX)/bin $(PREFIX)/lib/readqc $(PREFIX)/etc/readqc
	install -m 755 bin/readqc $(PREFIX)/bin/readqc
	install -m 644 lib/readqc_common.sh $(PREFIX)/lib/readqc/readqc_common.sh
	install -m 644 config/readqc.conf $(PREFIX)/etc/readqc/readqc.conf
	@echo "installed readqc $(VERSION) in $(PREFIX)"

uninstall:
	rm -f $(PREFIX)/bin/readqc
	rm -rf $(PREFIX)/lib/readqc $(PREFIX)/etc/readqc
	@echo "removed readqc from $(PREFIX)"

test:
	@bash tests/run_tests.sh
```

```bash
cd scripts/readqc
make test
make install PREFIX="$HOME/.local"
cd ~/course
```
```text
  pass: counts reads
  pass: mean length
  pass: adapter percentage
  pass: low read flag
  pass: reads gzip input
  pass: version matches VERSION
  pass: fails on a missing file
all tests passed
install -d /home/learner/.local/bin /home/learner/.local/lib/readqc /home/learner/.local/etc/readqc
install -m 755 bin/readqc /home/learner/.local/bin/readqc
install -m 644 lib/readqc_common.sh /home/learner/.local/lib/readqc/readqc_common.sh
install -m 644 config/readqc.conf /home/learner/.local/etc/readqc/readqc.conf
installed readqc 1.0.0 in /home/learner/.local
```

```bash
export PATH="$HOME/.local/bin:$PATH"
readqc --version
readqc data/reads/sample_0[1-4].fastq.gz | column -t
```
```text
readqc 1.0.0
sample     reads  mean_length  pct_adapter  status
sample_01  2662   141.0        8.30         ok
sample_02  2936   141.6        7.60         ok
sample_03  2024   141.0        8.70         ok
sample_04  1679   141.2        8.34         low
```

`PREFIX=$HOME/.local` installs for you alone, without administrator rights. On a shared server an
administrator would use `sudo make install PREFIX=/usr/local` (or `/opt/readqc`) to install for
everyone.

## 2. Versions and releases

Every deployed version should be identifiable. Keep the version in one place (the `VERSION` file),
tag it in git (lesson 22), and make the tool report it (`readqc --version`). Then results can record
exactly which version produced them.

A widely used scheme is **semantic versioning**, `MAJOR.MINOR.PATCH`:

| change | example | bump |
|---|---|---|
| a bug fix, same behaviour | 1.2.0 → 1.2.1 | PATCH |
| a new option, old usage still works | 1.2.1 → 1.3.0 | MINOR |
| a change that breaks existing usage | 1.3.0 → 2.0.0 | MAJOR |

```bash
echo "1.3.0" > VERSION
git commit -am "Release 1.3.0: add --min-length option"
git tag -a v1.3.0 -m "Release 1.3.0"
git push && git push --tags
```

## 3. Deploying updates safely: release folders and a symlink

Overwriting a running tool in place is risky: a half-copied update can break jobs already using it, and
there is no quick way back. The standard pattern keeps each version in its own folder and points a
`current` symbolic link at the active one. Switching versions, or rolling back, is a single change of
the link:

```bash
deploy_root="$HOME/apps/readqc"
mkdir -p "$deploy_root/releases"
for v in 1.0.0 1.1.0; do
    mkdir -p "$deploy_root/releases/$v/bin"
    sed "s/^VERSION=.*/VERSION=\"$v\"/" scripts/readqc/bin/readqc > "$deploy_root/releases/$v/bin/readqc"
    chmod 755 "$deploy_root/releases/$v/bin/readqc"
done
cp -r scripts/readqc/lib "$deploy_root/releases/1.0.0/" ; cp -r scripts/readqc/lib "$deploy_root/releases/1.1.0/"

ln -sfn "$deploy_root/releases/1.1.0" "$deploy_root/current"
"$deploy_root/current/bin/readqc" --version
```
```text
readqc 1.1.0
```

Something is wrong with 1.1.0? Roll back instantly:

```bash
ln -sfn "$HOME/apps/readqc/releases/1.0.0" "$HOME/apps/readqc/current"
"$HOME/apps/readqc/current/bin/readqc" --version
ls -l "$HOME/apps/readqc/"
```
```text
readqc 1.0.0
total 4
lrwxrwxrwx 1 learner learner   40 Dec  7 20:50 current -> /home/learner/apps/readqc/releases/1.0.0
drwxr-xr-x 4 learner learner 4096 Dec  7 20:34 releases
```

`ln -sfn` replaces the link in one step. Users and job scripts always call `.../current/bin/readqc`, so
they never need to change. A deployment script typically runs: `git fetch`, `git checkout v1.1.0`,
copy into `releases/1.1.0`, run the tests, switch `current`, and keep the last few releases for rollback.

## 4. Configuration and secrets

**Keep settings out of the code**, so the same code runs on a laptop, a server and a cluster:

- defaults in a config file shipped with the tool (`config/readqc.conf`)
- overrides from environment variables (`READQC_THREADS=8 readqc ...`)
- command-line options override both

```bash
cat scripts/readqc/config/readqc.conf
READQC_MIN_READS=2700 readqc data/reads/sample_0[1-4].fastq.gz | column -t
```
```text
# shellcheck shell=bash
# Default settings for readqc.
# Environment variables of the same name override these values.
READQC_MIN_READS="${READQC_MIN_READS:-2000}"
READQC_ADAPTER="${READQC_ADAPTER:-AGATCGGAAGAGC}"
sample     reads  mean_length  pct_adapter  status
sample_01  2662   141.0        8.30         low
sample_02  2936   141.6        7.60         ok
sample_03  2024   141.0        8.70         low
sample_04  1679   141.2        8.34         low
```

**Secrets** (passwords, API tokens, database credentials) never go into scripts or git. Store them in a
file only you can read, and load it at run time:

```bash
cat > ~/.readqc.env << 'EOF'
API_TOKEN=replace-with-real-token
EOF
chmod 600 ~/.readqc.env
ls -l ~/.readqc.env
```
```text
-rw------- 1 learner learner 34 Dec  7 20:50 /home/learner/.readqc.env
```

```bash
set -a; source ~/.readqc.env; set +a     # export every variable in the file
curl -H "Authorization: Bearer $API_TOKEN" https://api.example.org/upload
```

Add `.env` files to `.gitignore` (lesson 22). If a secret is ever committed, consider it leaked: change
it, because it stays in git history.

## 5. Running a long-lived service

Some programs run continuously: a web dashboard, an API, a file-watcher. Here a tiny web server shares
a folder of reports, and `curl` checks it responds:

```bash
mkdir -p site && readqc data/reads/sample_0[1-4].fastq.gz > site/qc.tsv
echo "<h1>QC reports</h1><a href='qc.tsv'>qc.tsv</a>" > site/index.html
python3 -m http.server 8765 --directory site > server.log 2>&1 &
server_pid=$!
sleep 1
curl -s http://localhost:8765/ ; echo
curl -s http://localhost:8765/qc.tsv | head -3
kill "$server_pid"
```
```text
<h1>QC reports</h1><a href='qc.tsv'>qc.tsv</a>

sample	reads	mean_length	pct_adapter	status
sample_01	2662	141.0	8.30	ok
sample_02	2936	141.6	7.60	ok
```

Started like that, the server stops when you log out or the machine restarts. On a server it should be
managed by **systemd**, which starts it at boot, restarts it if it crashes and collects its logs. A
*unit file* describes the service:

```ini
# /etc/systemd/system/qc-reports.service
[Unit]
Description=QC report web server
After=network.target

[Service]
User=reports
WorkingDirectory=/srv/qc-reports
EnvironmentFile=/etc/qc-reports.env
ExecStart=/usr/bin/python3 -m http.server 8765 --directory /srv/qc-reports/site
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
```

```bash
sudo systemctl daemon-reload                  # read the new unit file
sudo systemctl enable --now qc-reports        # start now and at every boot
systemctl status qc-reports                   # running? recent log lines
journalctl -u qc-reports -f                   # follow its log
sudo systemctl restart qc-reports             # after deploying a new version
```

Note `User=reports`: services should run as a dedicated user with access only to what they need, never
as root. For a public website, a proper web server (nginx or Apache) sits in front, handling HTTPS
certificates, and passes requests to the application.

## 6. Containers

A container image packages a program together with its operating system libraries and dependencies, so
it runs identically on a laptop, a server, a cluster or the cloud. A `Dockerfile` describes how to build
it. The one for readqc:

```bash
cat scripts/readqc/Dockerfile
```
```text
# Container image for readqc.
#   docker build -t readqc:1.0.0 .
#   docker run --rm -v "$PWD":/data readqc:1.0.0 /data/sample_01.fastq.gz
FROM debian:bookworm-slim

RUN apt-get update \
    && apt-get install -y --no-install-recommends make \
    && rm -rf /var/lib/apt/lists/*

COPY . /opt/readqc
RUN make -C /opt/readqc install PREFIX=/usr/local

WORKDIR /data
ENTRYPOINT ["readqc"]
```

```bash
docker build -t readqc:1.0.0 scripts/readqc                     # build the image
docker run --rm -v "$PWD/data/reads":/data readqc:1.0.0 /data/sample_01.fastq.gz
docker tag readqc:1.0.0 ghcr.io/your-name/readqc:1.0.0           # name it for a registry
docker push ghcr.io/your-name/readqc:1.0.0                       # publish
```

`-v host_folder:/container_folder` makes your data visible inside the container. HPC clusters rarely
allow Docker, but **Apptainer** (formerly Singularity) runs the same images without administrator
rights:

```bash
apptainer pull readqc.sif docker://ghcr.io/your-name/readqc:1.0.0
apptainer exec readqc.sif readqc /scratch/learner/reads/sample_01.fastq.gz
```

## 7. A deployment checklist

1. the code is in git, the release is tagged, and the tool reports its version
2. tests pass before deploying (`make test`)
3. configuration and secrets are outside the code
4. deployment is a script, not a list of commands typed by hand
5. old versions are kept so you can roll back
6. services run as an unprivileged user, restart on failure and log somewhere you can read
7. the README says how to install, configure, run and update

## Summary

| task | how |
|---|---|
| install a script | `install -m 755 bin/tool "$PREFIX/bin/"`, or `make install PREFIX=...` |
| version it | `VERSION` file, `git tag -a v1.2.0`, `tool --version` |
| switch or roll back | release folders + `ln -sfn releases/X current` |
| configuration | config file, then environment variables, then options |
| secrets | `chmod 600` env file, `set -a; source file; set +a`, never in git |
| keep a service running | a systemd unit: `systemctl enable --now name` |
| run anywhere | `docker build`, `docker run`, `apptainer exec` |

## Further reading

- [Semantic versioning](https://semver.org/)
- [The twelve-factor app](https://12factor.net/): principles for deployable software
- [systemd.service manual](https://www.freedesktop.org/software/systemd/man/latest/systemd.service.html)
- [Docker get started](https://docs.docker.com/get-started/)
- [Apptainer user guide](https://apptainer.org/docs/user/latest/)

---

[← 23 automation and scheduling](../04_systems_and_remote/23_automation_and_scheduling.md) · [course home](../README.md) · [25 hpc concepts →](../05_hpc_and_parallel/25_hpc_concepts.md)
