# 19 · Processes, jobs and long-running work

**You will learn:** how to see what is running, stop it, run commands in the background, keep them
running after you log out, measure the time and memory a command uses, and check a machine's
resources.

## Processes

Every running program is a **process** with a unique number, its PID (process ID).

```bash
ps
```
```text
  PID TTY          TIME CMD
13928 ?        00:00:00 bash
13929 ?        00:00:00 ps
```

`ps` alone shows only processes in this terminal. Common forms:

| command | shows |
|---|---|
| `ps -u $USER` | all your processes |
| `ps aux` | every process on the machine |
| `ps -ef --forest` | parent-child relationships as a tree |
| `ps -o pid,etime,%cpu,%mem,cmd -p PID` | chosen details for one process |
| `pgrep -a name` | PIDs and commands matching a name |

```bash
ps aux | head -5
```
```text
USER       PID %CPU %MEM    VSZ   RSS TTY      STAT START   TIME COMMAND
root         1  0.0  0.0  46864  6696 ?        SLl  20:17   0:01 /process_api --firecracker-init --a
root         2  0.0  0.0      0     0 ?        S    20:17   0:00 [kthreadd]
root         3  0.0  0.0      0     0 ?        S    20:17   0:00 [pool_workqueue_release]
root         4  0.0  0.0      0     0 ?        I<   20:17   0:00 [kworker/R-rcu_gp]
```

| column | means |
|---|---|
| `%CPU` | share of one CPU core (can exceed 100% for multi-threaded programs) |
| `%MEM` | share of the machine's memory |
| `RSS` | memory actually in use, in kB |
| `STAT` | state: `R` running, `S` sleeping, `D` waiting for disk, `Z` zombie |
| `TIME` | CPU time used so far |

### top and htop

`top` shows processes live, busiest first; press `q` to quit, `M` to sort by memory, `P` by CPU, `1`
for each core. `htop` is a friendlier version (`sudo apt install htop`). A one-off snapshot:

```bash
top -b -n 1 | head -12
```
```text
top - 20:49:52 up 32 min,  0 user,  load average: 0.09, 0.13, 0.09
Tasks:  76 total,   1 running,  75 sleeping,   0 stopped,   0 zombie
%Cpu(s):  0.0 us,  0.0 sy,  0.0 ni,100.0 id,  0.0 wa,  0.0 hi,  0.0 si,  0.0 st 
MiB Mem :   8023.8 total,   7489.1 free,    417.9 used,    341.8 buff/cache     
MiB Swap:      0.0 total,      0.0 free,      0.0 used.   7605.8 avail Mem 

  PID USER      PR  NI    VIRT    RES    SHR S  %CPU  %MEM     TIME+ COMMAND
    1 root      20   0   46864   6696   5944 S   0.0   0.1   0:01.08 process_api
    2 root      20   0       0      0      0 S   0.0   0.0   0:00.00 kthreadd
    3 root      20   0       0      0      0 S   0.0   0.0   0:00.00 pool_workqueue_release
    4 root       0 -20       0      0      0 I   0.0   0.0   0:00.00 kworker/R-rcu_gp
    5 root       0 -20       0      0      0 I   0.0   0.0   0:00.00 kworker/R-sync_wq
```

The **load average** (first line) is the average number of processes running or waiting over the last
1, 5 and 15 minutes. Compare it with the number of cores: a load above the core count means the machine
is overloaded.

## Machine resources

```bash
nproc
free -h
```
```text
2
               total        used        free      shared  buff/cache   available
Mem:           7.8Gi       417Mi       7.3Gi        13Mi       342Mi       7.4Gi
Swap:             0B          0B          0B
```

`nproc` counts CPU cores available to you. In `free`, the **available** column is what new programs can
use; "free" alone understates it because Linux uses spare memory to cache files.

```bash
lscpu | grep -E "^(Model name|CPU\(s\)|Thread|Core|Socket)"
```
```text
CPU(s):                                  2
Model name:                              Intel(R) Xeon(R) Processor @ 2.10GHz
Thread(s) per core:                      1
Core(s) per socket:                      2
Socket(s):                               1
```

```bash
df -h ~ /tmp
```
```text
Filesystem      Size  Used Avail Use% Mounted on
/dev/vda        252G   24G   19G  56% /
/dev/vda        252G   24G   19G  56% /
```

## Foreground and background

A command normally runs in the **foreground**: the terminal waits until it finishes. Adding `&` runs it
in the **background** and gives you the prompt back immediately:

```bash
sleep 30 &
echo "PID of the background job: $!"
jobs
```
```text
PID of the background job: 13939
[1]+  Running                 sleep 30 &
```

`$!` holds the PID of the last background command.

| keys or command | does |
|---|---|
| `command &` | start in the background |
| Ctrl + Z | pause (suspend) the foreground job |
| `bg` | continue a paused job in the background |
| `fg`, `fg %2` | bring a job back to the foreground |
| `jobs` | list this shell's jobs |
| `wait` | wait until all background jobs finish |
| `wait PID` | wait for one |

A typical rescue: you started a long command without `&`. Press **Ctrl + Z**, type `bg`, and it keeps
running while you get your prompt back.

### Running several things at once

```bash
start=$SECONDS
pids=()
for i in 1 2 3; do
    sleep 2 &
    pids+=($!)
done
wait "${pids[@]}"
echo "three 2-second tasks took $(( SECONDS - start )) seconds"
```
```text
three 2-second tasks took 2 seconds
```

They ran at the same time, so the total was about 2 seconds, not 6. Collecting the PIDs and waiting for
exactly those is safer than a bare `wait`, which waits for *every* background job, including the
30-second `sleep` started earlier. This is the simplest form of
parallel work; lesson 27 goes much further.

## Stopping processes: kill

`kill` sends a **signal** to a process.

| signal | number | meaning |
|---|---|---|
| `TERM` | 15 | please stop (the default): the program can clean up |
| `INT` | 2 | interrupt, the same as Ctrl + C |
| `HUP` | 1 | hang up: the terminal closed; many services reload their settings |
| `KILL` | 9 | stop immediately; cannot be caught or ignored |
| `STOP`, `CONT` | | pause, resume |

```bash
sleep 300 &
pid=$!
ps -o pid,stat,etime,cmd -p "$pid"
kill "$pid"
sleep 0.5
ps -p "$pid" > /dev/null || echo "process $pid has ended"
```
```text
  PID STAT     ELAPSED CMD
13943 S          00:00 sleep 300
process 13943 has ended
```

```bash
sleep 300 & sleep 301 &
pgrep -a sleep
pkill -f "sleep 30"
sleep 0.5
pgrep -a sleep || echo "no sleep processes left"
```
```text
13939 sleep 30
13947 sleep 300
13948 sleep 301
no sleep processes left
```

`pkill` matches by name (`-f`: against the full command line). **Try plain `kill` first**; use `kill -9`
only when a process ignores it, because it gives the program no chance to save work or clean up
temporary files.

## Keeping work running after you log out

When you close a terminal or lose an SSH connection, the shell sends `HUP` to its jobs, which usually
stops them. Three ways to protect long-running work:

### nohup

```bash
nohup bash -c 'for i in 1 2 3; do echo "step $i"; sleep 1; done' > long_job.log 2>&1 &
wait
cat long_job.log
```
```text
step 1
step 2
step 3
```

`nohup` makes the command ignore the hang-up signal. Always redirect its output to a log file.

### tmux (recommended)

`tmux` creates terminal sessions that keep running on the server after you disconnect. Later you
reattach and find everything as you left it. It is the standard way to run interactive or long work on
a remote machine (lesson 21).

```bash
tmux new -s analysis        # start a session called analysis
# ... run your commands ...
#     press Ctrl + B, then D, to detach; the session keeps running
tmux ls                     # list sessions
tmux attach -t analysis     # reattach later, even from another computer
```

Inside tmux, **Ctrl + B** is the prefix key, followed by:

| key | does |
|---|---|
| `d` | detach |
| `c` | new window |
| `n`, `p` | next, previous window |
| `%`, `"` | split the window side by side, top and bottom |
| arrow keys | move between panes |
| `[` | scroll mode (arrows or Page Up; `q` to leave) |

`screen` is an older tool that does the same job (`screen -S name`, Ctrl + A then D, `screen -r name`).

### A scheduler

On an HPC cluster, long jobs go through the scheduler instead (lesson 26), never on the login node.

## Measuring time and memory

`time` reports how long a command took:

```bash
time (zcat data/reads/*.fastq.gz | wc -l)
```
```text
105128

real	0m0.094s
user	0m0.096s
sys	0m0.000s
```

- **real**: wall-clock time, what you waited
- **user**: CPU time in the program itself
- **sys**: CPU time spent by the system on its behalf (reading files and so on)

If user + sys is much larger than real, the program used several cores at once. If real is much larger
than user + sys, it was waiting, usually for disk or network.

`/usr/bin/time -v` (the separate program, not the shell keyword) also reports peak memory, which is
what you need when asking a cluster for resources:

```bash
/usr/bin/time -v sort -k2,2 -n data/variants.tsv > /dev/null 2> time_report.txt
grep -E "Elapsed|Maximum resident|Percent of CPU" time_report.txt
```
```text
	Percent of CPU this job got: 100%
	Elapsed (wall clock) time (h:mm:ss or m:ss): 0:00.00
	Maximum resident set size (kbytes): 3496
```

"Maximum resident set size" is the peak memory in kB.

## Priorities: nice

On a shared machine, start heavy jobs with a lower priority so interactive users are not slowed down:

```bash
nice -n 19 ./big_analysis.sh       # lowest priority
renice -n 10 -p 12345              # lower the priority of a running process
```

## Summary

| task | command |
|---|---|
| list processes | `ps -u $USER`, `ps aux`, `pgrep -a name` |
| live view | `top`, `htop` |
| cores, memory, disk | `nproc`, `free -h`, `df -h` |
| background, pause, resume | `cmd &`, Ctrl + Z, `bg`, `fg`, `jobs`, `wait` |
| stop | `kill PID`, `pkill -f pattern`, `kill -9` as a last resort |
| survive logout | `nohup cmd > log 2>&1 &`, `tmux` |
| time and memory | `time cmd`, `/usr/bin/time -v cmd` |
| be considerate | `nice -n 19 cmd` |

## Further reading

- [Job control (Bash manual)](https://www.gnu.org/software/bash/manual/html_node/Job-Control.html)
- [tmux getting started](https://github.com/tmux/tmux/wiki/Getting-Started)
- [signal(7) manual](https://man7.org/linux/man-pages/man7/signal.7.html)

---

[← 18 robust scripts](../03_scripting/18_robust_scripts.md) · [course home](../README.md) · [20 environment and software →](../04_systems_and_remote/20_environment_and_software.md)
