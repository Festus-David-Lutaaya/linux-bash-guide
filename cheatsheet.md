# Linux and Bash cheat sheet

A one-page reference for the course. Lesson numbers are in brackets.

## Moving around and files (01-05)

```bash
pwd                         # where am I
ls -lhS   ls -a   tree -L 2 # list: long, sizes, by size; hidden; as a tree
cd dir    cd ..   cd ~   cd -
mkdir -p a/{b,c}/d          # nested folders in one go
cp -r src dest   mv old new   rm -i file   rm -r dir   rmdir empty_dir
ln -s target link
cat  less  head -n 20  tail -n 20  tail -n +2  tail -f log
wc -l   file f   du -sh *   df -h
zcat  zless  zgrep          # read .gz without decompressing
diff -u a b   md5sum f   sha256sum -c list.sha256
chmod u+x f   chmod 755 f   chmod -R a-w raw/   umask
```

## Wildcards and history (04)

```bash
*  ?  [0-9]  [!a]  **        # globs (shopt -s globstar for **)
{a,b} {1..10} {01..12}       # brace expansion
Ctrl+R  !!  !$  history | grep word
cmd1 && cmd2   cmd1 || cmd2   cmd1 ; cmd2
```

## Redirection (06)

```bash
cmd > out   cmd >> out   cmd 2> err   cmd &> all   cmd > out 2>&1   cmd 2> /dev/null
cmd < in    a | b        a | tee file | b
cat > file << 'EOF' ... EOF       wc -w <<< "a string"
"$(cmd)"   <(cmd)
```

## Text processing (07-10)

```bash
grep -i -v -c -n -w -o -E -F -r -l -A2 -B2 -m1 pattern files
cut -d, -f1,3   sort -t, -k3,3n -r -u -V   uniq -c -d
sort | uniq -c | sort -rn                 # frequency table
tr 'a-z' 'A-Z'   tr -d '\r'   tr -s ' '   paste -sd,   join -t$'\t' -1 2 -2 1 a b
column -t -s,   datamash -t, -g 1 mean 2
sed 's/a/b/g'   sed -E 's/(x)(y)/\2\1/'   sed -n '2,5p'   sed '/^$/d'   sed -i.bak 's/a/b/' f
awk -F, 'NR > 1 && $5 == "x" { print $1, $3 }' f
awk -F, '{ s[$2] += $4 } END { for (k in s) print k, s[k] }' f
awk -v x="$var" '...'   awk 'NR == FNR { a[$1] = $2; next } { print $0, a[$1] }' lookup data
```

## Finding and archiving (11-12)

```bash
find dir -name "*.csv" -type f -size +10M -mtime -7 -maxdepth 2
find dir -name "*.tmp" -delete            # check without -delete first
find dir -name "*.gz" -print0 | xargs -0 cmd     find ... -exec cmd {} +
tar -czf out.tar.gz dir/   tar -tzf a.tar.gz   tar -xzf a.tar.gz -C dest/
gzip -k f   gunzip f.gz   pigz -p 8 f   zip -r out.zip dir   unzip f.zip
wget URL   curl -LO URL   scp f host:path   rsync -avzP --dry-run src/ host:dest/
```

## Variables and scripts (13-18)

```bash
x="value"   "$x"   "${x}_suffix"   ${x:-default}   ${#x}   $(( a * b ))
${f##*/}  ${f%/*}  ${f%.*}  ${f%%.*}  ${f//old/new}  ${f^^}
arr=(a b c)   "${arr[@]}"   ${#arr[@]}   arr+=(d)
#!/usr/bin/env bash        set -euo pipefail
$0 $1 $# "$@"   $?   exit 1   echo "error" >&2
[[ -f f ]] [[ -d d ]] [[ -s f ]] [[ a -nt b ]] [[ $s == *.gz ]] [[ $s =~ re ]] [[ -z $s ]]
(( n > 5 ))   [[ $n -lt 5 ]]
if ...; then ...; elif ...; then ...; else ...; fi
case "$x" in a|b) ... ;; *) ... ;; esac
for f in *.csv; do ...; done        for i in {1..5}; do ...; done
while IFS= read -r line; do ...; done < file
while IFS=, read -r a b c; do ...; done < <(tail -n +2 f.csv)
f() { local x="$1"; echo "$x"; }    source lib.sh
while getopts ":i:o:h" opt; do case $opt in i) in=$OPTARG ;; esac; done
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
bash -n s.sh   bash -x s.sh   shellcheck s.sh
```

## Processes and environment (19-20)

```bash
ps -u $USER   top   htop   pgrep -a name   kill PID   pkill -f pat   kill -9 PID
cmd &   jobs   fg   bg   Ctrl+Z   wait   nohup cmd > log 2>&1 &
tmux new -s name   Ctrl+B d   tmux attach -t name
time cmd   /usr/bin/time -v cmd   nproc   free -h   nice -n 19 cmd
export VAR=x   VAR=x cmd   echo "$PATH"   type -a cmd   source ~/.bashrc
alias ll='ls -lh'
mamba create -n env tool && mamba activate env      python3 -m venv .venv
```

## Remote, git, automation, deployment (21-24)

```bash
ssh user@host   ssh-keygen -t ed25519   ssh-copy-id user@host   ssh -N -L 8888:localhost:8888 host
git init  git status  git add -A  git commit -m "msg"  git log --oneline  git diff
git switch -c branch  git merge branch  git tag -a v1.0 -m "..."  git push  git pull
crontab -e      # m h dom mon dow command;  0 2 * * * /path/script.sh >> /path/log 2>&1
flock -n /tmp/x.lock cmd
make install PREFIX="$HOME/.local"    ln -sfn releases/1.2.0 current
systemctl --user enable --now name.timer   journalctl -u name -f
docker build -t name:1.0 .   docker run --rm -v "$PWD":/data name:1.0   apptainer exec img.sif cmd
```

## HPC and parallel (25-29)

```bash
module avail   module load tool/1.2   module list   module purge
sbatch job.sh   squeue -u $USER   scancel ID   sacct -j ID --format=JobID,State,Elapsed,MaxRSS   seff ID
srun --cpus-per-task=4 --mem=8G --time=1:00:00 --pty bash
#SBATCH --job-name=x --time=02:00:00 --cpus-per-task=8 --mem=16G --output=logs/%x_%j.out
#SBATCH --array=1-100%10            file=$(sed -n "${SLURM_ARRAY_TASK_ID}p" samples.txt)
sbatch --dependency=afterok:ID next.sh      tool --threads "$SLURM_CPUS_PER_TASK"
ls *.gz | xargs -P 4 -n 1 ./process.sh
parallel -j 4 --joblog log --resume ./process.sh {} ::: *.gz       parallel --dry-run ...
make -j 4   make -n   snakemake -n   snakemake --cores 8   snakemake --executor slurm --jobs 50
LC_ALL=C sort   sort -S 4G --parallel=8 -T /scratch/tmp
```
