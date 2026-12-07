# 22 · Version control with git

**You will learn:** how to keep your scripts and analysis code in git: recording changes, seeing what
changed, undoing mistakes, ignoring data files, working on branches, and publishing to GitHub.

Git records snapshots of a folder (a **repository**) over time. You can see what changed, when and why,
return to any earlier version, and share the project. For scripts that run analyses, it answers the
question "which version of the code produced this result?"

## One-time setup

```bash run
git config --global user.name "Learner Example"
git config --global user.email "learner@example.org"
git config --global init.defaultBranch main
git config --global --list
```

Use your real name and the email of your GitHub account.

## Starting a repository

```bash run
mkdir -p ~/projects/read-qc && cd ~/projects/read-qc
git init
mkdir -p scripts data results
cp ~/course/scripts/template.sh scripts/count_column.sh
echo "# Read QC project" > README.md
git status
```

`git status` is the command you will type most. Here it shows **untracked** files: git sees them but is
not recording them yet.

## The basic cycle: add and commit

```text
working folder  --git add-->  staging area  --git commit-->  history
```

`git add` chooses which changes go into the next snapshot; `git commit` saves the snapshot with a
message.

```bash run
cd ~/projects/read-qc
git add README.md scripts/count_column.sh
git commit -m "Add README and column-count script"
git status
```

Make a change and look at it before committing:

```bash run
cd ~/projects/read-qc
sed -i 's/^column=4$/column=2/' scripts/count_column.sh
echo "Counts values in sample tables." >> README.md
git status --short
git diff
```

`git diff` shows unstaged changes line by line: `-` removed, `+` added.

```bash run
cd ~/projects/read-qc
git add -A
git commit -m "Default to the site column; describe the project"
git log --oneline
```

**Good commit messages** say *why* in the imperative ("Fix header handling", "Add trimming step"), and
each commit holds one logical change.

## Ignoring files: .gitignore

Large data, results that scripts can regenerate, temporary files and secrets should not go into git:

```bash run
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

Only `.gitignore` itself appears as new; the ignored files are invisible to git.

```bash run
cd ~/projects/read-qc
git add .gitignore && git commit -q -m "Ignore data, results and temporary files"
git log --oneline
```

## Looking at history

```bash run
cd ~/projects/read-qc
git log --stat --format="%h %an %ad%n    %s" --date=short | head -12
```

```bash run
cd ~/projects/read-qc
git show --stat HEAD~1 | head -8
git diff HEAD~2 HEAD -- scripts/count_column.sh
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

```bash run
cd ~/projects/read-qc
echo "accidental edit" >> scripts/count_column.sh
git status --short
git restore scripts/count_column.sh
git status --short && echo "clean again"
```

## Branches

A branch lets you try something without disturbing the working version:

```bash run
cd ~/projects/read-qc
git switch -c add-gzip-support
echo '# TODO: accept .csv.gz input' >> scripts/count_column.sh
git commit -q -am "Note gzip support to add"
git log --oneline --all --graph
```

```bash run
cd ~/projects/read-qc
git switch main
git merge add-gzip-support
git branch -d add-gzip-support
git log --oneline
```

`git switch name` moves between branches; `git merge` brings a branch's commits into the current one.
When two branches change the same lines, git stops with a **merge conflict**: edit the file to keep the
right version (between the `<<<<<<<` and `>>>>>>>` markers), then `git add` and `git commit`.

## Tags: marking versions

A tag names a commit, for example the version used for a paper or a production run (lesson 24):

```bash run
cd ~/projects/read-qc
git tag -a v1.0 -m "Version used for the March 2025 analysis"
git tag
git describe --tags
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
