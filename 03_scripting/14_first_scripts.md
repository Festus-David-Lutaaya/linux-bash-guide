# 14 · Writing your first scripts

**You will learn:** how to save commands in a script file, make it executable, pass arguments to it,
use exit codes, and install your scripts so they run from anywhere.

## Why scripts?

A script is a text file of commands. It records exactly what you did, lets you rerun it on new data,
and can be shared, version-controlled (lesson 22) and run on a cluster (lesson 26). As soon as you type
the same commands twice, put them in a script.

## A first script

Create a file with nano (`nano count_samples.sh`) and type the lines below, or paste the whole block
into the terminal: the `cat > file << 'EOF'` wrapper (lesson 06) writes everything up to `EOF` into the
file.

```bash
cat > count_samples.sh << 'EOF'
#!/usr/bin/env bash
# Count samples per site in data/samples.csv

echo "Samples per site:"
tail -n +2 data/samples.csv | cut -d, -f2 | sort | uniq -c | sort -rn
EOF
```

### The shebang

The first line, `#!/usr/bin/env bash`, is the **shebang**. It tells the system which program should
run the file. `/usr/bin/env bash` finds Bash wherever it is installed, which makes scripts portable.
Lines starting with `#` are **comments**: Bash ignores them; people read them.

## Running a script

```bash
bash count_samples.sh
```
```text
Samples per site:
     88 North
     70 South
     41 West
     41 East
```

To run it by name, make it executable (lesson 05), then call it with its path:

```bash
chmod +x count_samples.sh
./count_samples.sh
```
```text
Samples per site:
     88 North
     70 South
     41 West
     41 East
```

`./` means "in this folder". Typing just `count_samples.sh` fails, because the shell only looks for
commands in the folders listed in `PATH` (see the end of this lesson).

## Arguments

Values typed after the script name arrive as **positional parameters**:

| variable | holds |
|---|---|
| `$0` | the script's name |
| `$1`, `$2`, ... `${10}` | first, second, ... argument |
| `$#` | number of arguments |
| `"$@"` | all arguments, each kept separate (always quote it) |
| `$*` | all arguments as one string (rarely what you want) |

```bash
cat > args_demo.sh << 'EOF'
#!/usr/bin/env bash
echo "script:      $0"
echo "first arg:   $1"
echo "second arg:  $2"
echo "count:       $#"
for a in "$@"; do
    echo "  - $a"
done
EOF
chmod +x args_demo.sh
./args_demo.sh North "South site" East
```
```text
script:      ./args_demo.sh
first arg:   North
second arg:  South site
count:       3
  - North
  - South site
  - East
```

`"South site"` stayed a single argument because it was quoted when typed and `"$@"` kept it intact.

A more useful version of the first script, with the file to read as an argument:

```bash
cat > count_by_column.sh << 'EOF'
#!/usr/bin/env bash
# Usage: count_by_column.sh FILE COLUMN
# Count the values in one column of a CSV file (header skipped).

file="$1"
column="$2"

tail -n +2 "$file" | cut -d, -f"$column" | sort | uniq -c | sort -rn
EOF
chmod +x count_by_column.sh
./count_by_column.sh data/samples.csv 4
```
```text
     97 swab
     84 blood
     42 urine
     17 stool
```

```bash
./count_by_column.sh data/samples_2025.csv 2
```
```text
     62 North
     53 South
     24 West
     21 East
```

## Exit codes

Every command finishes with an **exit code** (exit status): 0 means success, anything else means
failure. `$?` holds the last one:

```bash
ls data/samples.csv > /dev/null
echo "exit code: $?"
ls data/nothing.csv 2> /dev/null
echo "exit code: $?"
grep -q "unknown_site" data/samples.csv
echo "exit code: $?"
```
```text
exit code: 0
exit code: 2
exit code: 1
```

grep returns 1 when it finds nothing. A script sets its own exit code with `exit`:

```bash
cat > check_file.sh << 'EOF'
#!/usr/bin/env bash
# Check that a file exists and is not empty.
if [[ -s "$1" ]]; then
    echo "OK: $1 has $(wc -l < "$1") lines"
    exit 0
else
    echo "ERROR: $1 is missing or empty" >&2
    exit 1
fi
EOF
chmod +x check_file.sh
./check_file.sh data/sites.tsv; echo "exit code: $?"
./check_file.sh data/project/tmp_001.tmp; echo "exit code: $?"
```
```text
OK: data/sites.tsv has 5 lines
exit code: 0
ERROR: data/project/tmp_001.tmp is missing or empty
exit code: 1
```

`>&2` sends the error message to standard error, where error messages belong (lesson 06). `if` and
`[[ -s ]]` come in the next lesson.

Exit codes let commands be chained on success or failure:

```bash
./check_file.sh data/sites.tsv && echo "carry on with the analysis"
./check_file.sh data/missing.csv 2>/dev/null || echo "stopping: input missing"
```
```text
OK: data/sites.tsv has 5 lines
carry on with the analysis
stopping: input missing
```

## Checking arguments

A script should say how to use it when given the wrong number of arguments:

```bash
cat > count_by_column.sh << 'EOF'
#!/usr/bin/env bash
# Count the values in one column of a CSV file (header skipped).

if [[ $# -ne 2 ]]; then
    echo "Usage: $(basename "$0") FILE COLUMN" >&2
    echo "Example: $(basename "$0") data/samples.csv 4" >&2
    exit 1
fi

file="$1"
column="$2"
tail -n +2 "$file" | cut -d, -f"$column" | sort | uniq -c | sort -rn
EOF
./count_by_column.sh
echo "exit code: $?"
```
```text
Usage: count_by_column.sh FILE COLUMN
Example: count_by_column.sh data/samples.csv 4
exit code: 1
```

## Debugging: bash -x

`bash -x script.sh` prints each command, with variables filled in, before running it. It is the first
thing to try when a script misbehaves:

```bash
bash -x ./count_by_column.sh data/samples.csv 2 2>&1 | head -8
```
```text
+ [[ 2 -ne 2 ]]
+ file=data/samples.csv
+ column=2
+ tail -n +2 data/samples.csv
+ cut -d, -f2
+ sort
+ uniq -c
+ sort -rn
```

Lines starting with `+` are the trace. Lesson 18 covers debugging in more depth.

## Running scripts from anywhere: PATH

`PATH` is a list of folders, separated by colons, where the shell looks for commands:

```bash
echo "$PATH" | tr ':' '\n'
```
```text
/home/learner/bin
/home/learner/.local/bin
/usr/local/bin
/usr/bin
/bin
```

The usual place for your own scripts is `~/bin` or `~/.local/bin`. On most systems these are added to
`PATH` automatically once they exist (after logging in again); otherwise add a line to `~/.bashrc`
(lesson 20):

```bash
mkdir -p ~/bin
cp count_by_column.sh ~/bin/count_by_column
export PATH="$HOME/bin:$PATH"
cd data
count_by_column samples.csv 5
cd ~/course
```
```text
    172 negative
     58 positive
     10 
```

The `.sh` extension is optional; dropping it makes your script look like any other command.

## Good habits

1. start with `#!/usr/bin/env bash`
2. add a comment saying what the script does and how to call it
3. check arguments and print a usage message
4. quote every variable
5. send errors to `>&2` and exit with a non-zero code on failure
6. keep input data separate from outputs; never overwrite raw data
7. use `set -euo pipefail` (lesson 18) once you understand it

## Summary

| item | syntax |
|---|---|
| shebang | `#!/usr/bin/env bash` |
| run | `bash script.sh`, or `chmod +x` then `./script.sh` |
| arguments | `$1`, `$2`, `$#`, `"$@"`, `$0` |
| exit code | `$?`, `exit 0`, `exit 1` |
| errors | `echo "message" >&2` |
| trace | `bash -x script.sh` |
| run from anywhere | put it in `~/bin` and add that to `PATH` |

## Further reading

- [Shell scripts (Software Carpentry)](https://swcarpentry.github.io/shell-novice/06-script.html)
- [Bash guide (Greg's wiki)](https://mywiki.wooledge.org/BashGuide)

---

[← 13 variables and quoting](../03_scripting/13_variables_and_quoting.md) · [course home](../README.md) · [15 conditionals →](../03_scripting/15_conditionals.md)
