# 11 · Finding files and acting on them: find and xargs

**You will learn:** how to find files by name, type, size, age and depth; how to act on what you find
safely with `-exec` and `xargs`; and how to cope with file names that contain spaces.

## find

```text
find where   tests          action
find data   -name "*.csv"  -print
```

`find` searches a folder and everything below it. With no action it prints matching paths.

```bash run
find data -name "*.csv"
```

**Quote the pattern** (`"*.csv"`), otherwise the shell expands it before `find` sees it.

### Common tests

| test | finds |
|---|---|
| `-name "*.txt"`, `-iname` | by name (`-iname` ignores case) |
| `-path "*/raw/*"` | by the whole path |
| `-type f`, `-type d`, `-type l` | files, directories, links |
| `-size +1M`, `-size -10k` | larger than 1 MB, smaller than 10 kB |
| `-mtime -7`, `-mtime +30` | modified in the last 7 days, more than 30 days ago |
| `-mmin -60` | modified in the last 60 minutes |
| `-newer file` | modified more recently than file |
| `-empty` | empty files and folders |
| `-maxdepth 1`, `-mindepth 2` | limit how deep to look |
| `-user name`, `-perm 644` | by owner, permissions |

```bash run
find data -type d
```

```bash run
find data -type f -size +300k
```

```bash run
find data/project -empty
```

```bash run
find data -maxdepth 1 -type f
```

```bash run
find data -type f -mmin -60 | wc -l
```

Everything was copied into the workspace recently, so every file counts as new here; on a real system
`-mtime` finds old files to archive or new results to check.

### Combining tests

Tests next to each other must all be true (and). `-o` means or; `!` means not; brackets group, and
must be escaped:

```bash run
find data/project \( -name "*.py" -o -name "*.R" \)
```

```bash run
find data -type f ! -name "*.csv" -path "*messy*"
```

## Acting on what you find

### -exec

`-exec command {} \;` runs a command once per file; `{}` is replaced by the file name and `\;` ends the
command:

```bash run
find data/sequences -name "*.fasta" -exec grep -c ">" {} \;
```

With `+` instead of `\;`, find passes many files to one command, which is much faster:

```bash run
find data/sequences -name "*.fasta" -exec grep -c ">" {} +
```

### Deleting

`-delete` removes what was found. **Always run the same command without `-delete` first** and check the
list:

```bash run
find data/project -name "*.tmp"
```

```bash run
find data/project -name "*.tmp" -delete
find data/project -name "*.tmp" | wc -l
```

Typical clean-ups: `find . -name "*.log" -mtime +30 -delete` (logs older than a month),
`find scratch/ -type d -empty -delete` (empty folders).

## xargs

`xargs` turns lines of input into arguments for a command. It connects any command that *prints names*
to any command that *needs names*:

```bash run
ls data/weather/*.csv | xargs wc -l
```

```bash run
find data -name "*.fasta" | xargs grep -h ">" | wc -l
```

### Useful options

| option | does |
|---|---|
| `-n 1` | one argument per command |
| `-I {}` | put each item where `{}` appears |
| `-P 4` | run up to 4 commands at the same time (lesson 27) |
| `-0` | items separated by null characters (with `find -print0`) |
| `-t` | print each command before running it |
| `-r` | do nothing if the input is empty (GNU) |

```bash run
printf "alpha\nbravo\n" | xargs -I {} echo "processing station_{}.csv"
```

```bash run
ls data/sequences | head -3 | xargs -t -n 1 basename -s .fasta
```

Making a copy of each FASTA file with a new extension:

```bash run
mkdir -p fa_copies
find data/sequences -name "*.fasta" | xargs -I {} cp {} fa_copies/
ls fa_copies
```

## File names with spaces

By default xargs splits input on spaces, so a name like `draft report.docx` breaks into two:

```bash run
find data/project -name "*report*" | xargs ls -l
```

The fix: `find -print0` separates names with an invisible null character, which cannot appear in a file
name, and `xargs -0` reads them that way:

```bash run
find data/project -name "*report*" -print0 | xargs -0 ls -l
```

**Rule of thumb:** use `find ... -print0 | xargs -0 ...` or `find ... -exec ... +`, never plain
`find | xargs` on folders you do not control.

## find with a loop

For several steps per file, a `while read` loop (lesson 16) is clearer:

```bash run
find data/sequences -name "*.fasta" -print0 | while IFS= read -r -d '' f; do
    n=$(grep -c ">" "$f")
    echo "$(basename "$f"): $n sequences"
done
```

## locate: fast name search

`locate name` searches a database of every file on the system, which is far faster than `find /`. The
database is updated daily, so very new files are missing (`sudo updatedb` refreshes it). It may need
installing (`sudo apt install plocate`).

## Summary

| task | command |
|---|---|
| by name | `find dir -name "*.csv"` |
| files only, folders only | `-type f`, `-type d` |
| big, recent, empty | `-size +100M`, `-mtime -7`, `-empty` |
| depth | `-maxdepth 1` |
| run a command | `-exec cmd {} +` |
| delete (check first!) | `-delete` |
| names to arguments | `\| xargs cmd`, `xargs -I {} cmd {}` |
| safe with spaces | `find -print0 \| xargs -0` |

## Further reading

- [GNU findutils manual](https://www.gnu.org/software/findutils/manual/html_mono/find.html)
- [Using find (Greg's wiki)](https://mywiki.wooledge.org/UsingFind)
