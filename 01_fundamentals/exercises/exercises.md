# Level 1 exercises: fundamentals

Covers lessons 00 to 05. Work in `~/course` (run `bash setup_workspace.sh --reset` from the repository
for a clean start). Try each task before looking at [the solutions](solutions.md).

1. Print the folder you are in. Then list `data/` in long format with readable sizes, largest first.

2. Using wildcards, count how many FASTA files are in `data/sequences` and how many weather files are in
   `data/weather`.

3. With **one** `mkdir` command, create this structure, then display it with `tree`:

   ```text
   practice/
   ├── docs
   ├── raw
   ├── results
   │   └── figures
   └── scripts
   ```

4. Copy all five weather files into `practice/raw`. Then rename `station_alpha.csv` there to
   `alpha_2025.csv`.

5. Show the first 3 and the last 3 lines of `data/samples_2025.csv`. How many sample records does it
   contain (not counting the header)?

6. Which read file in `data/reads` is the largest, and how big is it?

7. Print only lines 2 to 5 of `data/logs/pipeline.log`, using `head` and `tail` together.

8. How many reads are in `data/reads/sample_07.fastq.gz`? (A FASTQ file has four lines per read.)

9. Make `practice/raw` read-only so files cannot be added or deleted in it. Show that deleting a file
   now fails. Then give back write permission.

10. Create a file `reads.sha256` with SHA-256 checksums of all read files, then verify them.

11. Without opening the manual, find out what `ls -R` does using `--help` and `grep`.

12. Which files in `data/project` (including subfolders) end in `.csv`? Use a recursive wildcard.
