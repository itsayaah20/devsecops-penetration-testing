#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
compare_security.py — Comparaison objective BEFORE / AFTER (Sujet 9, §5).

Normalise les rapports Gitleaks / Semgrep / Trivy, calcule les taux de réduction,
génère un tableau comparatif (Markdown + console), un JSON de synthèse et des
graphiques (PNG).

Règle d'honnêteté : si un rapport n'existe pas, l'indicateur est marqué N/A
(« non exécuté ») et n'est PAS compté comme 0.

Usage :
    python scripts/compare_security.py
"""
from __future__ import annotations
import json
import os
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SEC = ROOT / "security"
OUT_MD = ROOT / "reports" / "before-after" / "comparison.md"
OUT_JSON = ROOT / "reports" / "before-after" / "comparison.json"
FIG_DIR = ROOT / "reports" / "figures"

# Fichiers attendus par état (convention before-*/after-*)
FILES = {
    "gitleaks": "{state}-app.json",
    "semgrep": "{state}-app.json",
    "trivy_fs": "{state}-fs.json",
    "trivy_config": "{state}-config.json",
}
DIRS = {"gitleaks": "gitleaks", "semgrep": "semgrep", "trivy_fs": "trivy", "trivy_config": "trivy"}


def _load(tool: str, state: str):
    p = SEC / DIRS[tool] / FILES[tool].format(state=state)
    if not p.exists():
        return None
    try:
        return json.loads(p.read_text(encoding="utf-8"))
    except Exception as e:  # rapport illisible
        print(f"  [!] {p.name} illisible: {e}")
        return None


# ---------- Parsers : renvoient un dict {total, by_severity{...}} ou None ----------
def parse_gitleaks(data):
    if data is None:
        return None
    return {"total": len(data), "by_severity": {"secret": len(data)}}


def parse_semgrep(data):
    if data is None:
        return None
    sev = {}
    for r in data.get("results", []):
        s = r.get("extra", {}).get("severity", "UNKNOWN")
        sev[s] = sev.get(s, 0) + 1
    return {"total": sum(sev.values()), "by_severity": sev}


def _trivy_counts(data, keys):
    """Agrège des listes nommées (Vulnerabilities / Misconfigurations / Secrets) par sévérité."""
    sev, total = {}, 0
    for res in (data or {}).get("Results", []):
        for k in keys:
            for item in res.get(k, []):
                s = item.get("Severity", "UNKNOWN")
                sev[s] = sev.get(s, 0) + 1
                total += 1
    return {"total": total, "by_severity": sev}


def parse_trivy_vuln(data):
    if data is None:
        return None
    return _trivy_counts(data, ["Vulnerabilities"])


def parse_trivy_docker(data):
    """Problèmes Docker = misconfigurations (fs + config) ."""
    if data is None:
        return None
    return _trivy_counts(data, ["Misconfigurations"])


def parse_trivy_secrets(data):
    if data is None:
        return None
    return _trivy_counts(data, ["Secrets"])


# ---------- Construction des indicateurs ----------
INDICATORS = [
    # (clé, libellé, tool source, parser)
    ("secrets_gitleaks", "Secrets détectés (Gitleaks)", "gitleaks", parse_gitleaks),
    ("sast_semgrep", "Findings SAST (Semgrep)", "semgrep", parse_semgrep),
    ("deps_trivy", "Vulnérabilités dépendances (Trivy)", "trivy_fs", parse_trivy_vuln),
    ("docker_trivy", "Problèmes Docker / misconfig (Trivy)", "trivy_fs", parse_trivy_docker),
    ("secrets_trivy", "Secrets détectés (Trivy)", "trivy_fs", parse_trivy_secrets),
]


def collect(state: str):
    raw = {tool: _load(tool, state) for tool in DIRS}
    out = {}
    for key, label, tool, parser in INDICATORS:
        out[key] = {"label": label, "data": parser(raw[tool])}
    return out


def reduction(before, after):
    if before is None or after is None:
        return None
    if before == 0:
        return 0.0 if after == 0 else -100.0
    return round((before - after) / before * 100, 1)


def fmt(v):
    return "N/A" if v is None else str(v)


def main():
    FIG_DIR.mkdir(parents=True, exist_ok=True)
    OUT_MD.parent.mkdir(parents=True, exist_ok=True)

    before = collect("before")
    after = collect("after")

    rows, summary = [], {}
    for key, label, *_ in [(i[0], i[1]) for i in INDICATORS]:
        b = before[key]["data"]
        a = after[key]["data"]
        bt = b["total"] if b else None
        at = a["total"] if a else None
        red = reduction(bt, at)
        rows.append((label, bt, at, red))
        summary[key] = {
            "label": label, "before": bt, "after": at, "reduction_pct": red,
            "before_by_severity": b["by_severity"] if b else None,
            "after_by_severity": a["by_severity"] if a else None,
        }

    # --- Console + Markdown ---
    print("\n=== Comparaison BEFORE / AFTER ===")
    header = f"{'Indicateur':42} {'Avant':>7} {'Après':>7} {'Réduction':>10}"
    print(header); print("-" * len(header))
    md = ["# Comparaison de sécurité BEFORE / AFTER\n",
          "> Généré par `scripts/compare_security.py`. N/A = indicateur non mesuré (rapport absent).\n",
          "| Indicateur | Avant | Après | Réduction |",
          "|---|---:|---:|---:|"]
    for label, bt, at, red in rows:
        rtxt = "N/A" if red is None else f"{red:+.1f} %"
        print(f"{label:42} {fmt(bt):>7} {fmt(at):>7} {rtxt:>10}")
        md.append(f"| {label} | {fmt(bt)} | {fmt(at)} | {rtxt} |")

    OUT_MD.write_text("\n".join(md) + "\n", encoding="utf-8")
    OUT_JSON.write_text(json.dumps(summary, indent=2, ensure_ascii=False), encoding="utf-8")
    print(f"\n[+] {OUT_MD.relative_to(ROOT)}")
    print(f"[+] {OUT_JSON.relative_to(ROOT)}")

    # --- Graphiques ---
    try:
        make_charts(rows)
    except Exception as e:
        print(f"  [!] Graphiques non générés: {e}")


def make_charts(rows):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    import numpy as np

    # Palette sobre, lisible (brand-neutral)
    C_BEFORE, C_AFTER = "#D1495B", "#2A9D8F"
    plt.rcParams.update({"font.size": 10, "axes.spines.top": False, "axes.spines.right": False})

    labels = [r[0].replace(" (", "\n(") for r in rows]
    before_vals = [r[1] if r[1] is not None else 0 for r in rows]
    after_vals = [r[2] if r[2] is not None else 0 for r in rows]
    has_after = any(r[2] is not None for r in rows)

    x = np.arange(len(labels))
    w = 0.38
    fig, ax = plt.subplots(figsize=(11, 6))
    b1 = ax.bar(x - w/2, before_vals, w, label="Avant (vulnérable)", color=C_BEFORE)
    if has_after:
        b2 = ax.bar(x + w/2, after_vals, w, label="Après (durci)", color=C_AFTER)
    ax.set_ylabel("Nombre de findings")
    ax.set_title("Audit de sécurité — comparaison BEFORE / AFTER")
    ax.set_xticks(x); ax.set_xticklabels(labels, fontsize=8)
    ax.legend()
    for bars in ([b1, b2] if has_after else [b1]):
        ax.bar_label(bars, padding=2, fontsize=8)
    fig.tight_layout()
    f1 = FIG_DIR / "before_after_bars.png"
    fig.savefig(f1, dpi=150); plt.close(fig)
    print(f"[+] {f1.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
