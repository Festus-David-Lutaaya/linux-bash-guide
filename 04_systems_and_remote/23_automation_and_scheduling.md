# 23 · Automation: cron, timers and avoiding overlaps

**You will learn:** how to run scripts automatically on a schedule with cron, write scripts that behave
well when nobody is watching, prevent two copies from running at once, and use systemd timers.

## cron

cron runs commands at set times: nightly backups, hourly data downloads, weekly reports. Each user has a
**crontab** (cron table):

```bash
crontab -e      # edit your crontab (opens $EDITOR)
crontab -l      # list it
```

Each line is a schedule followed by a command:

```text
┌───────────── minute        (0-59)
│ ┌─────────── hour          (0-23)
│ │ ┌───────── day of month  (1-31)
│ │ │ ┌─────── month         (1-12)
│ │ │ │ ┌───── day of week   (0-7; 0 and 7 are Sunday)
│ │ │ │ │
* * * * *  command
```

| field value | means |
|---|---|
| `*` | every |
| `5` | at 5 |
| `1,15` | at 1 and 15 |
| `9-17` | from 9 to 17 |
| `*/15` | every 15 |

| schedule | runs |
|---|---|
| `0 2 * * *` | every day at 02:00 |
| `*/15 * * * *` | every 15 minutes |
| `30 7 * * 1-5` | 07:30 Monday to Friday |
| `0 0 1 * *` | midnight on the 1st of every month |
| `0 6 * * 0` | 06:00 every Sunday |
| `@reboot` | once, when the machine starts |
| `@daily`, `@weekly`, `@hourly` | shortcuts |

[crontab.guru](https://crontab.guru/) translates any schedule into plain words.

A realistic crontab:

```text
# m  h  dom mon dow  command
MAILTO=""
PATH=/home/learner/bin:/usr/local/bin:/usr/bin:/bin

0   2  *   *   *    /home/learner/bin/backup_results.sh >> /home/learner/logs/backup.log 2>&1
*/30 *  *   *   *    /home/learner/bin/check_disk.sh      >> /home/learner/logs/disk.log 2>&1
0   7  *   *   1    /home/learner/bin/weekly_report.sh   >> /home/learner/logs/report.log 2>&1
```

### cron's environment is minimal

The most common reason a script works by hand but fails in cron: cron runs it with almost no environment.
`PATH` is short, `.bashrc` is not read, conda environments are not active, and the working folder is
your home. So:

- use **full paths** for scripts, files and programs, or set `PATH` at the top of the crontab
- `cd` to the right folder inside the script
- activate environments explicitly (`source ~/miniforge3/bin/activate qc`)
- **redirect output to a log** (`>> file.log 2>&1`); otherwise it is mailed or lost
- test with a minimal environment before scheduling:

```bash
mkdir -p ~/bin && cp scripts/template.sh ~/bin/count_column && chmod +x ~/bin/count_column
command -v count_column
env -i HOME="$HOME" PATH=/usr/bin:/bin bash -c 'command -v count_column || echo "count_column: not found"'
```
```text
/home/learner/bin/count_column
count_column: not found
```

Your script in `~/bin` is found in your normal shell but not in a cron-like one.

## A script built for unattended runs

`scripts/backup_results.sh` (in this repository) is a scheduled job done carefully: strict mode,
logging with timestamps, a lock so runs never overlap, a dated archive, and deletion of old backups.

```bash
cat scripts/backup_results.sh
```
```text
#!/usr/bin/env bash
#
# backup_results.sh - make a dated, compressed backup of a folder.
#
# Usage: backup_results.sh SOURCE_DIR BACKUP_DIR [KEEP]
#
# Creates BACKUP_DIR/<name>_YYYYmmdd_HHMMSS.tar.gz and deletes all but the
# newest KEEP archives (default 7). Safe to run from cron: it logs with
# timestamps, never runs twice at the same time, and never leaves a
# half-written archive behind.

set -euo pipefail

usage="Usage: $(basename "$0") SOURCE_DIR BACKUP_DIR [KEEP]"
src="${1:?$usage}"
dest="${2:?$usage}"
keep="${3:-7}"

log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"; }

# only one copy at a time: a second run exits straight away
exec 9> "${TMPDIR:-/tmp}/backup_results.lock"
if ! flock -n 9; then
    log "another backup is still running; exiting"
    exit 0
fi

[[ -d "$src" ]] || { log "ERROR: $src is not a folder"; exit 1; }
mkdir -p "$dest"

base=$(basename "$src")
archive="$dest/${base}_$(date +%Y%m%d_%H%M%S).tar.gz"

# write to a temporary name, then rename: a failed run never looks complete
tar -czf "$archive.part" -C "$(dirname "$src")" "$base"
mv "$archive.part" "$archive"
log "created $archive ($(du -h "$archive" | cut -f1))"

# keep only the newest $keep archives
find "$dest" -maxdepth 1 -name "${base}_*.tar.gz" -printf '%T@ %p\n' \
... (5 more lines)
```

```bash
mkdir -p results && cp data/samples.csv data/sites.tsv results/
bash scripts/backup_results.sh results ~/backup
ls ~/backup
```
```text
[2026-12-07 20:49:59] created /home/learner/backup/results_20261207_204959.tar.gz (4.0K)
results_20261207_204959.tar.gz
```

### Preventing overlaps with flock

If a job takes longer than the gap between runs, two copies can run at once and corrupt each other's
files. `flock` takes a lock file: a second copy started while the first holds the lock exits
immediately:

```bash
( flock -n 9 || { echo "copy 1: already running, exiting"; exit 1; }; echo "copy 1: got the lock"; sleep 3 ) 9> /tmp/demo.lock &
sleep 0.5
( flock -n 9 || { echo "copy 2: already running, exiting"; exit 1; }; echo "copy 2: got the lock" ) 9> /tmp/demo.lock
wait
```
```text
copy 1: got the lock
copy 2: already running, exiting
```

In a crontab, wrap any command: `flock -n /tmp/backup.lock /home/learner/bin/backup_results.sh`.

## Running something once, later: at and sleep

`at` runs a command once at a given time (if installed and its service is running):

```bash
echo "/home/learner/bin/weekly_report.sh" | at 23:00
atq        # list pending jobs
atrm 3     # remove job 3
```

Inside a script, `sleep 600` waits ten minutes; `sleep 2h` two hours.

## Watching for change

```bash
watch -n 5 'ls -lh results/ | tail'     # rerun a command every 5 seconds (Ctrl + C to stop)
```

## systemd timers

On modern Linux servers, systemd timers are an alternative to cron with better logging and handling of
missed runs (for example when the machine was off). They need two small files and, for user timers,
no administrator rights:

```ini
# ~/.config/systemd/user/backup.service
[Unit]
Description=Back up analysis results

[Service]
Type=oneshot
ExecStart=/home/learner/bin/backup_results.sh /home/learner/course/results /home/learner/backup
```

```ini
# ~/.config/systemd/user/backup.timer
[Unit]
Description=Nightly backup of results

[Timer]
OnCalendar=*-*-* 02:00:00
Persistent=true

[Install]
WantedBy=timers.target
```

```bash
systemctl --user daemon-reload
systemctl --user enable --now backup.timer
systemctl --user list-timers               # next and last run times
journalctl --user -u backup.service        # the job's output
```

`Persistent=true` runs a missed job at the next start-up. On an HPC cluster, use neither cron nor
timers for analysis work: the scheduler (lesson 26) is the right tool, and many clusters disable cron
for users.

## Summary

| task | tool |
|---|---|
| repeat on a schedule | `crontab -e`: `0 2 * * * /full/path/script.sh >> log 2>&1` |
| check a schedule | [crontab.guru](https://crontab.guru/) |
| avoid overlapping runs | `flock -n /tmp/name.lock command` |
| run once later | `at`, `sleep` |
| rerun and watch | `watch -n 5 command` |
| schedule with logs and catch-up | systemd timers |

## Further reading

- [crontab(5) manual](https://man7.org/linux/man-pages/man5/crontab.5.html)
- [flock(1) manual](https://man7.org/linux/man-pages/man1/flock.1.html)
- [systemd.timer manual](https://www.freedesktop.org/software/systemd/man/latest/systemd.timer.html)

---

[← 22 git for scripts](../04_systems_and_remote/22_git_for_scripts.md) · [course home](../README.md) · [24 deploying →](../04_systems_and_remote/24_deploying.md)
