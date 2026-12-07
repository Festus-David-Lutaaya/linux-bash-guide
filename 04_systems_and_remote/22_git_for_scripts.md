# 22 · Version control with git

**You will learn:** how to keep your scripts and analysis code in git: recording changes, seeing what
changed, undoing mistakes, ignoring data files, working on branches, and publishing to GitHub.

Git records snapshots of a folder (a **repository**) over time. You can see what changed, when and why,
return to any earlier version, and share the project. For scripts that run analyses, it answers the
question "which version of the code produced this result?"

## One-time setup

```bash
git config --global user.name "Learner Example"
git config --global user.email "learner@example.org"
git config --global init.defaultBranch main
git config --global --list
```
```text
user.name=Learner Example
user.email=learner@example.org
init.defaultbranch=main
```

Use your real name and the email of your GitHub account.

## Starting a repository

```bash
mkdir -p ~/projects/read-qc && cd ~/projects/read-qc
git init
mkdir -p scripts data results
cp ~/course/scripts/template.sh scripts/count_column.sh
echo "# Read QC project" > README.md
git status
```
```text
Initialized empty Git repository in /home/learner/projects/read-qc/.git/
On branch main

No commits yet

Untracked files:
  (use "git add <file>..." to include in what will be committed)
	README.md
	scripts/

nothing added to commit but untracked files present (use "git add" to track)
```

`git status` is the command you will type most. Here it shows **untracked** files: git sees them but is
not recording them yet.

## The basic cycle: add and commit

```text
working folder  --git add-->  staging area  --git commit-->  history
```

`git add` chooses which changes go into the next snapshot; `git commit` saves the snapshot with a
message.

```bash
cd ~/projects/read-qc
git add README.md scripts/count_column.sh
git commit -m "Add README and column-count script"
git status
```
```text
[main (root-commit) e1ba4f9] Add README and column-count script
 2 files changed, 68 insertions(+)
 create mode 100644 README.md
 create mode 100755 scripts/count_column.sh
On branch main
nothing to commit, working tree clean
```

Make a change and look at it before committing:

```bash
cd ~/projects/read-qc
sed -i 's/^column=4$/column=2/' scripts/count_column.sh
echo "Counts values in sample tables." >> README.md
git status --short
git diff
```
```text
 M README.md
 M scripts/count_column.sh
diff --git a/README.md b/README.md
index cc61084..731309f 100644
--- a/README.md
+++ b/README.md
@@ -1 +1,2 @@
 # Read QC project
+Counts values in sample tables.
diff --git a/scripts/count_column.sh b/scripts/count_column.sh
index e95e5ce..cef1563 100755
--- a/scripts/count_column.sh
+++ b/scripts/count_column.sh
@@ -32,7 +32,7 @@ EOF
 # ---------------------------------------------------------------- options
 input=""
 output=""
-column=4
+column=2
 
 while getopts ":i:o:c:h" opt; do
     case "$opt" in
```

`git diff` shows unstaged changes line by line: `-` removed, `+` added.

```bash
cd ~/projects/read-qc
git add -A
git commit -m "Default to the site column; describe the project"
git log --oneline
```
```text
[main eeadc03] Default to the site column; describe the project
 2 files changed, 2 insertions(+), 1 deletion(-)
eeadc03 Default to the site column; describe the project
e1ba4f9 Add README and column-count script
```

**Good commit messages** say *why* in the imperative ("Fix header handling", "Add trimming step"), and
each commit holds one logical change.

## Ignoring files: .gitignore

Large data, results that scripts can regenerate, temporary files and secrets should not go into git:

```bash
cd ~/projects/read-qc
cat > .gitignore << 'EOF'
# data and outputs: too big, and reproducible from the scripts
data/
results/
*.fastq.gz
*.bam

# temporary and system files
*.tmp
*.log
.DS_Store

# never commit secrets
.env
EOF
touch data/sample_01.fastq.gz results/run.log notes.tmp
git status --short
```
```text
?? .gitignore
```

Only `.gitignore` itself appears as new; the ignored files are invisible to git.

```bash
cd ~/projects/read-qc
git add .gitignore && git commit -q -m "Ignore data, results and temporary files"
git log --oneline
```
```text
4f6e951 Ignore data, results and temporary files
eeadc03 Default to the site column; describe the project
e1ba4f9 Add README and column-count script
```

## Looking at history

```bash
cd ~/projects/read-qc
git log --stat --format="%h %an %ad%n    %s" --date=short | head -12
```
```text
4f6e951 Learner Example 2026-12-07
    Ignore data, results and temporary files

 .gitignore | 13 +++++++++++++
 1 file changed, 13 insertions(+)
eeadc03 Learner Example 2026-12-07
    Default to the site column; describe the project

 README.md               | 1 +
 scripts/count_column.sh | 2 +-
 2 files changed, 2 insertions(+), 1 deletion(-)
e1ba4f9 Learner Example 2026-12-07
```

```bash
cd ~/projects/read-qc
git show --stat HEAD~1 | head -8
git diff HEAD~2 HEAD -- scripts/count_column.sh
```
```text
commit eeadc03b1c721a15ebfc413a309d83f0beb3adbb
Author: Learner Example <learner@example.org>
Date:   Mon Dec 7 20:49:59 2026 +0300

    Default to the site column; describe the project

 README.md               | 1 +
 scripts/count_column.sh | 2 +-
diff --git a/scripts/count_column.sh b/scripts/count_column.sh
index e95e5ce..cef1563 100755
--- a/scripts/count_column.sh
+++ b/scripts/count_column.sh
@@ -32,7 +32,7 @@ EOF
 # ---------------------------------------------------------------- options
 input=""
 output=""
-column=4
+column=2
 
 while getopts ":i:o:c:h" opt; do
     case "$opt" in
```

`HEAD` is the latest commit; `HEAD~1` the one before. `git blame file` shows which commit last changed
each line.

## Undoing things

| situation | command |
|---|---|
| discard changes to a file (not yet staged) | `git restore file` |
| unstage a file (keep the changes) | `git restore --staged file` |
| fix the last commit's message or add a forgotten file | `git commit --amend` |
| see a file as it was | `git show HEAD~2:path/to/file` |
| undo a commit that is already shared | `git revert <commit>` (adds a new commit that reverses it) |

```bash
cd ~/projects/read-qc
echo "accidental edit" >> scripts/count_column.sh
git status --short
git restore scripts/count_column.sh
git status --short && echo "clean again"
```
```text
 M scripts/count_column.sh
clean again
```

## Branches

A branch lets you try something without disturbing the working version:

```bash
cd ~/projects/read-qc
git switch -c add-gzip-support
echo '# TODO: accept .csv.gz input' >> scripts/count_column.sh
git commit -q -am "Note gzip support to add"
git log --oneline --all --graph
```
```text
Switched to a new branch 'add-gzip-support'
* 499a7ae Note gzip support to add
* 4f6e951 Ignore data, results and temporary files
* eeadc03 Default to the site column; describe the project
* e1ba4f9 Add README and column-count script
```

```bash
cd ~/projects/read-qc
git switch main
git merge add-gzip-support
git branch -d add-gzip-support
git log --oneline
```
```text
Switched to branch 'main'
Updating 4f6e951..499a7ae
Fast-forward
 scripts/count_column.sh | 1 +
 1 file changed, 1 insertion(+)
Deleted branch add-gzip-support (was 499a7ae).
499a7ae Note gzip support to add
4f6e951 Ignore data, results and temporary files
eeadc03 Default to the site column; describe the project
e1ba4f9 Add README and column-count script
```

`git switch name` moves between branches; `git merge` brings a branch's commits into the current one.
When two branches change the same lines, git stops with a **merge conflict**: edit the file to keep the
right version (between the `<<<<<<<` and `>>>>>>>` markers), then `git add` and `git commit`.

## Tags: marking versions

A tag names a commit, for example the version used for a paper or a production run (lesson 24):

```bash
cd ~/projects/read-qc
git tag -a v1.0 -m "Version used for the March 2025 analysis"
git tag
git describe --tags
```
```text
v1.0
v1.0
```

## GitHub and other remotes

A **remote** is a copy of the repository on a server such as GitHub, GitLab or Bitbucket. The
commands below need a network connection and an account.

```bash
# create an empty repository on GitHub first, or with the GitHub CLI:
gh repo create read-qc --private --source=. --remote=origin

# or connect an existing one by URL
git remote add origin git@github.com:your-name/read-qc.git

git push -u origin main          # first push; later just: git push
git push --tags                  # push tags
git pull                         # get changes made elsewhere
git clone git@github.com:your-name/read-qc.git    # copy a repository to a new machine
```

The `git@github.com:` form uses your SSH key (lesson 21); add the public key to GitHub under
*Settings → SSH and GPG keys*.

### A daily routine

```bash
git pull                     # start from the latest version
# ... edit ...
git status
git diff
git add -A
git commit -m "Describe the change"
git push
```

## Summary

| task | command |
|---|---|
| start | `git init`, `git clone URL` |
| status, changes | `git status`, `git diff` |
| save a snapshot | `git add -A`, `git commit -m "message"` |
| history | `git log --oneline`, `git show`, `git blame` |
| ignore files | `.gitignore` |
| undo | `git restore`, `git commit --amend`, `git revert` |
| branches | `git switch -c name`, `git switch main`, `git merge name` |
| versions | `git tag -a v1.0 -m "..."` |
| share | `git remote add origin URL`, `git push`, `git pull` |

## Further reading

- [Version control with git (Software Carpentry)](https://swcarpentry.github.io/git-novice/)
- [Pro Git book](https://git-scm.com/book/en/v2)
- [GitHub docs: getting started](https://docs.github.com/en/get-started)
- [A collection of .gitignore templates](https://github.com/github/gitignore)

---

[← 21 remote work ssh](../04_systems_and_remote/21_remote_work_ssh.md) · [course home](../README.md) · [23 automation and scheduling →](../04_systems_and_remote/23_automation_and_scheduling.md)
