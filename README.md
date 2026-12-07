# Linux and Bash: from fundamentals to HPC

*By Festus David Lutaaya (Lutaaya Festus David)*

A step-by-step course in the Linux command line and Bash, from your first `ls` to scripting, remote
servers, deployment, HPC clusters, parallel processing and workflow managers. It is written for
researchers, data analysts, bioinformaticians and anyone who works with data on Linux.

Every command in the lessons was run on the practice data included here, and the output shown is the
real output, so you can follow along and compare.

| | |
|---|---|
| **Level** | complete beginner to advanced |
| **Prerequisites** | none; a computer with Linux, macOS or Windows (with WSL) |
| **Format** | 30 lessons in 5 levels, exercises with solutions, a capstone project |
| **Suggested pace** | one lesson per session; about 8-10 weeks part-time |

## Learning path

Work through the levels in order. Each lesson builds on the ones before it.

### Level 1 · Fundamentals: [01_fundamentals](01_fundamentals)

| lesson | you will learn |
|---|---|
| [00 Getting started](01_fundamentals/00_getting_started.md) | terminals on any computer, the course workspace |
| [01 Navigating](01_fundamentals/01_navigating.md) | `pwd`, `ls`, `cd`, paths, the file system tree |
| [02 Files and folders](01_fundamentals/02_files_and_directories.md) | `mkdir`, `cp`, `mv`, `rm`, awkward names, links |
| [03 Looking inside files](01_fundamentals/03_viewing_files.md) | `cat`, `less`, `head`, `tail`, `wc`, `du`, compressed files, checksums |
| [04 Wildcards, help and shortcuts](01_fundamentals/04_wildcards_help_and_shortcuts.md) | globbing, `man`, history, keyboard shortcuts |
| [05 Permissions](01_fundamentals/05_permissions.md) | users, groups, `chmod`, `umask`, `sudo` |
| [Exercises](01_fundamentals/exercises/exercises.md) · [Solutions](01_fundamentals/exercises/solutions.md) | |

### Level 2 · Text processing: [02_text_processing](02_text_processing)

| lesson | you will learn |
|---|---|
| [06 Redirection and pipes](02_text_processing/06_redirection_and_pipes.md) | `>`, `2>`, pipes, `tee`, here documents, substitution |
| [07 grep and regular expressions](02_text_processing/07_grep_and_regex.md) | searching, extracting, patterns |
| [08 Cutting, sorting and counting](02_text_processing/08_text_tools.md) | `cut`, `sort`, `uniq`, `tr`, `paste`, `join`, `datamash` |
| [09 sed](02_text_processing/09_sed.md) | find and replace, line selection, in-place edits |
| [10 awk](02_text_processing/10_awk.md) | filtering, calculations, group summaries, joins |
| [11 find and xargs](02_text_processing/11_find_and_xargs.md) | finding files, acting on them safely |
| [12 Archives and transfer](02_text_processing/12_archives_and_transfer.md) | `gzip`, `tar`, `wget`, `curl`, `scp`, `rsync` |
| [Exercises](02_text_processing/exercises/exercises.md) · [Solutions](02_text_processing/exercises/solutions.md) | |

### Level 3 · Scripting: [03_scripting](03_scripting)

| lesson | you will learn |
|---|---|
| [13 Variables and quoting](03_scripting/13_variables_and_quoting.md) | variables, quoting rules, parameter expansion, arrays |
| [14 First scripts](03_scripting/14_first_scripts.md) | shebang, arguments, exit codes, `PATH` |
| [15 Conditionals](03_scripting/15_conditionals.md) | `if`, file and number tests, `case` |
| [16 Loops](03_scripting/16_loops.md) | `for`, `while read`, processing many files safely |
| [17 Functions and options](03_scripting/17_functions_and_options.md) | functions, `getopts`, shared libraries |
| [18 Robust scripts](03_scripting/18_robust_scripts.md) | `set -euo pipefail`, `trap`, debugging, ShellCheck |
| [Exercises](03_scripting/exercises/exercises.md) · [Solutions](03_scripting/exercises/solutions.md) | |

### Level 4 · Systems, remote work and deployment: [04_systems_and_remote](04_systems_and_remote)

| lesson | you will learn |
|---|---|
| [19 Processes and jobs](04_systems_and_remote/19_processes_and_jobs.md) | `ps`, `top`, `kill`, background jobs, `tmux`, timing |
| [20 Environment and software](04_systems_and_remote/20_environment_and_software.md) | `PATH`, `.bashrc`, aliases, apt, conda, pip, containers |
| [21 SSH](04_systems_and_remote/21_remote_work_ssh.md) | logging in, keys, `~/.ssh/config`, tunnels |
| [22 git](04_systems_and_remote/22_git_for_scripts.md) | version control for scripts, GitHub |
| [23 Automation](04_systems_and_remote/23_automation_and_scheduling.md) | cron, `flock`, systemd timers |
| [24 Deploying](04_systems_and_remote/24_deploying.md) | installable tools, releases, rollback, services, Docker |
| [Exercises](04_systems_and_remote/exercises/exercises.md) · [Solutions](04_systems_and_remote/exercises/solutions.md) | |

### Level 5 · HPC, parallel processing and workflows: [05_hpc_and_parallel](05_hpc_and_parallel)

| lesson | you will learn |
|---|---|
| [25 How a cluster works](05_hpc_and_parallel/25_hpc_concepts.md) | login and compute nodes, storage, modules, etiquette |
| [26 SLURM](05_hpc_and_parallel/26_slurm.md) | batch jobs, arrays, dependencies, resources, troubleshooting |
| [27 Parallel processing](05_hpc_and_parallel/27_parallel_processing.md) | `&` and `wait`, `xargs -P`, GNU parallel |
| [28 Workflow managers](05_hpc_and_parallel/28_workflows.md) | make, Snakemake, Nextflow |
| [29 Performance and reproducibility](05_hpc_and_parallel/29_performance_and_reproducibility.md) | speed-ups, provenance, checksums |
| [Exercises](05_hpc_and_parallel/exercises/exercises.md) · [Solutions](05_hpc_and_parallel/exercises/solutions.md) | |

### Capstone: [06_capstone](06_capstone)

Build a reproducible quality-control pipeline for a sequencing run: validation, parallel processing,
pass/fail flags, log analysis, a report, a SLURM version and a workflow version.
[Brief](06_capstone/README.md) · [Worked solution](06_capstone/solution.md)

## Getting started

1. Get a terminal: Linux and macOS have one built in; on Windows install WSL
   ([lesson 00](01_fundamentals/00_getting_started.md) shows how).
2. Download this repository:

   ```bash
   git clone https://github.com/Festus-David-Lutaaya/linux-bash-guide.git
   cd linux-bash-guide
   ```

3. Create your practice workspace, then start lesson 00:

   ```bash
   bash setup_workspace.sh
   cd ~/course
   ```

Most lessons need only standard Linux tools. A few use extra programs, which the lessons point out:
`tree`, `datamash`, `parallel`, `shellcheck`, `rsync` and `snakemake`. On Ubuntu or WSL:

```bash
sudo apt update
sudo apt install tree datamash parallel shellcheck rsync pigz
```

Snakemake is best installed with conda or mamba ([lesson 20](04_systems_and_remote/20_environment_and_software.md)).

## Repository structure

```text
linux-bash-guide/
├── README.md
├── cheatsheet.md               one-page reference
├── setup_workspace.sh          creates ~/course for practice
├── 01_fundamentals/ ... 05_hpc_and_parallel/
│   ├── NN_lesson.md            lessons, with real output
│   └── exercises/              exercises.md and solutions.md
├── 06_capstone/                project brief and worked solution
├── data/                       practice data (simulated) and make_data.py
├── scripts/
│   ├── template.sh             starting point for new scripts
│   ├── fastq_stats.sh          per-sample read statistics
│   ├── provenance.sh           records how a run was produced
│   ├── backup_results.sh       a cron-ready backup script
│   ├── readqc/                 a small installable tool (lesson 24)
│   ├── slurm/                  SLURM job scripts (lesson 26)
│   ├── workflows/              Makefile, Snakefile, Nextflow example (lesson 28)
│   └── capstone/               the capstone pipeline
└── _build/                     lesson sources and the script that runs them
```

## The practice data

All data in `data/` are simulated and describe no real people or samples: laboratory sample records,
site details, DNA sequences, 12 compressed sequencing read files, a web server log, a processing log,
a year of weather for five stations, genetic variants, and some deliberately messy files.
`python3 data/make_data.py` regenerates them exactly.

## How the lessons are built

Lesson sources live in `_build/src/`. `_build/render.py` runs every example command as an ordinary user
in a fresh copy of the workspace and writes the lesson with the real output into the level folders. To
change a lesson, edit its source and rebuild (as root, on Linux, with the tools above installed):

```bash
python3 _build/render.py 03_scripting
```

## About the author

**Festus David Lutaaya** (also written Lutaaya Festus David) is a bioinformatician and data analyst
based in Kampala, Uganda. He trains and mentors researchers in R, Python and Linux for bioinformatics
and data analysis, and works on genomics, population genetics and high-performance computing.

Other open courses by the same author:

- [Python data foundations](https://github.com/Festus-David-Lutaaya/python-data-foundations)
- [Machine learning guide](https://github.com/Festus-David-Lutaaya/machine-learning-guide)
- [Tables in R with gt](https://github.com/Festus-David-Lutaaya/gt-tables-in-r)
- [R Shiny from the beginning](https://github.com/Festus-David-Lutaaya/shiny-in-r)
- [Base SAS foundations](https://github.com/Festus-David-Lutaaya/base-sas-foundations)
- [Tables in SAS](https://github.com/Festus-David-Lutaaya/sas-tables)

GitHub: [Festus-David-Lutaaya](https://github.com/Festus-David-Lutaaya)

## Citation

If you use this course in teaching or training, please cite it:

> Lutaaya, F. D. (2026). *Linux and Bash: from fundamentals to HPC* [Course materials].
> https://github.com/Festus-David-Lutaaya/linux-bash-guide

## Licence

Course text and code © 2026 Festus David Lutaaya, released under the Creative Commons Attribution 4.0
licence; see [LICENSE](LICENSE).
