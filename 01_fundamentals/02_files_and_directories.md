# 02 · Creating, copying, moving and deleting

**You will learn:** how to create folders and files, copy and move them, rename them, delete them
safely, deal with awkward names, and create links.

## Creating folders: mkdir

```bash
mkdir analysis
ls
```
```text
analysis
data
scripts
```

`-p` creates parent folders as needed, and does not complain if a folder already exists:

```bash
mkdir -p analysis/results/figures
tree analysis
```
```text
analysis
└── results
    └── figures

3 directories, 0 files
```

**Brace expansion** creates many folders at once. The shell expands `{a,b,c}` into separate words
before the command runs:

```bash
mkdir -p myproject/{data/{raw,processed},scripts,results,docs}
tree myproject
```
```text
myproject
├── data
│   ├── processed
│   └── raw
├── docs
├── results
└── scripts

7 directories, 0 files
```

```bash
echo myproject/{data,scripts}
echo run_{1..5}
echo sample_{01..12}.txt
```
```text
myproject/data myproject/scripts
run_1 run_2 run_3 run_4 run_5
sample_01.txt sample_02.txt sample_03.txt sample_04.txt sample_05.txt sample_06.txt sample_07.txt sample_08.txt sample_09.txt sample_10.txt sample_11.txt sample_12.txt
```

`echo` shows the expansion without doing anything, which is a safe way to check a pattern first.

## Creating files: touch and nano

`touch` creates an empty file, or updates the modified time of an existing one:

```bash
touch analysis/notes.txt
ls -l analysis
```
```text
total 4
-rw-r--r-- 1 learner learner    0 Dec  7 20:49 notes.txt
drwxr-xr-x 3 learner learner 4096 Dec  7 20:49 results
```

To write in a file, use a terminal text editor. **nano** is the easiest:

```bash
nano analysis/notes.txt
```

The commands are listed at the bottom of the nano screen; `^` means Ctrl. **Ctrl + O** then Enter
saves, **Ctrl + X** exits. Other editors you will meet are `vim` (powerful, steep learning curve; type
`:q!` and Enter to escape) and VS Code, which can edit files on remote machines too.

Quick one-line files can be written with `echo` and `>` (lesson 06 explains `>`):

```bash
echo "first note" > analysis/notes.txt
cat analysis/notes.txt
```
```text
first note
```

## Copying: cp

```bash
cp data/samples.csv analysis/
cp data/samples.csv analysis/samples_backup.csv
ls analysis
```
```text
notes.txt
results
samples.csv
samples_backup.csv
```

- `cp file folder/` copies into the folder, keeping the name
- `cp file newname` copies to a new name

Copying folders needs `-r` (recursive):

```bash
cp data/sequences analysis/
```
```text
cp: -r not specified; omitting directory 'data/sequences'
```

```bash
cp -r data/sequences analysis/
ls analysis/sequences
```
```text
geneA.fasta
geneB.fasta
geneC.fasta
geneD.fasta
geneE.fasta
geneF.fasta
```

Useful options: `-i` asks before overwriting, `-n` never overwrites, `-v` reports each copy, `-p`
keeps timestamps and permissions.

```bash
cp -v data/sites.tsv data/samples_2025.csv analysis/
```
```text
'data/sites.tsv' -> 'analysis/sites.tsv'
'data/samples_2025.csv' -> 'analysis/samples_2025.csv'
```

## Moving and renaming: mv

`mv` moves files, and renaming is just moving to a new name in the same place:

```bash
mv analysis/samples_backup.csv analysis/samples_copy.csv
mv analysis/sites.tsv analysis/results/
ls analysis analysis/results
```
```text
analysis:
notes.txt
results
samples.csv
samples_2025.csv
samples_copy.csv
sequences

analysis/results:
figures
sites.tsv
```

**`mv` overwrites silently** if the destination exists. Use `mv -i` to be asked, or `mv -n` to never
overwrite.

## Deleting: rm and rmdir

```bash
rm analysis/samples_copy.csv
ls analysis
```
```text
notes.txt
results
samples.csv
samples_2025.csv
sequences
```

**There is no recycle bin.** A deleted file is gone. Safer habits:

- `rm -i` asks before each deletion
- check what a wildcard matches with `ls` *before* using it with `rm`
- never run `rm -rf` on a path you have not just checked with `ls`

`rmdir` removes only *empty* folders, which makes it safe. `rm -r` removes a folder and everything
inside it:

```bash
rmdir analysis/results/figures
rmdir analysis/sequences
```
```text
rmdir: failed to remove 'analysis/sequences': Directory not empty
```

```bash
rm -r analysis/sequences
ls analysis
```
```text
notes.txt
results
samples.csv
samples_2025.csv
```

> A dangerous classic: `rm -rf $folder/*` when `$folder` is empty becomes `rm -rf /*`. Lesson 18
> shows how `set -u` in scripts stops this.

## Names with spaces

The shell splits commands on spaces, so a file called `Field notes 2025.txt` looks like three names.
Quote the name or escape each space with a backslash:

```bash
ls data/messy
```
```text
Field notes 2025.txt
config.ini
emails.txt
phone_list.txt
windows_export.csv
```

```bash
cat data/messy/Field notes 2025.txt
```
```text
cat: data/messy/Field: No such file or directory
cat: notes: No such file or directory
cat: 2025.txt: No such file or directory
```

```bash
cat "data/messy/Field notes 2025.txt"
cat data/messy/Field\ notes\ 2025.txt
```
```text
Visited North site on Monday.
Two samples relabelled.
Visited North site on Monday.
Two samples relabelled.
```

Tab completion adds the backslashes for you. Renaming is the long-term fix:

```bash
mv "data/messy/Field notes 2025.txt" data/messy/field_notes_2025.txt
ls data/messy
```
```text
config.ini
emails.txt
field_notes_2025.txt
phone_list.txt
windows_export.csv
```

## Organising an untidy folder

`data/project` is a typical untidy project folder:

```bash
ls data/project
```
```text
analysis_final.R
analysis_final_v2.R
clean.py
data
draft report.docx
figure1.png
figure2.png
notes.md
old
plot.py
raw_counts.tsv
results.csv
results_old.csv
run.sh
tmp_001.tmp
tmp_002.tmp
```

Make a structure and move files into it by type, using wildcards (`*` matches any characters; lesson
04 covers them):

```bash
cd data/project
mkdir -p scripts results figures docs
mv *.R *.py *.sh scripts/
mv *.png figures/
mv *.csv *.tsv results/
mv *.md *.docx docs/
rm *.tmp
tree
cd ~/course
```
```text
.
├── data
│   ├── raw_1.csv
│   └── raw_2.csv
├── docs
│   ├── draft report.docx
│   └── notes.md
├── figures
│   ├── figure1.png
│   └── figure2.png
├── old
│   └── backup.tar
├── results
│   ├── raw_counts.tsv
│   ├── results.csv
│   └── results_old.csv
└── scripts
    ├── analysis_final.R
    ├── analysis_final_v2.R
    ├── clean.py
    ├── plot.py
    └── run.sh

7 directories, 15 files
```

## Links

A **symbolic link** (symlink) is a shortcut that points to another file or folder. It is useful for
giving a long path a short name, or pointing several projects at one shared dataset without copying it.

```bash
ln -s ~/course/data/reads reads_link
ls -l reads_link
ls reads_link | head -3
```
```text
lrwxrwxrwx 1 learner learner 31 Dec  7 20:49 reads_link -> /home/learner/course/data/reads
sample_01.fastq.gz
sample_02.fastq.gz
sample_03.fastq.gz
```

The `l` at the start and the arrow show it is a link. Deleting a link with `rm reads_link` removes
only the link, not the files it points to.

```bash
rm reads_link
```

## Summary

| command | does |
|---|---|
| `mkdir -p a/b/c` | create folders, including parents |
| `touch file` | create an empty file |
| `cp src dest`, `cp -r` | copy files, folders |
| `mv src dest` | move or rename |
| `rm file`, `rm -r folder`, `rm -i` | delete (permanently) |
| `rmdir folder` | delete an empty folder |
| `ln -s target linkname` | create a symbolic link |
| `{a,b}`, `{1..5}` | brace expansion |

## Further reading

- [Working with files and directories (Software Carpentry)](https://swcarpentry.github.io/shell-novice/03-create.html)
- [GNU coreutils manual](https://www.gnu.org/software/coreutils/manual/coreutils.html)

---

[← 01 navigating](../01_fundamentals/01_navigating.md) · [course home](../README.md) · [03 viewing files →](../01_fundamentals/03_viewing_files.md)
