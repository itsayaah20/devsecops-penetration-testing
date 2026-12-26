# Méthodologie

## 1. Démarche générale
Le projet suit une démarche de **pentest CI/CD** structurée en 5 phases, alignée sur les
**OWASP Top 10 CI/CD Security Risks** et complétée par une **mesure objective avant/après**.

```
A. Infrastructure  →  B. Recon & audit  →  C. Exploitation  →  D. Durcissement  →  E. DevSecOps (CI)
                                   └──────────── Mesure BEFORE / AFTER ───────────┘
```

## 2. Outils et rôle
| Outil | Rôle | Mode d'exécution |
|---|---|---|
| **Docker / Compose** | Déploiement du lab | Natif |
| **Gitleaks** | Détection de secrets (code + historique) | Conteneur `zricethezav/gitleaks` |
| **Semgrep** | SAST (analyse statique) | Conteneur `semgrep/semgrep` |
| **Trivy** | Dépendances (SCA), secrets, misconfig, images | Conteneur `aquasec/trivy` |
| **Git / curl / API** | Reconnaissance, énumération | Natif |
| **GitHub Actions** | Intégration DevSecOps (notre pipeline) | GitHub |
| **Python (matplotlib)** | Comparaison BEFORE/AFTER, graphiques | Natif |

> Les outils de sécurité sont exécutés **via Docker** (non installés sur l'hôte) : reproductible
> et isolé. Un helper PowerShell (`security/scripts/Invoke-SecurityScan.ps1`) encapsule l'appel.

## 3. Deux environnements distincts
- **CI/CD Goat** = cible vulnérable auditée.
- **Pipeline GitHub Actions** (`.github/workflows/devsecops.yml`) = contrôle DevSecOps construit.

## 4. Protocole de mesure BEFORE / AFTER (Sujet 9, §5)
1. **BEFORE** : application de démo volontairement vulnérable (`vulnerable-environment/`).
2. Audit : Gitleaks + Semgrep + Trivy(fs+config) → rapports JSON horodatés.
3. **AFTER** : version durcie (`hardened-environment/`), chaque faiblesse corrigée.
4. Ré-audit avec les **mêmes outils et options**.
5. `scripts/compare_security.py` normalise, calcule les **taux de réduction**, génère le
   tableau comparatif et les graphiques.

**Règle d'intégrité** : un indicateur non mesuré est marqué **N/A**, jamais 0. Aucune donnée inventée.

## 5. Indicateurs suivis
Secrets (Gitleaks) · Findings SAST (Semgrep) · Vulnérabilités de dépendances (Trivy, par
sévérité) · Problèmes Docker/misconfig (Trivy) · Secrets (Trivy) · Tests d'attaque vérifiés ·
Contrôles de sécurité actifs.

## 6. Limites méthodologiques
- Déploiement **stack cœur** (sans GitLab) pour raisons de RAM → scénarios GitLab non couverts.
- Disque E: non partagé avec Docker → zone de transit C: (automatisée).
- Certains scénarios d'exploitation sont **documentés** (méthode) sans exécution complète,
  faute de temps ; ils sont explicitement signalés dans `attack-scenarios.md`.
