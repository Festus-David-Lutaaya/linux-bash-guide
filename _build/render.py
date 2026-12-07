"""Render lesson sources into the course folders, running the example commands.

Source lessons live in _build/src/<folder>/<file>.md. Fenced code blocks marked

    ```bash run          run in the course workspace; output shown in a text block after it
    ```bash run max=12   as above, showing at most 12 lines of output
    ```bash run hide     run, but show neither the code nor the output (setup steps)
    ```bash run quiet    run and show the code, but not the output

are executed in order, in one bash session per file, as an ordinary user ("learner"),
inside a fresh copy of the workspace (~/course with data/ and scripts/), exactly as a
learner would have after running setup_workspace.sh. Other code blocks are copied as they are.

Usage (as root, from the repository root):
    python3 _build/render.py                 render everything
    python3 _build/render.py 02_text         render files whose path contains "02_text"
"""
import re
import shutil
import subprocess
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
SRC = REPO / "_build" / "src"
USER = "learner"
HOME = Path(f"/home/{USER}")
WORK = HOME / "course"
MARK = "@@BLOCK@@"
FENCE = re.compile(r"^```bash run(?P<opts>[^\n]*)\n(?P<code>.*?)^```\n", re.S | re.M)


def fresh_workspace():
    if WORK.exists():
        shutil.rmtree(WORK)
    for extra in [HOME / "bin", HOME / ".local", HOME / "backup", HOME / "projects"]:
        if extra.exists():
            shutil.rmtree(extra)
    WORK.mkdir(parents=True)
    shutil.copytree(REPO / "data", WORK / "data", ignore=shutil.ignore_patterns("make_data.py"))
    if (REPO / "scripts").exists():
        shutil.copytree(REPO / "scripts", WORK / "scripts")
    subprocess.run(["chown", "-R", f"{USER}:{USER}", str(HOME)], check=True)


def run_blocks(blocks):
    script = ["exec 2>&1", "cd ~/course"]
    for i, b in enumerate(blocks):
        script.append(f"printf '\\n{MARK}{i}\\n'")
        script.append(b)
    script.append(f"printf '\\n{MARK}end\\n'")
    path = Path("/tmp/render_script.sh")
    path.write_text("\n".join(script) + "\n")
    path.chmod(0o644)
    env = ["env", "-i", f"HOME={HOME}", f"USER={USER}", "LOGNAME=learner", "SHELL=/bin/bash",
           "PATH=/home/learner/bin:/home/learner/.local/bin:/usr/local/bin:/usr/bin:/bin",
           "LANG=C.UTF-8", "LC_ALL=C.UTF-8", "TZ=Africa/Kampala", "TERM=dumb", "COLUMNS=100"]
    proc = subprocess.run(["runuser", "-u", USER, "--", *env, "bash", str(path)],
                          stdin=subprocess.DEVNULL, capture_output=True, text=True, timeout=900)
    out = re.sub(r"/tmp/render_script\.sh: line \d+: ", "bash: ", proc.stdout)
    parts = re.split(rf"\n?{re.escape(MARK)}(\d+|end)\n", out)
    result = {}
    for k in range(1, len(parts) - 1, 2):
        if parts[k] != "end":
            result[int(parts[k])] = parts[k + 1].rstrip("\n")
    return result


def render(src: Path):
    text = src.read_text()
    matches = list(FENCE.finditer(text))
    blocks = [m.group("code") for m in matches]
    fresh_workspace()
    outputs = run_blocks(blocks) if blocks else {}
    pieces, last = [], 0
    for i, m in enumerate(matches):
        pieces.append(text[last:m.start()])
        opts = m.group("opts")
        code = m.group("code")
        if "hide" not in opts:
            pieces.append(f"```bash\n{code}```\n")
            out = outputs.get(i, "")
            if "quiet" not in opts and out.strip():
                lines = out.split("\n")
                mx = re.search(r"max=(\d+)", opts)
                mx = int(mx.group(1)) if mx else 40
                if len(lines) > mx:
                    lines = lines[:mx] + [f"... ({len(lines) - mx} more lines)"]
                pieces.append("```text\n" + "\n".join(lines) + "\n```\n")
        else:
            # drop the blank line that followed a hidden block
            if text[m.end():m.end() + 1] == "\n":
                last = m.end() + 1
                continue
        last = m.end()
    pieces.append(text[last:])
    rendered = "".join(pieces)
    rendered = re.sub(r"\n{3,}", "\n\n", rendered)
    return rendered


def nav_links(files):
    """Add previous / next links to lesson pages (files whose name starts with two digits)."""
    lessons = [f for f in files if re.match(r"\d\d_", f.name) and "exercises" not in f.parts]
    links = {}
    for i, f in enumerate(lessons):
        prev = lessons[i - 1] if i > 0 else None
        nxt = lessons[i + 1] if i + 1 < len(lessons) else None
        parts = []
        if prev:
            parts.append(f"[← {prev.stem.replace('_', ' ')}](../{prev.parent.name}/{prev.name})")
        parts.append("[course home](../README.md)")
        if nxt:
            parts.append(f"[{nxt.stem.replace('_', ' ')} →](../{nxt.parent.name}/{nxt.name})")
        else:
            parts.append("[capstone project →](../06_capstone/README.md)")
        links[f] = "\n---\n\n" + " · ".join(parts) + "\n"
    return links


def main():
    pattern = sys.argv[1] if len(sys.argv) > 1 else ""
    files = sorted(p.relative_to(SRC) for p in SRC.rglob("*.md"))
    nav = nav_links(files)
    failures = 0
    for rel in files:
        if pattern not in str(rel):
            continue
        out = render(SRC / rel) + nav.get(rel, "")
        dest = REPO / rel
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_text(out)
        bad = len(re.findall(r"command not found|No such file or directory|syntax error", out))
        flag = f"  <-- check {bad} error-like lines" if bad else ""
        failures += bool(bad)
        print(f"rendered {rel}{flag}")
    return failures


if __name__ == "__main__":
    main()
