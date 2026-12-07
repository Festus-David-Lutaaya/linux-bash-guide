# 05 · Users, groups and permissions

**You will learn:** how Linux decides who may read, change or run a file; how to read and change
permissions with `chmod`; ownership; default permissions; and administrator rights with `sudo`.

## Users and groups

Every file belongs to one **user** (its owner) and one **group**. On shared machines such as servers and
clusters, groups let a team share files.

```bash run
whoami
id
groups
```

## Reading permissions

```bash run
ls -l data/project/run.sh data/samples.csv
ls -ld data
```

The first ten characters:

```text
-  rw-  r--  r--
│  │    │    └── others: everyone else
│  │    └── group: members of the file's group
│  └── user: the owner
└── type: - file, d directory, l link
```

| letter | on a file | on a directory |
|---|---|---|
| `r` read | view contents | list the names inside |
| `w` write | change contents | create, delete or rename files inside |
| `x` execute | run it as a program | enter it with `cd` and reach files inside |
| `-` | permission not given | |

So `rw-r--r--` means: the owner can read and write; the group and everyone else can only read.

Note that **deleting a file depends on the folder's `w` permission**, not the file's.

## Changing permissions: chmod

### Symbolic mode

`chmod who±what file`, where *who* is `u` (user), `g` (group), `o` (others) or `a` (all):

```bash run
cp data/project/run.sh myscript.sh
ls -l myscript.sh
```

```bash run
./myscript.sh
```

The script cannot run because it has no `x` permission. Add it for the owner:

```bash run
chmod u+x myscript.sh
ls -l myscript.sh
./myscript.sh
```

```bash run
chmod g+w,o-r myscript.sh
ls -l myscript.sh
chmod a=r myscript.sh
ls -l myscript.sh
```

`+` adds, `-` removes, `=` sets exactly.

### Numeric (octal) mode

Each permission has a value: `r` = 4, `w` = 2, `x` = 1. Add them for each of user, group and others:

| number | letters | typical use |
|---|---|---|
| `755` | `rwxr-xr-x` | scripts and programs; folders |
| `644` | `rw-r--r--` | normal files |
| `700` | `rwx------` | private folders |
| `600` | `rw-------` | private files, such as SSH keys |
| `750` | `rwxr-x---` | team folders: group may read and enter, others nothing |

```bash run
chmod 755 myscript.sh
ls -l myscript.sh
chmod 600 myscript.sh
ls -l myscript.sh
```

### Protecting raw data

Making raw data read-only prevents accidental changes. The owner can still remove the protection, but
cannot overwrite it by mistake:

```bash run
cp data/samples.csv raw_samples.csv
chmod a-w raw_samples.csv
ls -l raw_samples.csv
echo "oops" > raw_samples.csv
```

`chmod -R` applies a change to a folder and everything in it, for example `chmod -R a-w raw_data/`.
Use `X` (capital) to give execute permission to folders but not to ordinary files:
`chmod -R u=rwX,g=rX,o= shared_folder`.

## Ownership: chown and chgrp

Only the administrator can give a file to another user; you can change a file's group to any group you
belong to.

```bash
chgrp research_team shared_results.csv      # change the group
sudo chown alice:research_team report.pdf    # change owner and group (needs admin)
sudo chown -R alice project/                 # a whole folder
```

## Default permissions: umask

New files get their permissions from the **umask**, a mask of permissions to *remove*:

```bash run
umask
touch newfile
mkdir newfolder
ls -ld newfile newfolder
```

With umask `0002` (or `0022`), files start as `rw-rw-r--` (or `rw-r--r--`) and folders as
`rwxrwxr-x` (or `rwxr-xr-x`). A umask of `0077` makes new files private to you.

## Administrator rights: root and sudo

**root** is the administrator account, which can do anything, including destroy the system. Normal work
should never be done as root. `sudo` runs a single command with administrator rights after asking for
*your* password, if you are allowed to:

```bash
sudo apt update             # refresh the list of available software
sudo apt install tree       # install software for all users
```

On shared servers and HPC clusters you will not have `sudo`; software is installed in your home folder
or provided through modules (lessons 20 and 25).

## The sticky bit

`/tmp` is writable by everyone, yet you cannot delete other people's files there. The `t` at the end
is the *sticky bit* that enforces this:

```bash run
ls -ld /tmp
```

## Summary

| command | does |
|---|---|
| `id`, `groups` | your user and groups |
| `ls -l`, `ls -ld folder` | show permissions |
| `chmod u+x`, `chmod 755` | change permissions |
| `chmod -R` | change a whole folder |
| `chown`, `chgrp` | change owner, group |
| `umask` | default permissions |
| `sudo command` | run as administrator |

## Further reading

- [chmod manual](https://man7.org/linux/man-pages/man1/chmod.1.html)
- [Ubuntu: file permissions](https://help.ubuntu.com/community/FilePermissions)
