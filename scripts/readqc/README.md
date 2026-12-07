# readqc

A small example command-line tool used in lesson 24 (deploying). It prints a quick quality summary
of FASTQ files: reads, mean length, percentage of reads containing adapter sequence, and a status.

```bash
make test                          # run the tests
make install PREFIX="$HOME/.local" # install for yourself
readqc data/reads/*.fastq.gz       # use it
make uninstall PREFIX="$HOME/.local"
```

Settings: `-m/--min-reads`, `-a/--adapter`, or the environment variables `READQC_MIN_READS` and
`READQC_ADAPTER`. Defaults are in `config/readqc.conf`.
