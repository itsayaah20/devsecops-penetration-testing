#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
draw_architecture.py — Génère le schéma d'architecture du laboratoire CI/CD Goat
(+ distinction avec notre pipeline GitHub Actions).
Sortie : reports/figures/architecture.png et architecture.svg
"""
from pathlib import Path
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch, FancyArrowPatch

ROOT = Path(__file__).resolve().parents[1]
FIG = ROOT / "reports" / "figures"
FIG.mkdir(parents=True, exist_ok=True)

# Palette sobre
C_HOST = "#E9ECEF"
C_NET = "#DCEBF7"
C_GIT = "#2A9D8F"      # Gitea / source
C_CI = "#264653"       # Jenkins / CI
C_NEUTRAL = "#6C757D"  # CTFd
C_CLOUD = "#E9C46A"    # localstack
C_RISK = "#D1495B"     # prod (privilégié)
C_GH = "#457B9D"       # GitHub Actions (notre contrôle)
WHITE = "#FFFFFF"

fig, ax = plt.subplots(figsize=(13, 8.5))
ax.set_xlim(0, 130); ax.set_ylim(0, 100); ax.axis("off")

def box(x, y, w, h, color, title, sub="", tc=WHITE, fs=11, subfs=8.5, r=0.03):
    ax.add_patch(FancyBboxPatch((x, y), w, h, boxstyle=f"round,pad=0.4,rounding_size={r*100}",
                 linewidth=1.3, edgecolor=color, facecolor=color))
    ax.text(x + w/2, y + h/2 + (2 if sub else 0), title, ha="center", va="center",
            color=tc, fontsize=fs, fontweight="bold")
    if sub:
        ax.text(x + w/2, y + h/2 - 3.2, sub, ha="center", va="center", color=tc, fontsize=subfs)

def container(x, y, w, h, color, title, fc="none"):
    ax.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.5,rounding_size=2",
                 linewidth=1.6, edgecolor=color, facecolor=fc, linestyle="-"))
    ax.text(x + 2, y + h - 3.5, title, ha="left", va="center", color="#222",
            fontsize=10.5, fontweight="bold")

def arrow(p1, p2, label="", color="#333", style="-|>", rad=0.0, ls="-", off=0):
    ax.add_patch(FancyArrowPatch(p1, p2, arrowstyle=style, mutation_scale=14,
                 linewidth=1.5, color=color, connectionstyle=f"arc3,rad={rad}", linestyle=ls))
    if label:
        mx, my = (p1[0]+p2[0])/2, (p1[1]+p2[1])/2 + off
        ax.text(mx, my, label, ha="center", va="center", fontsize=8,
                color=color, style="italic",
                bbox=dict(boxstyle="round,pad=0.15", fc="white", ec="none", alpha=0.85))

# ---- Titre ----
ax.text(65, 97, "Architecture — Laboratoire CI/CD Goat (stack cœur) & pipeline DevSecOps",
        ha="center", fontsize=14, fontweight="bold", color="#111")

# ---- HÔTE ----
container(3, 6, 90, 84, "#999", "HÔTE Windows 11  •  Docker Desktop (WSL2)")

# Bandeau des ports
ax.add_patch(FancyBboxPatch((6, 81), 84, 6, boxstyle="round,pad=0.3,rounding_size=1.5",
             linewidth=1, edgecolor="#bbb", facecolor=C_HOST))
ax.text(48, 84, "Ports publiés sur localhost :  :8000 CTFd   :8080 Jenkins   :3000 Gitea   :8008 prod   :2222 SSH",
        ha="center", va="center", fontsize=9, color="#333")

# ---- Réseau Docker ----
container(6, 11, 84, 66, C_GH, "Réseau Docker bridge  « cicd-goat_goat »", fc=C_NET)

# ---- Conteneurs ----
box(10, 60, 20, 11, C_NEUTRAL, "CTFd", "défis / flags")
box(10, 40, 20, 11, C_GIT, "Gitea", "dépôts, tokens")
box(40, 40, 24, 11, C_CI, "jenkins-server", "pipelines, credentials")
box(40, 18, 24, 11, C_CI, "jenkins-agent", "exécution des builds")
box(10, 18, 20, 11, C_CLOUD, "localstack", "émulateur AWS", tc="#333")
box(70, 18, 22, 13, C_RISK, "prod", "Lighttpd + DinD\n(privileged)")

# ---- Flèches ----
arrow((30, 45.5), (40, 45.5), "webhook → déclenche", C_GIT, off=2)
arrow((52, 40), (52, 29), "SSH", C_CI, rad=0.0, off=0)
arrow((52, 18), (81, 18), "déploie", C_RISK, rad=-0.25, off=-2.5)
arrow((40, 21), (30, 21), "appelle", C_CLOUD, off=1.6)

# ---- GitHub Actions (notre contrôle, séparé) ----
container(99, 24, 28, 54, C_GH, "GitHub Actions (NOTRE contrôle)", fc="#EAF2F8")
ax.text(113, 72, "Pipeline DevSecOps\n.github/workflows/devsecops.yml", ha="center",
        va="center", fontsize=8.5, color="#222", fontweight="bold")
for i, (t, s) in enumerate([("Gitleaks", "secrets"), ("Semgrep", "SAST"),
                            ("Trivy", "deps / config"), ("Gate", "bloque si CRITICAL")]):
    yy = 60 - i*9
    box(101, yy, 24, 7, C_GH, t, s, fs=9.5, subfs=7.5)

ax.text(113, 20.5, "scanne l'app livrée (hardened)\nrapports SARIF → artefacts",
        ha="center", va="center", fontsize=7.5, color="#444", style="italic")

# Flèche conceptuelle lab -> ce que la CI aurait détecté
arrow((93, 46), (99, 46), "détecte\nces failles", C_GH, rad=0.0, off=4)

# ---- Légende frontières de confiance ----
ax.text(6, 4.2, "Frontières de confiance : hôte↔conteneurs · Gitea→Jenkins (PPE) · serveur↔agent (RCE) · "
        "Jenkins→prod · prod privilégié↔hôte (évasion) · pipelines↔secrets/deps",
        ha="left", va="center", fontsize=7.6, color="#555")

plt.tight_layout()
for ext in ("png", "svg"):
    out = FIG / f"architecture.{ext}"
    fig.savefig(out, dpi=160, bbox_inches="tight")
    print(f"[+] {out.relative_to(ROOT)}")
plt.close(fig)
