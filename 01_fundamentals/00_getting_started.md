# 00 · Getting started

**You will learn:** what Linux, the shell and Bash are; why they matter for data and research work;
how to get a terminal on any computer; and how to set up the course workspace.

## What are Linux, the shell and Bash?

- **Linux** is an operating system, like Windows or macOS. It runs most of the world's servers,
  almost every high-performance computing (HPC) cluster, cloud machines, and many laboratory
  instruments. Ubuntu, Debian, Fedora, Rocky Linux and CentOS are *distributions* of Linux.
- **The shell** is a program that reads commands you type and runs them. Instead of clicking, you
  write what you want done.
- **Bash** (Bourne Again SHell) is the most common shell on Linux and the default on most clusters.
  macOS now defaults to `zsh`, which is very similar; everything in levels 1 and 2 works in both.

## Why learn the command line?

| situation | why the shell helps |
|---|---|
| hundreds of files to rename, check or convert | one command instead of hours of clicking |
| very large files (GBs of data) | stream through them without opening them in an editor |
| a remote server or HPC cluster | often the only way in is a terminal |
| repeating an analysis | a script records exactly what was done and can be rerun |
| running jobs for hours or days | schedule, monitor and parallelise them |
| combining tools written in different languages | the shell is the glue between them |

## Getting a terminal

**Linux:** open the *Terminal* application (Ctrl + Alt + T on Ubuntu).

**Windows:** install the Windows Subsystem for Linux (WSL), which gives you a real Ubuntu inside
Windows. Open PowerShell *as administrator* and run:

```powershell
wsl --install
```

Restart when asked, then open *Ubuntu* from the Start menu and choose a user name and password.
Your Windows drives appear inside Linux under `/mnt/`, for example `C:\Users\you\Documents` is
`/mnt/c/Users/you/Documents`. Work in your Linux home folder (`~`) where possible: it is much faster
than `/mnt/c`.

**macOS:** open *Terminal* (Applications → Utilities). The default shell is zsh; type `bash` to switch
for a session. Some commands differ slightly (macOS uses BSD versions of `sed`, `date` and others);
installing the GNU versions with [Homebrew](https://brew.sh/) (`brew install coreutils gnu-sed gawk`)
removes most differences.

**No installation possible?** A free cloud shell such as
[Google Cloud Shell](https://shell.cloud.google.com/) or a GitHub Codespace gives you a Linux terminal
in the browser.

## Your first commands

The text before the cursor is the **prompt**. It usually shows your user name, the computer's name and
the current folder, ending in `$`:

```text
learner@laptop:~$
```

Type a command and press Enter. In this course, commands are shown in grey boxes without the prompt,
and their output follows in a second box. Try these:

```bash
echo "Hello from the shell"
```
```text
Hello from the shell
```

```bash
whoami
```
```text
learner
```

```bash
date
```
```text
Mon Dec  7 20:57:52 EAT 2026
```

```bash
uname -a
```
```text
Linux vm 6.18.44-fc-v1300 #1 SMP PREEMPT_DYNAMIC @0 x86_64 x86_64 x86_64 GNU/Linux
```

`echo` prints text, `whoami` your user name, `date` the date and time, and `uname -a` details of the
system. Each command is a small program. Most take **options** (also called *flags*), which start with
`-`, and **arguments**, which say what to act on:

```text
ls   -l   data
│    │    └── argument: what to act on
│    └── option: how to do it
└── command: what to do
```

## Setting up the course workspace

Download this repository, either with the green **Code → Download ZIP** button on GitHub, or with git:

```bash
git clone https://github.com/Festus-David-Lutaaya/linux-bash-guide.git
cd linux-bash-guide
bash setup_workspace.sh
```

The setup script copies the practice data into a separate folder, `~/course`, so the lessons never
change the originals. If you ever damage your workspace, reset it:

```bash
bash setup_workspace.sh --reset
```

Then move into the workspace. **Every lesson assumes you start here:**

```bash
cd ~/course
ls
```
```text
data
scripts
```

```bash
ls data
```
```text
logs
messy
project
reads
samples.csv
samples_2025.csv
sequences
sites.tsv
text
variants.tsv
weather
```

## The practice data

| path | contents |
|---|---|
| `data/samples.csv`, `data/samples_2025.csv` | laboratory sample records: site, date, type, result |
| `data/sites.tsv` | site details (tab-separated) |
| `data/sequences/` | DNA sequences in FASTA format |
| `data/reads/` | 12 compressed sequencing read files (FASTQ) |
| `data/logs/` | a web server access log and a pipeline log |
| `data/weather/` | daily weather for five stations in 2025 |
| `data/variants.tsv` | genetic variants with quality, depth and gene |
| `data/text/` | plain text for counting and searching |
| `data/messy/` | awkward files: spaces in names, Windows line endings |
| `data/project/` | an untidy project folder to organise |

All of it is simulated. You do not need to know biology or statistics: each lesson explains what a
file contains when it is used.

## Habits that will save you

1. **Read the error message.** It usually says exactly what is wrong.
2. **Use Tab.** Press Tab to complete file and command names; it prevents typos.
3. **Use the arrow keys.** ↑ brings back previous commands to edit and rerun.
4. **Ctrl + C** stops a command that is running or stuck.
5. **Be careful with deleting.** The shell has no recycle bin.

## Further reading

- [The Unix Shell, Software Carpentry](https://swcarpentry.github.io/shell-novice/)
- [Install WSL (Microsoft)](https://learn.microsoft.com/en-us/windows/wsl/install)
- [GNU Bash manual](https://www.gnu.org/software/bash/manual/)

---

[course home](../README.md) · [01 navigating →](../01_fundamentals/01_navigating.md)
