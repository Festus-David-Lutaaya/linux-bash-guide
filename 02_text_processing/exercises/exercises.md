# Level 2 exercises: text processing

Covers lessons 06 to 12. Work in `~/course`. Each task can be solved with a single pipeline; several
have more than one good answer. [Solutions](solutions.md).

**Logs**

1. In `data/logs/pipeline.log`, count the ERROR lines for each pipeline step (`qc`, `trim`, `align`,
   `count`). Consider only lines that mention a step.

2. In `data/logs/access.log`, list the five most requested paths with their counts.

3. Count the requests for each HTTP status code (the number after the quoted request).

4. Which hour of the day had the most requests? (Timestamps look like `[14/Mar/2025:06:00:20 +0300]`.)

5. Save every request that took longer than 2 seconds (the last field) to `slow_requests.log`, and
   report how many there were and which paths they were for.

**Tables**

6. Using awk, compute the percentage of positive results for each site in `data/samples.csv`, counting
   only samples that have a result. Sort by percentage, highest first.

7. Combine `data/samples.csv` and `data/samples_2025.csv` into `all_samples.csv`, with the header only
   once. Check the number of lines.

8. Convert `data/sites.tsv` into a CSV file in which `Lab-1` becomes `LAB01` (and so on).

9. For `data/weather/station_bravo.csv`, compute the total rain for each month of 2025.

10. In `data/variants.tsv`, keep variants with quality ≥ 30 and depth ≥ 20. Count them by `effect`,
    then list the three genes with the most `stop_gained` or `frameshift` variants among them.

**Sequences and files**

11. For each FASTA file in `data/sequences`, print the file name, the number of sequences and the total
    number of bases.

12. Find every file under `data` larger than 100 kB, and every `.tmp` file. Delete the `.tmp` files
    safely.

13. Pack `data/weather` into `weather_backup.tar.gz`, list its contents, extract it into `restore/`, and
    prove the extracted files are identical to the originals.

14. Extract every email address in `data/messy/emails.txt` and reduce each to its domain name
    (`example.org`, ...), without duplicates.
