# 02 · Creating, copying, moving and deleting

**You will learn:** how to create folders and files, copy and move them, rename them, delete them
safely, deal with awkward names, and create links.

## Creating folders: mkdir

```bash run
mkdir analysis
ls
```

`-p` creates parent folders as needed, and does not complain if a folder already exists:

```bash run
mkdir -p analysis/results/figures
tree analysis
```

**Brace expansion** creates many folders at once. The shell expands `{a,b,c}` into separate words
before the command runs:

```bash run
mkdir -p myproject/{data/{raw,processed},scripts,results,docs}
tree myproject
```

```bash run
echo myproject/{data,scripts}
echo run_{1..5}
echo sample_{01..12}.txt
```

`echo` shows the expansion without doing anything, which is a safe way to check a pattern first.

## Creating files: touch and nano

`touch` creates an empty file, or updates the modified time of an existing one:

```bash run
touch analysis/notes.txt
ls -l analysis
```

To write in a file, use a terminal text editor. **nano** is the easiest:

```bash
nano analysis/notes.txt
```

The commands are listed at the bottom of the nano screen; `^` means Ctrl. **Ctrl + O** then Enter
saves, **Ctrl + X** exits. Other editors you will meet are `vim` (powerful, steep learning curve; type
`:q!` and Enter to escape) and VS Code, which can edit files on remote machines too.

Quick one-line files can be written with `echo` and `>` (lesson 06 explains `>`):

```bash run
echo "first note" > analysis/notes.txt
cat analysis/notes.txt
```

## Copying: cp

```bash run
cp data/samples.csv analysis/
cp data/samples.csv analysis/samples_backup.csv
ls analysis
```

- `cp file folder/` copies into the folder, keeping the name
- `cp file newname` copies to a new name

Copying folders needs `-r` (recursive):

```bash run
cp data/sequences analysis/
```

```bash run
cp -r data/sequences analysis/
ls analysis/sequences
```

Useful options: `-i` asks before overwriting, `-n` never overwrites, `-v` reports each copy, `-p`
keeps timestamps and permissions.

```bash run
cp -v data/sites.tsv data/samples_2025.csv analysis/
```

## Moving and renaming: mv

`mv` moves files, and renaming is just moving to a new name in the same place:

```bash run
mv analysis/samples_backup.csv analysis/samples_copy.csv
mv analysis/sites.tsv analysis/results/
ls analysis analysis/results
```

**`mv` overwrites silently** if the destination exists. Use `mv -i` to be asked, or `mv -n` to never
overwrite.

## Deleting: rm and rmdir

```bash run
rm analysis/samples_copy.csv
ls analysis
```

**There is no recycle bin.** A deleted file is gone. Safer habits:

- `rm -i` asks before each deletion
- check what a wildcard matches with `ls` *before* using it with `rm`
- never run `rm -rf` on a path you have not just checked with `ls`

`rmdir` removes only *empty* folders, which makes it safe. `rm -r` removes a folder and everything
inside it:

```bash run
rmdir analysis/results/figures
rmdir analysis/sequences
```

```bash run
rm -r analysis/sequences
ls analysis
```

> A dangerous classic: `rm -rf $folder/*` when `$folder` is empty becomes `rm -rf /*`. Lesson 18
> shows how `set -u` in scripts stops this.

## Names with spaces

The shell splits commands on spaces, so a file called `Field notes 2025.txt` looks like three names.
Quote the name or escape each space with a backslash:

```bash run
ls data/messy
```

```bash run
cat data/messy/Field notes 2025.txt
```

```bash run
cat "data/messy/Field notes 2025.txt"
cat data/messy/Field\ notes\ 2025.txt
```

Tab completion adds the backslashes for you. Renaming is the long-term fix:

```bash run
mv "data/messy/Field notes 2025.txt" data/messy/field_notes_2025.txt
ls data/messy
```

## Organising an untidy folder

`data/project` is a typical untidy project folder:

```bash run
ls data/project
```

Make a structure and move files into it by type, using wildcards (`*` matches any characters; lesson
04 covers them):

```bash run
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

## Links

A **symbolic link** (symlink) is a shortcut that points to another file or folder. It is useful for
giving a long path a short name, or pointing several projects at one shared dataset without copying it.

```bash run
ln -s ~/course/data/reads reads_link
ls -l reads_link
ls reads_link | head -3
```

The `l` at the start and the arrow show it is a link. Deleting a link with `rm reads_link` removes
only the link, not the files it points to.

```bash run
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
