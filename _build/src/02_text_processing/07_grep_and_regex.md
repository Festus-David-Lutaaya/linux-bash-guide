# 07 · Searching text: grep and regular expressions

**You will learn:** how to find lines that match a pattern in one file or thousands; grep's most useful
options; and regular expressions, the pattern language shared by grep, sed, awk, Python, R and most
other tools.

## Basic searching

`grep pattern file` prints every line that contains the pattern:

```bash run
grep ERROR data/logs/pipeline.log | head -5
```

```bash run
grep geneC data/sequences/*.fasta | head -3
```

With several files, grep shows which file each match came from.

## The most useful options

| option | does |
|---|---|
| `-i` | ignore upper and lower case |
| `-v` | invert: lines that do **not** match |
| `-c` | count matching lines |
| `-n` | show line numbers |
| `-w` | match whole words only |
| `-x` | match the whole line only |
| `-o` | print only the matching part |
| `-l` | list only the names of files that match |
| `-r` | search folders recursively |
| `-A n`, `-B n`, `-C n` | show n lines after, before, or around each match |
| `-E` | extended regular expressions |
| `-F` | fixed string: no special characters |
| `-f file` | read the patterns from a file |
| `-m n` | stop after n matches |
| `-h`, `-H` | hide, show file names |
| `--color` | highlight matches |

```bash run
grep -c ERROR data/logs/pipeline.log
grep -c -v ERROR data/logs/pipeline.log
```

```bash run
grep -n "out of memory" data/logs/pipeline.log
```

```bash run
grep -i "warn" data/logs/pipeline.log | head -3
```

### Context around a match

When something fails, what happened just before matters:

```bash run
grep -B 2 -A 1 -m 1 "out of memory" data/logs/pipeline.log
```

### Counting across many files

```bash run
grep -c ">" data/sequences/*.fasta
```

In FASTA files every sequence starts with a `>` line, so this counts sequences per file.

```bash run
grep -l "variant5" data/sequences/*.fasta
```

### Whole words

```bash run
grep -c "swab" data/samples.csv
grep -w -c "positive" data/samples.csv
```

`-w` matters when a pattern could be part of a longer word: `grep -w cat` matches *cat* but not
*category*.

### Searching compressed and nested files

```bash run
zgrep -c "AGATCGGAAGAGC" data/reads/sample_01.fastq.gz
```

That counts reads containing the start of a common sequencing *adapter*, a contaminant that is usually
trimmed off before analysis.

```bash run
grep -r "host" data/messy/
```

## Regular expressions

A **regular expression** (regex) describes a pattern of text. grep uses *basic* regular expressions
by default; `grep -E` uses *extended* ones, which need fewer backslashes. This course uses `-E`.

### Special characters

| pattern | matches |
|---|---|
| `.` | any single character |
| `^` | start of the line |
| `$` | end of the line |
| `[abc]` | one of a, b, c |
| `[a-z]`, `[0-9]` | one character in the range |
| `[^abc]` | one character that is **not** a, b or c |
| `\.` | a literal dot (backslash removes the special meaning) |
| `\b` | a word boundary |
| `\s`, `\S` | whitespace, non-whitespace (GNU grep) |

### Repetition (extended)

| pattern | means |
|---|---|
| `*` | the previous item 0 or more times |
| `+` | 1 or more times |
| `?` | 0 or 1 time (optional) |
| `{3}` | exactly 3 times |
| `{2,5}` | between 2 and 5 times |
| `{2,}` | 2 or more times |

### Groups and alternatives

| pattern | means |
|---|---|
| `a\|b` (in `-E`: `a|b`) | a or b |
| `(abc)` | a group, which can be repeated: `(ab)+` |

### Examples, step by step

Lines that **start** with a sequence name:

```bash run
grep -E "^>" data/sequences/geneD.fasta
```

Lines that **end** with a digit (in the samples file, those with a CT value):

```bash run
grep -c -E "[0-9]$" data/samples.csv
```

Samples with an empty result: two commas next to each other then the end of the line:

```bash run
grep -E ",,$" data/samples.csv | head -3
grep -c -E ",,$" data/samples.csv
```

Either of two words:

```bash run
grep -c -E "ERROR|WARN" data/logs/pipeline.log
```

Requests that failed with any 5xx or 4xx status code. In the access log the status follows the quoted
request, so the pattern is a quote, a space, then 4 or 5 and two digits:

```bash run
grep -E '" [45][0-9]{2} ' data/logs/access.log | head -3
grep -c -E '" [45][0-9]{2} ' data/logs/access.log
```

Lines that contain a date in the form YYYY-MM-DD:

```bash run
grep -E -c "[0-9]{4}-[0-9]{2}-[0-9]{2}" data/samples.csv
```

### -o: extracting matches

`-o` prints only the part that matched, one match per line. Combined with sort and uniq, it builds
frequency tables:

```bash run
grep -o -E "\[[A-Z]+\]" data/logs/pipeline.log | sort | uniq -c
```

```bash run
grep -o -E "sample_[0-9]+" data/logs/pipeline.log | sort | uniq -c | sort -rn | head -5
```

Extracting email addresses and phone numbers from free text:

```bash run
cat data/messy/emails.txt
```

```bash run
grep -o -E "[A-Za-z0-9._-]+@[A-Za-z0-9.-]+\.[a-z]{2,}" data/messy/emails.txt
```

```bash run
grep -o -E "\+?[0-9][0-9 -]{8,}[0-9]" data/messy/phone_list.txt
```

Real-world email patterns are much more complicated; this one catches common cases, which is usually
enough for exploring data.

IP addresses in the access log, top five by number of requests:

```bash run
grep -o -E "^[0-9]{1,3}(\.[0-9]{1,3}){3}" data/logs/access.log | sort | uniq -c | sort -rn | head -5
```

### Fixed strings and pattern files

When searching for text that contains special characters (`.`, `*`, `[`), use `-F` so nothing is
interpreted:

```bash run
grep -c "1.50" data/logs/access.log
grep -c -F "1.50" data/logs/access.log
```

The counts differ because, without `-F`, the `.` matches *any* character, so the regular expression
also matches text such as `1150` or `1:50` (as in a time of day), not only `1.50`. With `-F` only the
literal text counts: almost all of it the IP address `192.168.1.50`.

A list of patterns can be kept in a file, one per line:

```bash run
printf "S0005\nS0042\nS0100\n" > wanted_ids.txt
grep -F -w -f wanted_ids.txt data/samples.csv
```

This is the fast way to pull thousands of IDs out of a big file.

## grep in scripts: the exit status

grep exits with 0 if it found a match and 1 if not. `-q` (quiet) prints nothing, so grep can act as a
test:

```bash run
if grep -q "out of memory" data/logs/pipeline.log; then
    echo "memory problems found: give the job more memory"
fi
```

Lesson 15 covers `if`.

## Summary

| task | command |
|---|---|
| find lines | `grep pattern file` |
| count, invert, number | `grep -c`, `-v`, `-n` |
| context | `grep -A 2 -B 2` |
| whole words, ignore case | `grep -w`, `-i` |
| several files, folders | `grep pattern *.txt`, `grep -r pattern dir/` |
| regular expressions | `grep -E "^>|[0-9]{4}"` |
| extract matches | `grep -o -E pattern \| sort \| uniq -c` |
| literal text, list of patterns | `grep -F`, `grep -F -f list.txt` |
| compressed files | `zgrep` |

## Further reading

- [GNU grep manual](https://www.gnu.org/software/grep/manual/grep.html)
- [regex101](https://regex101.com/): test and explain regular expressions (choose the PCRE flavour for
  `grep -P`, or bear in mind small differences from POSIX)
- [Finding things (Software Carpentry)](https://swcarpentry.github.io/shell-novice/07-find.html)
