# 06 · Redirection and pipes

**You will learn:** where a command's output goes and how to send it to files; how to keep errors
separate; how to chain commands with pipes; and several ways to feed text into commands. This is the
idea that makes the shell powerful: small tools combined into pipelines.

## Three streams

Every command has three standard streams:

| stream | number | default | carries |
|---|---|---|---|
| standard input (stdin) | 0 | the keyboard | data going in |
| standard output (stdout) | 1 | the screen | normal results |
| standard error (stderr) | 2 | the screen | error and progress messages |

Both outputs appear on the screen, but they are separate channels, so you can send them to different
places.

## Output to a file: > and >>

`>` sends standard output to a file, **replacing** its contents. `>>` **appends** to the end.

```bash
ls data/sequences > gene_files.txt
cat gene_files.txt
```
```text
geneA.fasta
geneB.fasta
geneC.fasta
geneD.fasta
geneE.fasta
geneF.fasta
```

```bash
echo "extra line" >> gene_files.txt
tail -2 gene_files.txt
```
```text
geneF.fasta
extra line
```

```bash
echo "start again" > gene_files.txt
cat gene_files.txt
```
```text
start again
```

`>` empties the file before the command even runs. **`sort file > file` destroys the file**: write to a
new file, then rename it.

Turning on `noclobber` makes `>` refuse to overwrite an existing file; `>|` then forces it:

```bash
set -o noclobber
echo "test" > gene_files.txt
set +o noclobber
```
```text
bash: gene_files.txt: cannot overwrite existing file
```

## Errors to a file: 2>

```bash
ls data/samples.csv data/missing.csv
```
```text
ls: cannot access 'data/missing.csv': No such file or directory
data/samples.csv
```

The first line is standard output, the second is standard error. Redirect them separately:

```bash
ls data/samples.csv data/missing.csv > found.txt 2> errors.txt
echo "--- found.txt"; cat found.txt
echo "--- errors.txt"; cat errors.txt
```
```text
--- found.txt
data/samples.csv
--- errors.txt
ls: cannot access 'data/missing.csv': No such file or directory
```

| syntax | does |
|---|---|
| `2> file` | errors to a file |
| `2>> file` | append errors |
| `> file 2>&1` | both streams to the same file (order matters: `>` first) |
| `&> file` | both streams to the same file (Bash shortcut) |
| `2> /dev/null` | throw errors away |
| `> /dev/null` | throw normal output away |

`/dev/null` is a special file that discards everything written to it:

```bash
ls data/samples.csv data/missing.csv 2> /dev/null
```
```text
data/samples.csv
```

```bash
ls data/samples.csv data/missing.csv &> all_output.txt
cat all_output.txt
```
```text
ls: cannot access 'data/missing.csv': No such file or directory
data/samples.csv
```

Long-running programs often write progress to stderr. Keeping a log of both streams is standard
practice: `my_pipeline.sh > run.log 2>&1`.

## Input from a file: <

`<` feeds a file to a command's standard input:

```bash
wc -l < data/samples.csv
wc -l data/samples.csv
```
```text
241
241 data/samples.csv
```

When `wc` reads from standard input it does not know the file name, so it prints only the number,
which is handy in scripts.

## Pipes: |

A pipe sends one command's standard output straight into the next command's standard input. No
temporary files needed.

```bash
ls data/reads | wc -l
```
```text
12
```

```bash
cut -d, -f2 data/samples.csv | sort | uniq -c
```
```text
     41 East
     88 North
     70 South
     41 West
      1 site
```

Read it from left to right: take column 2 (site) of the samples file, sort the names, then count each
group. `cut`, `sort` and `uniq` are covered in lesson 08; the point here is the chaining.

Pipelines can be as long as needed. Most common sample types among positive samples:

```bash
grep positive data/samples.csv | cut -d, -f4 | sort | uniq -c | sort -rn
```
```text
     34 swab
     15 blood
      5 urine
      4 stool
```

**Pipes stream data.** Each command starts working as soon as the first lines arrive, so pipelines
handle files far larger than memory:

```bash
zcat data/reads/*.fastq.gz | wc -l
```
```text
105128
```

That decompressed all twelve files and counted their lines without writing anything to disk.

Errors (stderr) do **not** go through a pipe. To send them too, use `2>&1 |` or the shortcut `|&`.

## tee: save and see

`tee` writes its input to a file *and* passes it on, like a T-junction in a pipe:

```bash
cut -d, -f4 data/samples.csv | tail -n +2 | sort | uniq -c | tee type_counts.txt
ls -l type_counts.txt
```
```text
     84 blood
     17 stool
     97 swab
     42 urine
-rw-r--r-- 1 learner learner 55 Dec  7 20:49 type_counts.txt
```

`tee -a` appends. A common use is saving a log while watching it: `./run.sh 2>&1 | tee run.log`.

## Here documents: << and <<<

A **here document** feeds several lines of text into a command, up to an end marker. It is the usual
way for scripts to write configuration or text files:

```bash
cat > config.txt << 'EOF'
project: sample_survey
threads: 4
output: results/
EOF
cat config.txt
```
```text
project: sample_survey
threads: 4
output: results/
```

The marker (`EOF` here) can be any word. Quoting it (`'EOF'`) keeps `$` signs as plain text; without
quotes, variables inside are expanded.

A **here string** `<<<` feeds a single string:

```bash
wc -w <<< "how many words are in this sentence"
```
```text
7
```

## Command substitution: $( )

`$(command)` is replaced by the command's output, so you can use it inside another command:

```bash
echo "There are $(ls data/reads | wc -l) read files"
echo "Today is $(date +%A)"
```
```text
There are 12 read files
Today is Monday
```

```bash
mkdir "backup_$(date +%Y-%m-%d)"
ls -d backup_*
```
```text
backup_2026-12-07
```

Dated folder names like this sort correctly by date.

## Process substitution: <( )

`<(command)` makes a command's output look like a file. It lets you compare or combine outputs without
saving them first:

```bash
diff <(cut -d, -f2 data/samples.csv | sort -u) <(cut -d, -f2 data/samples_2025.csv | sort -u)
echo "exit status: $?"
```
```text
exit status: 0
```

No output from `diff` and a status of 0 means both years have exactly the same set of sites. `$?` is
the exit status of the last command (lesson 14).

```bash
paste <(cut -d, -f1 data/samples.csv | head -4) <(cut -d, -f5 data/samples.csv | head -4)
```
```text
sample_id	result
S0001	negative
S0002	negative
S0003	positive
```

## Summary

| syntax | does |
|---|---|
| `>`, `>>` | output to a file: replace, append |
| `2>`, `&>`, `2>&1` | errors to a file; both streams |
| `/dev/null` | discard |
| `<` | input from a file |
| `a \| b` | output of a into input of b |
| `tee file` | save and pass on |
| `<< EOF`, `<<<` | here document, here string |
| `$(cmd)` | insert a command's output |
| `<(cmd)` | treat a command's output as a file |

## Further reading

- [Pipes and filters (Software Carpentry)](https://swcarpentry.github.io/shell-novice/04-pipefilter.html)
- [Bash manual: redirections](https://www.gnu.org/software/bash/manual/html_node/Redirections.html)

---

[← 05 permissions](../01_fundamentals/05_permissions.md) · [course home](../README.md) · [07 grep and regex →](../02_text_processing/07_grep_and_regex.md)
