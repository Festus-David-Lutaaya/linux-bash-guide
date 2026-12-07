# 07 · Searching text: grep and regular expressions

**You will learn:** how to find lines that match a pattern in one file or thousands; grep's most useful
options; and regular expressions, the pattern language shared by grep, sed, awk, Python, R and most
other tools.

## Basic searching

`grep pattern file` prints every line that contains the pattern:

```bash
grep ERROR data/logs/pipeline.log | head -5
```
```text
2025-03-14 08:05:36 [ERROR] failed to open sample_06.fastq.gz
2025-03-14 08:36:54 [ERROR] failed to open sample_04.fastq.gz
2025-03-14 08:42:07 [ERROR] failed to open sample_07.fastq.gz
2025-03-14 08:47:15 [ERROR] step align exited with code 1
2025-03-14 09:07:33 [ERROR] out of memory in step qc
```

```bash
grep geneC data/sequences/*.fasta | head -3
```
```text
data/sequences/geneC.fasta:>geneC_variant1 length=468 source=simulated
data/sequences/geneC.fasta:>geneC_variant2 length=983 source=simulated
data/sequences/geneC.fasta:>geneC_variant3 length=699 source=simulated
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

```bash
grep -c ERROR data/logs/pipeline.log
grep -c -v ERROR data/logs/pipeline.log
```
```text
62
338
```

```bash
grep -n "out of memory" data/logs/pipeline.log
```
```text
83:2025-03-14 09:07:33 [ERROR] out of memory in step qc
85:2025-03-14 09:08:24 [ERROR] out of memory in step align
86:2025-03-14 09:08:58 [ERROR] out of memory in step count
94:2025-03-14 09:14:34 [ERROR] out of memory in step align
115:2025-03-14 09:30:30 [ERROR] out of memory in step count
121:2025-03-14 09:35:59 [ERROR] out of memory in step trim
165:2025-03-14 10:10:03 [ERROR] out of memory in step qc
171:2025-03-14 10:14:58 [ERROR] out of memory in step qc
195:2025-03-14 10:32:04 [ERROR] out of memory in step align
205:2025-03-14 10:40:12 [ERROR] out of memory in step align
217:2025-03-14 10:50:47 [ERROR] out of memory in step align
218:2025-03-14 10:52:05 [ERROR] out of memory in step trim
219:2025-03-14 10:53:25 [ERROR] out of memory in step align
225:2025-03-14 10:58:40 [ERROR] out of memory in step trim
250:2025-03-14 11:21:34 [ERROR] out of memory in step qc
256:2025-03-14 11:24:26 [ERROR] out of memory in step align
265:2025-03-14 11:28:42 [ERROR] out of memory in step count
320:2025-03-14 12:16:32 [ERROR] out of memory in step align
338:2025-03-14 12:29:01 [ERROR] out of memory in step trim
342:2025-03-14 12:32:16 [ERROR] out of memory in step count
345:2025-03-14 12:34:28 [ERROR] out of memory in step qc
358:2025-03-14 12:45:12 [ERROR] out of memory in step qc
365:2025-03-14 12:49:42 [ERROR] out of memory in step count
400:2025-03-14 13:15:15 [ERROR] out of memory in step align
```

```bash
grep -i "warn" data/logs/pipeline.log | head -3
```
```text
2025-03-14 08:05:02 [WARN] disk usage above 80%
2025-03-14 08:09:11 [WARN] disk usage above 80%
2025-03-14 08:10:10 [WARN] disk usage above 80%
```

### Context around a match

When something fails, what happened just before matters:

```bash
grep -B 2 -A 1 -m 1 "out of memory" data/logs/pipeline.log
```
```text
2025-03-14 09:05:33 [INFO] wrote output for sample_09
2025-03-14 09:06:19 [INFO] loaded config
2025-03-14 09:07:33 [ERROR] out of memory in step qc
2025-03-14 09:08:03 [ERROR] step count exited with code 6
```

### Counting across many files

```bash
grep -c ">" data/sequences/*.fasta
```
```text
data/sequences/geneA.fasta:4
data/sequences/geneB.fasta:3
data/sequences/geneC.fasta:5
data/sequences/geneD.fasta:2
data/sequences/geneE.fasta:6
data/sequences/geneF.fasta:3
```

In FASTA files every sequence starts with a `>` line, so this counts sequences per file.

```bash
grep -l "variant5" data/sequences/*.fasta
```
```text
data/sequences/geneC.fasta
data/sequences/geneE.fasta
```

### Whole words

```bash
grep -c "swab" data/samples.csv
grep -w -c "positive" data/samples.csv
```
```text
97
58
```

`-w` matters when a pattern could be part of a longer word: `grep -w cat` matches *cat* but not
*category*.

### Searching compressed and nested files

```bash
zgrep -c "AGATCGGAAGAGC" data/reads/sample_01.fastq.gz
```
```text
221
```

That counts reads containing the start of a common sequencing *adapter*, a contaminant that is usually
trimmed off before analysis.

```bash
grep -r "host" data/messy/
```
```text
data/messy/config.ini:host = 10.0.1.20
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

```bash
grep -E "^>" data/sequences/geneD.fasta
```
```text
>geneD_variant1 length=729 source=simulated
>geneD_variant2 length=353 source=simulated
```

Lines that **end** with a digit (in the samples file, those with a CT value):

```bash
grep -c -E "[0-9]$" data/samples.csv
```
```text
58
```

Samples with an empty result: two commas next to each other then the end of the line:

```bash
grep -E ",,$" data/samples.csv | head -3
grep -c -E ",,$" data/samples.csv
```
```text
S0004,South,2024-04-09,urine,,
S0016,North,2024-10-20,swab,,
S0023,East,2024-10-28,swab,,
10
```

Either of two words:

```bash
grep -c -E "ERROR|WARN" data/logs/pipeline.log
```
```text
129
```

Requests that failed with any 5xx or 4xx status code. In the access log the status follows the quoted
request, so the pattern is a quote, a space, then 4 or 5 and two digits:

```bash
grep -E '" [45][0-9]{2} ' data/logs/access.log | head -3
grep -c -E '" [45][0-9]{2} ' data/logs/access.log
```
```text
10.0.7.246 - - [14/Mar/2025:06:00:20 +0300] "GET /api/samples HTTP/1.1" 500 53727 "python-requests/2.32" 0.174
10.0.0.205 - - [14/Mar/2025:06:01:37 +0300] "GET / HTTP/1.1" 403 58511 "python-requests/2.32" 0.063
10.0.7.79 - - [14/Mar/2025:06:05:40 +0300] "GET /api/sites HTTP/1.1" 500 65443 "python-requests/2.32" 0.016
429
```

Lines that contain a date in the form YYYY-MM-DD:

```bash
grep -E -c "[0-9]{4}-[0-9]{2}-[0-9]{2}" data/samples.csv
```
```text
240
```

### -o: extracting matches

`-o` prints only the part that matched, one match per line. Combined with sort and uniq, it builds
frequency tables:

```bash
grep -o -E "\[[A-Z]+\]" data/logs/pipeline.log | sort | uniq -c
```
```text
     67 [DEBUG]
     62 [ERROR]
    204 [INFO]
     67 [WARN]
```

```bash
grep -o -E "sample_[0-9]+" data/logs/pipeline.log | sort | uniq -c | sort -rn | head -5
```
```text
     12 sample_04
     11 sample_12
     11 sample_08
     11 sample_06
     11 sample_03
```

Extracting email addresses and phone numbers from free text:

```bash
cat data/messy/emails.txt
```
```text
contact: data.team@example.org
support@example.com, help@example.net
not an email: user@
admin@lab.example.org
```

```bash
grep -o -E "[A-Za-z0-9._-]+@[A-Za-z0-9.-]+\.[a-z]{2,}" data/messy/emails.txt
```
```text
data.team@example.org
support@example.com
help@example.net
admin@lab.example.org
```

```bash
grep -o -E "\+?[0-9][0-9 -]{8,}[0-9]" data/messy/phone_list.txt
```
```text
+256 700 123456
0414-555-123
0414 555 999
+256 772 000 111
```

Real-world email patterns are much more complicated; this one catches common cases, which is usually
enough for exploring data.

IP addresses in the access log, top five by number of requests:

```bash
grep -o -E "^[0-9]{1,3}(\.[0-9]{1,3}){3}" data/logs/access.log | sort | uniq -c | sort -rn | head -5
```
```text
    398 192.168.1.50
     83 10.0.9.66
     83 10.0.2.59
     79 10.0.0.224
     78 10.0.2.53
```

### Fixed strings and pattern files

When searching for text that contains special characters (`.`, `*`, `[`), use `-F` so nothing is
interpreted:

```bash
grep -c "1.50" data/logs/access.log
grep -c -F "1.50" data/logs/access.log
```
```text
413
399
```

The counts differ because, without `-F`, the `.` matches *any* character, so the regular expression
also matches text such as `1150` or `1:50` (as in a time of day), not only `1.50`. With `-F` only the
literal text counts: almost all of it the IP address `192.168.1.50`.

A list of patterns can be kept in a file, one per line:

```bash
printf "S0005\nS0042\nS0100\n" > wanted_ids.txt
grep -F -w -f wanted_ids.txt data/samples.csv
```
```text
S0005,North,2024-11-23,swab,negative,
S0042,North,2024-05-10,blood,negative,
S0100,East,2024-05-26,swab,negative,
```

This is the fast way to pull thousands of IDs out of a big file.

## grep in scripts: the exit status

grep exits with 0 if it found a match and 1 if not. `-q` (quiet) prints nothing, so grep can act as a
test:

```bash
if grep -q "out of memory" data/logs/pipeline.log; then
    echo "memory problems found: give the job more memory"
fi
```
```text
memory problems found: give the job more memory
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

---

[← 06 redirection and pipes](../02_text_processing/06_redirection_and_pipes.md) · [course home](../README.md) · [08 text tools →](../02_text_processing/08_text_tools.md)
