# 09 · Editing text streams: sed

**You will learn:** how to find and replace text with `sed`, edit files in place safely, select lines by
number or pattern, delete and insert lines, and use capture groups to rearrange text.

`sed` (stream editor) reads text line by line, applies editing commands, and prints the result. The
original file is not changed unless you ask.

## Substitution: s

`s/old/new/` replaces the **first** match on each line; add `g` to replace **all** matches:

```bash
echo "blood blood blood" | sed 's/blood/serum/'
echo "blood blood blood" | sed 's/blood/serum/g'
```
```text
serum blood blood
serum serum serum
```

```bash
sed 's/,/\t/g' data/samples.csv | head -3
```
```text
sample_id	site	collected	type	result	ct_value
S0001	South	2024-11-26	urine	negative	
S0002	South	2024-07-11	swab	negative	
```

### Flags

| flag | does |
|---|---|
| `g` | every match on the line |
| `2` | only the 2nd match |
| `I` | ignore case (GNU sed) |
| `p` | print the line if a substitution was made (with `-n`) |

```bash
echo "a,b,c,d" | sed 's/,/;/2'
echo "Positive positive POSITIVE" | sed 's/positive/pos/Ig'
```
```text
a,b;c,d
pos pos pos
```

### Other delimiters

When the text contains slashes, such as paths, any character can be the delimiter:

```bash
sed 's|/srv/data|/home/learner/data|' data/messy/config.ini
```
```text
[server]
host = 10.0.1.20
port = 8080

[paths]
data = /home/learner/data
output = /srv/output
```

### Regular expressions

sed uses the same regular expressions as grep. `-E` turns on extended ones:

```bash
echo "sample_1 sample_22 sample_333" | sed -E 's/[0-9]+/N/g'
echo "   indented line   " | sed -E 's/^ +//; s/ +$//' | cat -A
```
```text
sample_N sample_N sample_N
indented line$
```

The second command removes leading and trailing spaces; `cat -A` shows the line now ends right after
the text. Two commands are separated by `;`.

## Capture groups

Brackets capture part of the match; `\1`, `\2` insert it again. This rearranges text:

```bash
echo "2025-03-14" | sed -E 's/([0-9]{4})-([0-9]{2})-([0-9]{2})/\3\/\2\/\1/'
```
```text
14/03/2025
```

Turning sample IDs `S0001` into `SAMPLE-0001`:

```bash
head -3 data/samples.csv | sed -E 's/^S([0-9]+)/SAMPLE-\1/'
```
```text
sample_id,site,collected,type,result,ct_value
SAMPLE-0001,South,2024-11-26,urine,negative,
SAMPLE-0002,South,2024-07-11,swab,negative,
```

Shortening FASTA headers to just the name:

```bash
head -1 data/sequences/geneA.fasta
sed -E 's/^>([^ ]+) .*/>\1/' data/sequences/geneA.fasta | grep ">"
```
```text
>geneA_variant1 length=946 source=simulated
>geneA_variant1
>geneA_variant2
>geneA_variant3
>geneA_variant4
```

`[^ ]+` means "one or more characters that are not a space". `&` in the replacement stands for the
whole match:

```bash
echo "geneA geneB" | sed -E 's/gene[A-Z]/[&]/g'
```
```text
[geneA] [geneB]
```

## Choosing lines: addresses

Put a line number or pattern before a command to apply it only to those lines.

| address | lines |
|---|---|
| `5` | line 5 |
| `$` | the last line |
| `2,10` | lines 2 to 10 |
| `/pattern/` | lines matching the pattern |
| `/start/,/end/` | from a line matching start to a line matching end |
| `1~3` | every 3rd line from line 1 (GNU sed) |
| `!` after an address | all lines **except** those |

### Printing: -n and p

`-n` turns off automatic printing; `p` prints selected lines. Together they act like a precise `head`
or `grep`:

```bash
sed -n '2,4p' data/samples.csv
```
```text
S0001,South,2024-11-26,urine,negative,
S0002,South,2024-07-11,swab,negative,
S0003,North,2024-04-18,stool,positive,16.5
```

```bash
sed -n '/\[ERROR\]/p' data/logs/pipeline.log | head -3
```
```text
2025-03-14 08:05:36 [ERROR] failed to open sample_06.fastq.gz
2025-03-14 08:36:54 [ERROR] failed to open sample_04.fastq.gz
2025-03-14 08:42:07 [ERROR] failed to open sample_07.fastq.gz
```

```bash
sed -n '/\[server\]/,/^$/p' data/messy/config.ini
```
```text
[server]
host = 10.0.1.20
port = 8080
```

That prints the `[server]` section of a config file, up to the next blank line.

Every 4th line starting at line 2 is the sequence in a FASTQ file:

```bash
zcat data/reads/sample_01.fastq.gz | sed -n '2~4p' | head -3 | cut -c1-60
```
```text
TTTTAGTTAGAAGCTGGCCCACTTCGAAGAACTTCCGCCCCGTTACACAGTAGTAGCACT
CGCCAGTTCCTGCTTCTTTGGGAGGAGCGTCCACAGCTCTTCGAGATTTCACCTAGCAGA
TCTCTAAAACTCCACCTCACTCAACACTTCGTCGGGATCTCAGGAGGATACCTTGTTCAG
```

### Deleting: d

```bash
sed '1d' data/samples.csv | head -2
sed '/^$/d' data/messy/config.ini
```
```text
S0001,South,2024-11-26,urine,negative,
S0002,South,2024-07-11,swab,negative,
[server]
host = 10.0.1.20
port = 8080
[paths]
data = /srv/data
output = /srv/output
```

The first command removes the header; the second removes blank lines. Removing comment lines and
blank lines from a config file is a classic:

```bash
sed -E '/^\s*#/d; /^\s*$/d' settings.conf
```

### Substituting only on some lines

```bash
sed '/^\[paths\]/,/^$/ s/srv/data2/' data/messy/config.ini
```
```text
[server]
host = 10.0.1.20
port = 8080

[paths]
data = /data2/data
output = /data2/output
```

Only lines in the `[paths]` section were changed.

## Inserting and appending lines

| command | does |
|---|---|
| `i\text` | insert text before the line |
| `a\text` | append text after the line |
| `c\text` | replace the line |

```bash
sed '1i # exported from the sample register' data/sites.tsv | head -3
sed '$a END' data/sites.tsv | tail -2
```
```text
# exported from the sample register
site	region	lab	latitude	longitude
East	Eastern	Lab-3	0.45	33.20
West	Western	Lab-4	0.67	30.27
END
```

## Editing files in place: -i

`-i` changes the file itself. **Always test without `-i` first**, then add it. `-i.bak` keeps a backup
copy of the original:

```bash
cp data/messy/windows_export.csv export.csv
cat -A export.csv | head -2
sed -i.bak 's/\r$//' export.csv
cat -A export.csv | head -2
ls export.csv*
```
```text
id,name,score^M$
1,alpha,12^M$
id,name,score$
1,alpha,12$
export.csv
export.csv.bak
```

That removed Windows line endings (lesson 03). `dos2unix file` does the same job, if installed.

Changing a setting in place:

```bash
cp data/messy/config.ini my_config.ini
sed -i 's/^port = .*/port = 9090/' my_config.ini
grep port my_config.ini
```
```text
port = 9090
```

On macOS, the built-in sed needs `sed -i ''` (an empty backup suffix); GNU sed (Linux) does not.

## Several commands

```bash
sed -e 's/negative/NEG/' -e 's/positive/POS/' -e '1d' data/samples.csv | head -3
```
```text
S0001,South,2024-11-26,urine,NEG,
S0002,South,2024-07-11,swab,NEG,
S0003,North,2024-04-18,stool,POS,16.5
```

Longer edits can go in a file and run with `sed -f edits.sed data.csv`.

## When to use sed

sed is ideal for substitutions, deleting or extracting lines, and quick fixes to files. For anything that
needs arithmetic, columns or remembering values between lines, use awk (next lesson).

## Summary

| task | command |
|---|---|
| replace first / all | `sed 's/a/b/'`, `sed 's/a/b/g'` |
| other delimiter | `sed 's\|/old/path\|/new/path\|'` |
| capture groups | `sed -E 's/(x)(y)/\2\1/'` |
| print lines 2-5 | `sed -n '2,5p'` |
| delete header, blank lines | `sed '1d'`, `sed '/^$/d'` |
| edit in place with backup | `sed -i.bak '...' file` |
| remove Windows line endings | `sed -i 's/\r$//' file` |

## Further reading

- [GNU sed manual](https://www.gnu.org/software/sed/manual/sed.html)
- [sed one-liners explained](https://catonmat.net/sed-one-liners-explained-part-one)

---

[← 08 text tools](../02_text_processing/08_text_tools.md) · [course home](../README.md) · [10 awk →](../02_text_processing/10_awk.md)
