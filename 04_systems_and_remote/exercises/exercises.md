# Level 4 exercises: systems, remote work and deployment

Covers lessons 19 to 24. Work in `~/course`. Tasks marked *(written)* ask for a command or explanation
that needs a server or cluster to run. [Solutions](solutions.md).

1. Start three `sleep` commands of 20, 30 and 40 seconds in the background. List them, stop the 30-second
   one, and wait for the others. Report how long the whole thing took.

2. Measure the elapsed time and peak memory of sorting `data/variants.tsv` by quality (column 5,
   numeric, highest first).

3. Add to `~/.bashrc` an alias `reads` that lists `~/course/data/reads` with sizes, and a function
   `nreads FILE` that prints the number of reads in a `.fastq.gz` file. Load them and use them.

4. Write an `~/.ssh/config` entry called `cluster` for user `learner` on `login.hpc.example.org`,
   reached through `gateway.example.org`, using the key `~/.ssh/id_ed25519` and keeping idle
   connections alive. Check the result with `ssh -G`.

5. *(written)* Give the commands to: copy your public key to the cluster; copy the folder `results/`
   from the cluster to your laptop, resumably; open a tunnel to a Jupyter server on port 8890 on the
   cluster.

6. Put the scripts you wrote in level 3 under git: initialise a repository in `practice/`, ignore
   `*.tsv` files, make two commits, show the history, and tag the current version `v0.1`.

7. *(written)* Write a crontab line that runs `/home/learner/bin/backup_results.sh` every weekday at
   06:30, appending all output to `/home/learner/logs/backup.log`. Name two reasons a script that works
   by hand might fail in cron.

8. Show with `flock` that a second copy of a long command cannot start while the first is running.

9. Install `readqc` (in `scripts/readqc`) into `~/.local`, run it on `sample_09` to `sample_12`, then
   uninstall it.

10. Using release folders and a `current` symbolic link, deploy two versions of a small script
    (`version 1` and `version 2`), switch to version 2, then roll back to version 1.
