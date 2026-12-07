"""Write a README.md in each level folder listing its lessons (run after render.py)."""
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
LEVELS = {
    "01_fundamentals": "Level 1 · Fundamentals",
    "02_text_processing": "Level 2 · Text processing",
    "03_scripting": "Level 3 · Scripting",
    "04_systems_and_remote": "Level 4 · Systems, remote work and deployment",
    "05_hpc_and_parallel": "Level 5 · HPC, parallel processing and workflows",
}
for folder, title in LEVELS.items():
    d = REPO / folder
    lines = [f"# {title}", ""]
    for f in sorted(d.glob("[0-9][0-9]_*.md")):
        heading = f.read_text().splitlines()[0].lstrip("# ").strip()
        lines.append(f"- [{heading}]({f.name})")
    lines += ["", "Practice: [exercises](exercises/exercises.md) · [solutions](exercises/solutions.md)",
              "", "[← course home](../README.md)", ""]
    (d / "README.md").write_text("\n".join(lines))
    print("wrote", d / "README.md")
