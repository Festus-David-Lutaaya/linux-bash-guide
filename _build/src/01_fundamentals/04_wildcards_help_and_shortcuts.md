# 04 · Wildcards, getting help and working faster

**You will learn:** how to select many files with wildcards, how to find help for any command, and the
keyboard shortcuts and history tricks that make the shell fast to use.

## Wildcards (globbing)

Wildcards are patterns the shell expands into matching file names *before* running the command.

| pattern | matches |
|---|---|
| `*` | any characters, including none |
| `?` | exactly one character |
| `[abc]` | one of a, b or c |
| `[0-9]` | one digit |
| `[!0-9]` | one character that is not a digit |

```bash run
ls data/weather/*.csv
```

```bash run
ls data/reads/sample_0?.fastq.gz
```

```bash run
ls data/reads/sample_1[0-2].fastq.gz
ls data/sequences/gene[A-C].fasta
```

Wildcards work with any command:

```bash run
wc -l data/sequences/*.fasta
```

**See what a pattern matches before using it with rm or mv.** `echo` shows the expansion safely:

```bash run
echo data/reads/*0[1-3]*
```

If nothing matches, Bash passes the pattern unchanged, which gives a confusing error:

```bash run
ls data/*.xlsx
```

### Wildcards and brace expansion are different

`*` matches files that **exist**; `{a,b}` generates words whether or not files exist:

```bash run
echo data/sequences/gene{A,B,Z}.fasta
echo data/sequences/gene[ABZ].fasta
```

The braces produced `geneZ.fasta` even though it does not exist; the bracket wildcard listed only real
files.

### Recursive wildcards

With `globstar` turned on, `**` matches any number of folders:

```bash run
shopt -s globstar
ls data/project/**/*.csv
```

## Getting help

| method | gives |
|---|---|
| `command --help` | a short summary of options (most commands) |
| `man command` | the full manual page (press `q` to quit, `/` to search) |
| `help command` | help for Bash built-ins such as `cd`, `for`, `read` |
| `type command` | what kind of command it is, and where it comes from |
| `which command` | the path of the program that will run |
| `apropos word` | search manual page titles |
| [tldr pages](https://tldr.sh/), [explainshell](https://explainshell.com/) | worked examples, explanations of a whole command |

```bash run max=15
wc --help
```

```bash run
type cd for python3
which python3 grep
```

`cd` and `for` are part of Bash itself (a *builtin* and a *keyword*), so they have no file of their
own; `python3` and `grep` are separate programs. `type` also reveals *aliases*, shortcuts you can define
yourself (lesson 20). Reading a manual page section by section takes practice; look for the **SYNOPSIS** (how to call
it), **DESCRIPTION** and **OPTIONS**, and the **EXAMPLES** at the end if there are any.

## History

Bash remembers the commands you type.

| keys or command | does |
|---|---|
| ↑ ↓ | step through previous commands |
| Ctrl + R, then type | search history backwards; Ctrl + R again for older matches; Enter to run |
| `history` | list numbered history |
| `!!` | repeat the last command (`sudo !!` reruns it as administrator) |
| `!42` | run command number 42 |
| `!$` | the last argument of the previous command |
| `history | grep word` | find an old command |

```bash
mkdir results_2025
cd !$          # becomes: cd results_2025
```

## Keyboard shortcuts for editing

| keys | moves or does |
|---|---|
| Tab, Tab Tab | complete; list completions |
| Ctrl + A, Ctrl + E | start, end of line |
| Alt + B, Alt + F | back, forward one word |
| Ctrl + W | delete the word before the cursor |
| Ctrl + U, Ctrl + K | delete to start, to end of line |
| Ctrl + L | clear the screen (also `clear`) |
| Ctrl + C | cancel the current command |
| Ctrl + D | end of input; closes the shell if the line is empty |
| Ctrl + Z | pause the running program (lesson 19) |

## Several commands on one line

| separator | runs the next command |
|---|---|
| `a ; b` | always |
| `a && b` | only if `a` succeeded |
| `a \|\| b` | only if `a` failed |

```bash run
mkdir -p tmp_demo && cd tmp_demo && pwd
cd ~/course && rmdir tmp_demo
ls missing_folder || echo "that folder does not exist"
```

`&&` is the safe choice: `cd somewhere && rm *.tmp` deletes nothing if the `cd` fails, whereas
`cd somewhere; rm *.tmp` would delete files in the wrong folder.

## Long commands over several lines

A backslash at the very end of a line continues the command on the next line:

```bash run
ls -l \
   data/sites.tsv \
   data/samples.csv
```

## Summary

| tool | use |
|---|---|
| `*`, `?`, `[...]`, `**` | match existing file names |
| `{a,b}`, `{1..9}` | generate words |
| `--help`, `man`, `help`, `type`, `which` | find help |
| ↑, Ctrl + R, `history`, `!!`, `!$` | reuse commands |
| `&&`, `\|\|`, `;` | chain commands |

## Further reading

- [Bash manual: pattern matching](https://www.gnu.org/software/bash/manual/html_node/Pattern-Matching.html)
- [Bash manual: history expansion](https://www.gnu.org/software/bash/manual/html_node/History-Interaction.html)
- [explainshell.com](https://explainshell.com/)
