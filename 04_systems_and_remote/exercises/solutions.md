# Level 4 solutions: systems, remote work and deployment

[Exercises](exercises.md). One possible solution for each.

**1.**

```bash
start=$SECONDS
sleep 20 & p20=$!
sleep 30 & p30=$!
sleep 40 & p40=$!
jobs
kill "$p30"
wait "$p20" "$p40"
echo "finished after $(( SECONDS - start )) seconds"
```
```text
[1]   Running                 sleep 20 &
[2]-  Running                 sleep 30 &
[3]+  Running                 sleep 40 &
finished after 40 seconds
```

The total is about 40 seconds: the longest remaining job.

**2.**

```bash
/usr/bin/time -v sort -t$'\t' -k5,5 -g -r data/variants.tsv > sorted_variants.tsv 2> time.txt
grep -E "Elapsed|Maximum resident" time.txt
head -3 sorted_variants.tsv
```
```text
	Elapsed (wall clock) time (h:mm:ss or m:ss): 0:00.00
	Maximum resident set size (kbytes): 3492
chr5	57572802	C	A	98.7	114	BRCA2	intron
chr11	85403746	C	G	98.7	71	TP53	intron
chr19	34308753	C	T	98.5	155	HBB	synonymous
```

`-g` sorts general numbers including decimals; the header line ends up wherever its text sorts, so
for a clean result keep it separate: `(head -1 f; tail -n +2 f | sort ...)`.

**3.**

```bash
cat >> ~/.bashrc << 'EOF'
alias reads='ls -lh ~/course/data/reads'
nreads() { echo $(( $(zcat "$1" | wc -l) / 4 )); }
EOF
shopt -s expand_aliases
eval "$(tail -2 ~/.bashrc)"
reads | head -3
nreads data/reads/sample_10.fastq.gz
```
```text
total 3.8M
-rw-r--r-- 1 learner learner 387K Dec  7 20:19 sample_01.fastq.gz
-rw-r--r-- 1 learner learner 428K Dec  7 20:19 sample_02.fastq.gz
1974
```

In an interactive terminal, `source ~/.bashrc` loads them.

**4.**

```bash
mkdir -p ~/.ssh && chmod 700 ~/.ssh
cat >> ~/.ssh/config << 'EOF'
Host cluster
    HostName login.hpc.example.org
    User learner
    ProxyJump gateway.example.org
    IdentityFile ~/.ssh/id_ed25519
    ServerAliveInterval 60
EOF
chmod 600 ~/.ssh/config
ssh -G cluster 2>/dev/null | grep -E "^(hostname|user|proxyjump|serveraliveinterval) "
```
```text
user learner
hostname login.hpc.example.org
serveraliveinterval 60
proxyjump gateway.example.org
```

**5.** *(written)*

```bash
ssh-copy-id cluster
rsync -avzP cluster:~/project/results/ results/
ssh -N -L 8890:localhost:8890 cluster
```

**6.**

```bash
mkdir -p practice
cp scripts/fastq_stats.sh practice/
cp scripts/template.sh practice/
cd practice
git init -q
git config user.name "Learner Example"; git config user.email "learner@example.org"
echo "*.tsv" > .gitignore
git add .gitignore fastq_stats.sh
git commit -q -m "Add FASTQ statistics script"
git add template.sh
git commit -q -m "Add script template"
git log --oneline
git tag v0.1
git tag
cd ~/course
```
```text
1398368 Add script template
75db459 Add FASTQ statistics script
v0.1
```

**7.** *(written)*

```text
30 6 * * 1-5  /home/learner/bin/backup_results.sh >> /home/learner/logs/backup.log 2>&1
```

Common reasons for failure in cron: `PATH` is minimal, so programs in `~/bin`, conda environments or
modules are not found; `.bashrc` is not read; the working folder is the home folder, so relative paths
break; and output not redirected is lost.

**8.**

```bash
flock -n /tmp/ex8.lock sleep 3 &
sleep 0.5
flock -n /tmp/ex8.lock echo "second copy ran" || echo "second copy refused: lock held"
wait
```
```text
second copy refused: lock held
```

**9.**

```bash
make --no-print-directory -C scripts/readqc install PREFIX="$HOME/.local" | tail -1
"$HOME/.local/bin/readqc" data/reads/sample_09.fastq.gz data/reads/sample_1[0-2].fastq.gz | column -t
make --no-print-directory -C scripts/readqc uninstall PREFIX="$HOME/.local" | tail -1
```
```text
installed readqc 1.0.0 in /home/learner/.local
sample     reads  mean_length  pct_adapter  status
sample_09  2650   140.6        7.74         ok
sample_10  1974   141.0        8.36         low
sample_11  1774   141.9        8.17         low
sample_12  2617   140.7        7.57         ok
removed readqc from /home/learner/.local
```

readqc flags samples 10 and 11 for having fewer than 2,000 reads. It does not look at base quality, so
it cannot see that sample 11's reads are also of poor quality; `fastq_stats.sh` (level 5) does.

**10.**

```bash
root="$HOME/apps/hello"
for v in 1 2; do
    mkdir -p "$root/releases/v$v"
    printf '#!/usr/bin/env bash\necho "version %s"\n' "$v" > "$root/releases/v$v/hello"
    chmod 755 "$root/releases/v$v/hello"
done
ln -sfn "$root/releases/v2" "$root/current" && "$root/current/hello"
ln -sfn "$root/releases/v1" "$root/current" && "$root/current/hello"
```
```text
version 2
version 1
```
