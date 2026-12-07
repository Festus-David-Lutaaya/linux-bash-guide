# Level 3 exercises: scripting

Covers lessons 13 to 18. Work in `~/course`. Put your scripts in a `practice/` folder. Run
`shellcheck` on every script you write. [Solutions](solutions.md).

1. Given `f=/home/learner/course/data/reads/sample_09.fastq.gz`, use parameter expansion only (no
   `basename` or `sed`) to print: the folder, the file name, and the sample name `sample_09`.

2. Write `practice/station_summary.sh FILE` that prints, for one weather file: the station name, the
   number of days, the total rain, and the date of the wettest day. It should print a usage message and
   exit with status 1 if not given exactly one argument, and an error if the file does not exist.

3. Using your script in a loop, create `practice/station_summary.tsv` with a header row and one line
   per station.

4. Write `practice/classify.sh` that takes any number of paths and, for each, prints whether it is a
   folder, a CSV/TSV table, compressed reads, a FASTA file, another file, or missing. Use `case`.

5. Read `data/sites.tsv` with a `while read` loop (skip the header) and print one sentence per site,
   such as `North (Northern region) is tested by Lab-1`.

6. Write a function `n_reads FILE` that prints the number of reads in a `.fastq.gz` file. Use it to
   list every sample with fewer than 2,000 reads.

7. Extend the station script with options using `getopts`: `-i FILE` (required), `-t MM` (threshold,
   default 20) to also report the number of days with at least that much rain, and `-h` for help.

8. Make the script from task 7 strict (`set -euo pipefail`), have it write its intermediate results to
   a temporary file that is always deleted with `trap`, and check it passes `shellcheck`.

9. The script below is meant to report each sample type's share of all samples, but its output is
   wrong. Find and fix the bugs (`bash -x` and `shellcheck` help).

   ```bash
   #!/usr/bin/env bash
   file=data/samples.csv
   total=$(wc -l $file)
   for type in blood swab urine stool; do
       n=$(grep -c $type $file)
       echo "$type: $(( n / total * 100 ))%"
   done
   ```
