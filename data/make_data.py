"""Generate the practice data used throughout the course.

Run from the repository root:  python3 data/make_data.py
Everything is simulated and generated from a fixed seed, so the files are the same every time.
"""
import gzip
import random
from datetime import date, datetime, timedelta
from pathlib import Path

random.seed(2025)
ROOT = Path(__file__).resolve().parent
SITES = ["North", "South", "East", "West"]


def write(path, text, newline="\n"):
    path = ROOT / path
    path.parent.mkdir(parents=True, exist_ok=True)
    with open(path, "w", newline=newline) as fh:
        fh.write(text)


# ---------------------------------------------------------------- samples
def samples(year, n, start_id):
    rows = ["sample_id,site,collected,type,result,ct_value"]
    day0 = date(year, 1, 1)
    for i in range(n):
        sid = f"S{start_id + i:04d}"
        site = random.choices(SITES, weights=[4, 3, 2, 2])[0]
        d = day0 + timedelta(days=random.randint(0, 364))
        typ = random.choices(["blood", "swab", "urine", "stool"], weights=[4, 4, 2, 1])[0]
        if random.random() < 0.04:
            rows.append(f"{sid},{site},{d},{typ},,")
            continue
        pos = random.random() < (0.32 if typ == "swab" else 0.15)
        ct = f"{random.uniform(16, 34):.1f}" if pos else ""
        rows.append(f"{sid},{site},{d},{typ},{'positive' if pos else 'negative'},{ct}")
    return "\n".join(rows) + "\n"


write("samples.csv", samples(2024, 240, 1))
write("samples_2025.csv", samples(2025, 160, 241))
write("sites.tsv", "site\tregion\tlab\tlatitude\tlongitude\n"
      "East\tEastern\tLab-3\t0.45\t33.20\n"
      "North\tNorthern\tLab-1\t2.77\t32.30\n"
      "South\tSouthern\tLab-2\t-0.61\t30.65\n"
      "West\tWestern\tLab-4\t0.67\t30.27\n")

# ---------------------------------------------------------------- sequences
BASES = "ACGT"


def seq(n, gc=0.5):
    w = [(1 - gc) / 2, gc / 2, gc / 2, (1 - gc) / 2]
    return "".join(random.choices(BASES, weights=w, k=n))


def wrap(s, width=60):
    return "\n".join(s[i:i + width] for i in range(0, len(s), width))


for gene, gc, k in [("geneA", 0.42, 4), ("geneB", 0.55, 3), ("geneC", 0.61, 5),
                    ("geneD", 0.38, 2), ("geneE", 0.50, 6), ("geneF", 0.47, 3)]:
    recs = []
    for j in range(1, k + 1):
        length = random.randint(300, 1200)
        recs.append(f">{gene}_variant{j} length={length} source=simulated\n{wrap(seq(length, gc))}")
    write(f"sequences/{gene}.fasta", "\n".join(recs) + "\n")

# ---------------------------------------------------------------- reads (fastq.gz)
for i in range(1, 13):
    n_reads = random.randint(1500, 3000)
    bad = random.random() < 0.25          # a few samples have poorer quality
    lines = []
    for r in range(n_reads):
        L = random.choice([150] * 8 + [random.randint(60, 149)] * 2)
        s = seq(L, 0.5)
        if random.random() < 0.08:
            s = s[:L - 20] + "AGATCGGAAGAGCACACGTC"[:20]   # adapter at the end
        base = 24 if bad else 34
        q = "".join(chr(33 + max(2, min(41, int(random.gauss(base - 6 * p / L, 4))))) for p in range(L))
        lines.append(f"@sample_{i:02d}.{r + 1} read={r + 1}\n{s}\n+\n{q}\n")
    path = ROOT / f"reads/sample_{i:02d}.fastq.gz"
    path.parent.mkdir(parents=True, exist_ok=True)
    with gzip.GzipFile(path, "wb", mtime=0) as fh:
        fh.write("".join(lines).encode())

# ---------------------------------------------------------------- web access log
paths = ["/", "/index.html", "/about", "/data/download", "/api/samples", "/api/samples/S0012",
         "/api/sites", "/login", "/static/style.css", "/static/app.js", "/reports/2025.pdf", "/admin"]
weights = [10, 6, 3, 4, 12, 5, 4, 3, 8, 8, 2, 1]
ips = [f"10.0.{random.randint(0, 9)}.{random.randint(2, 254)}" for _ in range(40)] + ["192.168.1.50"] * 6
agents = ["Mozilla/5.0", "curl/8.5.0", "python-requests/2.32", "Wget/1.21"]
t = datetime(2025, 3, 14, 6, 0, 0)
log = []
for _ in range(3000):
    t += timedelta(seconds=random.randint(1, 40))
    p = random.choices(paths, weights)[0]
    method = "POST" if p == "/login" and random.random() < 0.7 else "GET"
    status = random.choices([200, 304, 404, 500, 403], weights=[80, 8, 7, 2, 3])[0]
    if p == "/admin":
        status = 403
    size = 0 if status in (304,) else random.randint(200, 90000)
    rt = round(random.lognormvariate(-2.2, 0.9) + (1.5 if p == "/data/download" else 0), 3)
    ip = random.choice(ips)
    log.append(f'{ip} - - [{t:%d/%b/%Y:%H:%M:%S} +0300] "{method} {p} HTTP/1.1" {status} {size} '
               f'"{random.choice(agents)}" {rt}')
write("logs/access.log", "\n".join(log) + "\n")

# ---------------------------------------------------------------- pipeline log
levels = random.choices(["INFO", "INFO", "INFO", "WARN", "ERROR", "DEBUG"], k=400)
msgs = {
    "INFO": ["started step {s}", "finished step {s}", "wrote output for sample_{n:02d}", "loaded config"],
    "WARN": ["low read count in sample_{n:02d}", "retrying download (attempt {k})", "disk usage above 80%"],
    "ERROR": ["failed to open sample_{n:02d}.fastq.gz", "step {s} exited with code {k}", "out of memory in step {s}"],
    "DEBUG": ["cache hit for sample_{n:02d}", "using {k} threads"],
}
t = datetime(2025, 3, 14, 8, 0, 0)
plog = []
for lv in levels:
    t += timedelta(seconds=random.randint(1, 90))
    m = random.choice(msgs[lv]).format(s=random.choice(["qc", "trim", "align", "count"]),
                                        n=random.randint(1, 12), k=random.randint(1, 8))
    plog.append(f"{t:%Y-%m-%d %H:%M:%S} [{lv}] {m}")
write("logs/pipeline.log", "\n".join(plog) + "\n")

# ---------------------------------------------------------------- weather stations
for st, base_t, rain_p in [("alpha", 26, 0.35), ("bravo", 22, 0.45), ("charlie", 29, 0.2),
                           ("delta", 24, 0.4), ("echo", 21, 0.5)]:
    rows = ["date,tmax_c,tmin_c,rain_mm"]
    d = date(2025, 1, 1)
    while d.year == 2025:
        tmax = base_t + random.gauss(0, 2)
        rows.append(f"{d},{tmax:.1f},{tmax - random.uniform(7, 12):.1f},"
                    f"{(random.expovariate(1 / 12) if random.random() < rain_p else 0):.1f}")
        d += timedelta(days=1)
    write(f"weather/station_{st}.csv", "\n".join(rows) + "\n")

# ---------------------------------------------------------------- variants
genes = ["BRCA2", "TP53", "MLH1", "CFTR", "HBB", "G6PD", "APOE"]
effects = ["missense", "synonymous", "stop_gained", "frameshift", "intron", "splice_region"]
rows = ["chrom\tpos\tref\talt\tqual\tdepth\tgene\teffect"]
for _ in range(500):
    c = random.choice([f"chr{i}" for i in range(1, 23)] + ["chrX"])
    ref = random.choice(BASES)
    alt = random.choice([b for b in BASES if b != ref])
    rows.append(f"{c}\t{random.randint(10_000, 240_000_000)}\t{ref}\t{alt}\t{random.uniform(5, 99):.1f}"
                f"\t{random.randint(3, 180)}\t{random.choice(genes)}"
                f"\t{random.choices(effects, [5, 6, 1, 1, 8, 2])[0]}")
write("variants.tsv", "\n".join(rows) + "\n")

# ---------------------------------------------------------------- text
words = ("the data analysis sample pipeline result quality laboratory field team report week "
         "season rainfall survey clinic method error file script server value measure model").split()
paras = []
for _ in range(30):
    sents = []
    for _ in range(random.randint(3, 7)):
        w = random.choices(words, k=random.randint(6, 16))
        sents.append(" ".join(w).capitalize() + ".")
    paras.append(" ".join(sents))
write("text/report.txt", "\n\n".join(paras) + "\n")
write("text/todo.txt", "buy reagents\nbook the server\nemail the field team\nback up the data\n"
      "update the report\nbook the server\nrenew the licence\nback up the data\n")

# ---------------------------------------------------------------- messy files
write("messy/Field notes 2025.txt", "Visited North site on Monday.\nTwo samples relabelled.\n")
write("messy/windows_export.csv", "id,name,score\r\n1,alpha,12\r\n2,bravo,15\r\n3,charlie,9\r\n", newline="")
write("messy/config.ini", "[server]\nhost = 10.0.1.20\nport = 8080\n\n[paths]\ndata = /srv/data\noutput = /srv/output\n")
write("messy/phone_list.txt", "Office: +256 700 123456\nLab: 0414-555-123\nfax 0414 555 999\n"
      "Mobile +256 772 000 111\nnone listed\n")
write("messy/emails.txt", "contact: data.team@example.org\nsupport@example.com, help@example.net\n"
      "not an email: user@\nadmin@lab.example.org\n")

# ---------------------------------------------------------------- an untidy project folder
proj = {
    "analysis_final.R": "# analysis\n", "analysis_final_v2.R": "# analysis v2\n",
    "plot.py": "print('plot')\n", "clean.py": "print('clean')\n", "notes.md": "# notes\n",
    "results.csv": "a,b\n1,2\n", "results_old.csv": "a,b\n0,0\n", "figure1.png": "PNG",
    "figure2.png": "PNG", "draft report.docx": "DOC", "raw_counts.tsv": "g\tn\nA\t1\n",
    "run.sh": "#!/usr/bin/env bash\necho run\n", "tmp_001.tmp": "", "tmp_002.tmp": "",
    "data/raw_1.csv": "x\n1\n", "data/raw_2.csv": "x\n2\n", "old/backup.tar": "TAR",
}
for name, content in proj.items():
    write(f"project/{name}", content)

print("data written to", ROOT)
