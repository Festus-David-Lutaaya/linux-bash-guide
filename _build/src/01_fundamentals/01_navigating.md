# 01 · Navigating the file system

**You will learn:** how files and folders are organised on Linux; how to see where you are, list what
is there and move around; and the difference between absolute and relative paths.

## The file system is a tree

Everything on Linux sits in one tree that starts at the **root**, written `/`. There are no drive
letters like `C:`.

```text
/
├── bin, usr/bin       programs (ls, grep, python ...)
├── etc                system configuration files
├── home
│   └── learner        your home folder, also written ~
│       └── course     the course workspace
├── tmp                temporary files, cleared on restart
├── var                logs and changing data (var/log)
├── mnt, media         other drives (WSL: /mnt/c is the Windows C: drive)
└── opt, srv           optional software, served data
```

Folders are also called **directories**. Your **home directory** is where your own files live; `~` is
shorthand for it.

## Where am I? pwd

`pwd` (print working directory) shows the folder you are in:

```bash run
pwd
```

## What is here? ls

```bash run
ls
```

```bash run
ls data
```

### Useful ls options

| option | shows |
|---|---|
| `-l` | long format: permissions, owner, size, date |
| `-h` | sizes in human units (K, M, G), with `-l` |
| `-a` | all files, including hidden ones that start with `.` |
| `-t` | sorted by time, newest first |
| `-S` | sorted by size, largest first |
| `-r` | reverse the order |
| `-R` | recursive: list subfolders too |
| `-1` | one name per line |

Options can be combined: `ls -lh` is the same as `ls -l -h`.

```bash run
ls -lh data
```

### Reading `ls -l`

```text
-rw-r--r-- 1 learner learner 9.2K Mar 14 10:02 samples.csv
│          │ │       │        │   │            └── name
│          │ │       │        │   └── last modified
│          │ │       │        └── size
│          │ │       └── group
│          │ └── owner
│          └── number of links
└── type and permissions (- file, d directory, l link); lesson 05
```

```bash run
ls -lhS data/reads | head -5
```

The `| head -5` shows only the first five lines (pipes are covered in lesson 06).

Hidden files start with a dot. Your home folder has several configuration files:

```bash run
ls -a ~
```

`.` means *this folder* and `..` means *the folder above*.

## Moving around: cd

`cd` (change directory) moves you into another folder:

```bash run
cd data
pwd
ls
```

```bash run
cd sequences
pwd
```

```bash run
cd ..
pwd
```

| command | goes to |
|---|---|
| `cd folder` | a folder inside the current one |
| `cd ..` | one level up |
| `cd ../..` | two levels up |
| `cd ~` or just `cd` | your home folder |
| `cd -` | the previous folder you were in |
| `cd /` | the root of the file system |

```bash run
cd
pwd
cd -
```

`cd -` prints where it took you.

## Absolute and relative paths

A **path** is the address of a file or folder.

- an **absolute** path starts at the root with `/`: `/home/learner/course/data/samples.csv`. It
  works from anywhere.
- a **relative** path starts from where you are now: `data/samples.csv` works only from
  `/home/learner/course`.

```bash run
cd ~/course
ls data/sequences
ls /home/learner/course/data/sequences
ls ~/course/data/sequences
```

All three list the same folder. From inside `data/sequences`, the samples file is two steps away:

```bash run
cd ~/course/data/sequences
ls ../samples.csv
ls ../../data/sites.tsv
cd ~/course
```

## Seeing the whole tree

`tree` draws folders as a tree. It may need installing (`sudo apt install tree`).

```bash run
tree data/project
```

```bash run
tree -d data
```

`-d` shows directories only. `tree -L 2` limits the depth.

## Tab completion

Type the start of a name and press **Tab**: the shell completes it. If several names match, press Tab
twice to see them all. Tab completion is the single best way to avoid typing mistakes in paths.

```text
cd da<Tab>          becomes   cd data/
ls data/se<Tab>     becomes   ls data/sequences/
```

## Names to avoid

Spaces and special characters in file names make the shell harder to use (lesson 02 shows how to
cope). For your own files, use letters, numbers, `-`, `_` and `.`:

| avoid | prefer |
|---|---|
| `Field notes 2025.txt` | `field_notes_2025.txt` |
| `results(final)!.csv` | `results_final.csv` |
| `13-3-25 data.csv` | `2025-03-13_data.csv` (sorts by date) |

## Summary

| command | does |
|---|---|
| `pwd` | show the current folder |
| `ls`, `ls -lh`, `ls -a` | list contents |
| `cd path`, `cd ..`, `cd`, `cd -` | change folder |
| `tree` | show a folder tree |

## Further reading

- [Navigating files and directories (Software Carpentry)](https://swcarpentry.github.io/shell-novice/02-filedir.html)
- [Filesystem Hierarchy Standard](https://refspecs.linuxfoundation.org/FHS_3.0/fhs/index.html)
