# 20 · The environment, configuration and installing software

**You will learn:** how environment variables and `PATH` control what runs; how to customise the shell
with `.bashrc`, aliases and a prompt; and how to install software with apt, conda, pip, from source and
with containers.

## Environment variables

```bash
env | sort | head -12
```
```text
COLUMNS=100
HOME=/home/learner
LANG=C.UTF-8
LC_ALL=C.UTF-8
LOGNAME=learner
OLDPWD=/home/claude/linux-bash-guide
PATH=/home/learner/bin:/home/learner/.local/bin:/usr/local/bin:/usr/bin:/bin
PWD=/home/learner/course
SHELL=/bin/bash
SHLVL=1
TERM=dumb
TZ=Africa/Kampala
```

| variable | holds |
|---|---|
| `HOME` | your home folder |
| `USER` | your user name |
| `PATH` | folders searched for commands |
| `SHELL` | your login shell |
| `PWD` | the current folder |
| `LANG`, `LC_ALL` | language and number formats |
| `TMPDIR` | where programs put temporary files |
| `EDITOR` | the editor programs open for you (git, crontab) |

Setting a variable for one command only:

```bash
TZ=UTC date
TZ=Asia/Tokyo date
```
```text
Mon Dec  7 17:49:59 UTC 2026
Tue Dec  8 02:49:59 JST 2026
```

## PATH in detail

When you type a command, Bash searches the folders in `PATH` in order and runs the first match:

```bash
echo "$PATH" | tr ':' '\n'
type -a python3
```
```text
/home/learner/bin
/home/learner/.local/bin
/usr/local/bin
/usr/bin
/bin
python3 is /usr/local/bin/python3
python3 is /usr/bin/python3
python3 is /bin/python3
```

Adding a folder: to the **front** to take priority over system versions, to the end otherwise.

```bash
export PATH="$HOME/tools/bin:$PATH"
```

A common problem is "command not found" after installing something: its folder is not in `PATH`.
Another is the *wrong version* running: an earlier folder in `PATH` has an older copy. `type -a` and
`which` diagnose both.

## Startup files

| file | read when |
|---|---|
| `~/.bash_profile` or `~/.profile` | you log in (a new SSH session, a new login terminal) |
| `~/.bashrc` | every new interactive shell |
| `/etc/profile`, `/etc/bash.bashrc` | the same, for every user (set by the administrator) |

On most Linux systems `~/.profile` reads `~/.bashrc`, so **put your settings in `~/.bashrc`**. After
editing, apply the changes to the current shell with `source ~/.bashrc` or open a new terminal.

```bash
cat >> ~/.bashrc << 'EOF'

# ---- my settings ----
export PATH="$HOME/bin:$HOME/.local/bin:$PATH"
export EDITOR=nano
alias ll='ls -lhF'
alias la='ls -lAhF'
alias ..='cd ..'
alias grep='grep --color=auto'
alias course='cd ~/course'
mkcd() { mkdir -p "$1" && cd "$1"; }
EOF
tail -10 ~/.bashrc
```
```text

# ---- my settings ----
export PATH="$HOME/bin:$HOME/.local/bin:$PATH"
export EDITOR=nano
alias ll='ls -lhF'
alias la='ls -lAhF'
alias ..='cd ..'
alias grep='grep --color=auto'
alias course='cd ~/course'
mkcd() { mkdir -p "$1" && cd "$1"; }
```

### Aliases

An alias is a short name for a longer command:

```bash
alias ll
ll data | head -4
```
```text
alias ll='ls -lhF'
total 76K
drwxr-xr-x 2 learner learner 4.0K Dec  7 20:19 logs/
drwxr-xr-x 2 learner learner 4.0K Dec  7 20:19 messy/
drwxr-xr-x 4 learner learner 4.0K Dec  7 20:19 project/
```

```bash
mkcd results/2025/march && pwd
cd ~/course
```
```text
/home/learner/course/results/2025/march
```

`mkcd` is a **function** rather than an alias, because it needs an argument in the middle. `unalias ll`
removes an alias; `\ls` or `command ls` runs the real command, ignoring any alias.

Useful safety aliases on your own machine: `alias rm='rm -i'`, `alias mv='mv -i'`,
`alias cp='cp -i'`.

### The prompt: PS1

`PS1` defines the prompt. `\u` is the user, `\h` the host, `\w` the folder, `\$` shows `$` (or `#` for
root):

```bash
export PS1='\u@\h:\w\$ '
export PS1='\[\e[32m\]\u@\h\[\e[0m\]:\[\e[34m\]\w\[\e[0m\]\$ '    # green user@host, blue folder
```

Showing the host name in the prompt matters when you work on several machines: it tells you *where* you
are about to type `rm`.

### Useful history settings

```bash
export HISTSIZE=50000                 # remember more commands
export HISTCONTROL=ignoreboth         # skip duplicates and lines starting with a space
export HISTTIMEFORMAT='%F %T '        # timestamps in `history`
shopt -s histappend                   # do not overwrite history from other terminals
```

## Installing software

| method | when | needs admin? |
|---|---|---|
| system package manager (`apt`, `dnf`) | your own machine; general tools | yes |
| conda / mamba | research software, specific versions, clusters | no |
| `pip install` in a virtual environment | Python packages | no |
| download a release binary | single-file tools (many Go and Rust programs) | no |
| build from source | the last resort | no, with `--prefix=$HOME/...` |
| containers (Docker, Apptainer) | complex software, exact reproducibility | Docker yes; Apptainer no |
| environment modules (`module load`) | software provided on an HPC cluster | no |

### apt (Debian and Ubuntu)

```bash
sudo apt update                     # refresh the package list
apt search samtools                 # find packages
sudo apt install samtools parallel  # install
apt show parallel                   # details
sudo apt upgrade                    # update everything
sudo apt remove samtools            # uninstall
```

Fedora, Rocky and CentOS use `dnf` (`sudo dnf install ...`); macOS uses Homebrew (`brew install ...`).

### conda and mamba

Conda installs software, including its libraries, into separate **environments** in your home folder,
without administrator rights. Each project can have its own versions. Bioconda and conda-forge provide
most scientific tools. `mamba` is a faster drop-in replacement; recent installers
([Miniforge](https://github.com/conda-forge/miniforge)) include it.

```bash
# install Miniforge once
wget https://github.com/conda-forge/miniforge/releases/latest/download/Miniforge3-Linux-x86_64.sh
bash Miniforge3-Linux-x86_64.sh -b -p "$HOME/miniforge3"
"$HOME/miniforge3/bin/conda" init bash      # adds conda to ~/.bashrc

# one environment per project
mamba create -n qc -c conda-forge -c bioconda fastqc multiqc seqkit
mamba activate qc
seqkit version
mamba deactivate

mamba env list                              # list environments
mamba env export -n qc > environment.yml    # record exact versions
mamba env create -f environment.yml         # recreate elsewhere
```

Keep the `base` environment clean: install tools into named environments, so one project's update cannot
break another.

### pip and virtual environments

```bash
python3 -m venv .venv                 # create an environment in the project folder
source .venv/bin/activate             # use it
pip install pandas matplotlib
pip freeze > requirements.txt         # record versions
deactivate
```

### Installing a downloaded tool into your home folder

```bash
mkdir -p ~/.local/bin
wget https://example.org/tool-linux-x64.tar.gz
tar -xzf tool-linux-x64.tar.gz
mv tool ~/.local/bin/
tool --version
```

### Building from source

The classic sequence, installing under your home folder instead of the system:

```bash
tar -xzf program-1.2.tar.gz && cd program-1.2
./configure --prefix="$HOME/.local"
make -j 4
make install
```

### Containers

A container bundles a program with its whole operating environment, so it runs the same everywhere.

```bash
docker run --rm -v "$PWD":/data biocontainers/seqkit:v2.3.1_cv1 seqkit stats /data/reads.fq.gz   # Docker (laptops, servers)
apptainer exec docker://quay.io/biocontainers/seqkit:2.8.2--h9ee0642_0 seqkit version            # Apptainer (HPC clusters)
```

Lesson 24 covers writing your own containers.

### Recording versions

Whatever the method, record which versions you used:

```bash
{
  echo "date: $(date -I)"
  echo "bash: $BASH_VERSION"
  echo "awk: $(awk --version | head -1)"
  echo "python: $(python3 --version 2>&1)"
} > software_versions.txt
cat software_versions.txt
```
```text
date: 2026-12-07
bash: 5.2.21(1)-release
awk: GNU Awk 5.2.1, API 3.2, PMA Avon 8-g1, (GNU MPFR 4.2.1, GNU MP 6.3.0)
python: Python 3.13.18
```

## Summary

| task | how |
|---|---|
| see the environment | `env`, `echo "$VAR"` |
| one-off variable | `VAR=value command` |
| permanent settings | add to `~/.bashrc`, then `source ~/.bashrc` |
| shortcuts | `alias ll='ls -lh'`, functions |
| system software | `sudo apt install name` |
| research software without admin | `mamba create -n env tool`, `mamba activate env` |
| Python packages | `python3 -m venv .venv`, `pip install` |
| reproducibility | `mamba env export`, `pip freeze`, containers |

## Further reading

- [Bash startup files (Bash manual)](https://www.gnu.org/software/bash/manual/html_node/Bash-Startup-Files.html)
- [conda user guide](https://docs.conda.io/projects/conda/en/latest/user-guide/index.html)
- [Bioconda](https://bioconda.github.io/)
- [Python venv](https://docs.python.org/3/library/venv.html)

---

[← 19 processes and jobs](../04_systems_and_remote/19_processes_and_jobs.md) · [course home](../README.md) · [21 remote work ssh →](../04_systems_and_remote/21_remote_work_ssh.md)
