# Level 4 solutions: systems, remote work and deployment

[Exercises](exercises.md). One possible solution for each.

**1.**

```bash run
start=$SECONDS
sleep 20 & p20=$!
sleep 30 & p30=$!
sleep 40 & p40=$!
jobs
kill "$p30"
wait "$p20" "$p40"
echo "finished after $(( SECONDS - start )) seconds"
```

The total is about 40 seconds: the longest remaining job.

**2.**

```bash run
/usr/bin/time -v sort -t$'\t' -k5,5 -g -r data/variants.tsv > sorted_variants.tsv 2> time.txt
grep -E "Elapsed|Maximum resident" time.txt
head -3 sorted_variants.tsv
```

`-g` sorts general numbers including decimals; the header line ends up wherever its text sorts, so
for a clean result keep it separate: `(head -1 f; tail -n +2 f | sort ...)`.

**3.**

```bash run
cat >> ~/.bashrc << 'EOF'
alias reads='ls -lh ~/course/data/reads'
nreads() { echo $(( $(zcat "$1" | wc -l) / 4 )); }
EOF
shopt -s expand_aliases
eval "$(tail -2 ~/.bashrc)"
reads | head -3
nreads data/reads/sample_10.fastq.gz
```

In an interactive terminal, `source ~/.bashrc` loads them.

**4.**

```bash run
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

**5.** *(written)*

```bash
ssh-copy-id cluster
rsync -avzP cluster:~/project/results/ results/
ssh -N -L 8890:localhost:8890 cluster
```

**6.**

```bash run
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

**7.** *(written)*

```text
30 6 * * 1-5  /home/learner/bin/backup_results.sh >> /home/learner/logs/backup.log 2>&1
```

Common reasons for failure in cron: `PATH` is minimal, so programs in `~/bin`, conda environments or
modules are not found; `.bashrc` is not read; the working folder is the home folder, so relative paths
break; and output not redirected is lost.

**8.**

```bash run
flock -n /tmp/ex8.lock sleep 3 &
sleep 0.5
flock -n /tmp/ex8.lock echo "second copy ran" || echo "second copy refused: lock held"
wait
```

**9.**

```bash run
make --no-print-directory -C scripts/readqc install PREFIX="$HOME/.local" | tail -1
"$HOME/.local/bin/readqc" data/reads/sample_09.fastq.gz data/reads/sample_1[0-2].fastq.gz | column -t
make --no-print-directory -C scripts/readqc uninstall PREFIX="$HOME/.local" | tail -1
```

readqc flags samples 10 and 11 for having fewer than 2,000 reads. It does not look at base quality, so
it cannot see that sample 11's reads are also of poor quality; `fastq_stats.sh` (level 5) does.

**10.**

```bash run
root="$HOME/apps/hello"
for v in 1 2; do
    mkdir -p "$root/releases/v$v"
    printf '#!/usr/bin/env bash\necho "version %s"\n' "$v" > "$root/releases/v$v/hello"
    chmod 755 "$root/releases/v$v/hello"
done
ln -sfn "$root/releases/v2" "$root/current" && "$root/current/hello"
ln -sfn "$root/releases/v1" "$root/current" && "$root/current/hello"
```
