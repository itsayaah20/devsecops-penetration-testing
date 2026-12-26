# DevSecOps Penetration Testing — Audit avancé d'une infrastructure CI/CD

> **EMSI 5CIR — Ethical Hacking & Pentesting · Sujet 9**
> Audit, exploitation contrôlée et durcissement d'une chaîne CI/CD, avec intégration
> d'outils DevSecOps et mesure objective avant/après.

---

## Problématique
Comment identifier et exploiter les vulnérabilités d'une infrastructure DevOps afin d'évaluer
les risques liés aux pipelines CI/CD, à la gestion des secrets et à la chaîne
d'approvisionnement logicielle ?

## Deux environnements à ne pas confondre
| | Rôle |
|---|---|
| **CI/CD Goat** (`infrastructure/`) | La **cible** vulnérable auditée et attaquée (laboratoire local). |
| **Notre pipeline GitHub Actions** (`.github/workflows/`) | Le **contrôle DevSecOps** que nous construisons pour détecter ces failles. |

## Architecture
![Architecture](reports/figures/architecture.png)

> Détails, Mermaid et frontières de confiance : [docs/architecture.md](docs/architecture.md).

## État du laboratoire (stack cœur, 6 conteneurs — voir `docs/architecture.md`)
| Service | URL | Login (lab) |
|---|---|---|
| CTFd (défis) | http://localhost:8000 | alice / alice |
| Jenkins | http://localhost:8080 | alice / alice |
| Gitea | http://localhost:3000 | thealice / thealice |
| prod (Lighttpd+DinD) | http://localhost:8008 | — |

> ⚠️ Identifiants **volontairement faibles du laboratoire pédagogique**. Aucun secret réel.

## Démarrage rapide
```powershell
# 1. Lancer le laboratoire (images déjà disponibles localement)
docker compose -f infrastructure/docker/docker-compose.core.yaml -p cicd-goat up -d
# Attendre ~5 min la configuration interne.

# 2. Lancer un audit (ex. Gitleaks)
.\security\scripts\Invoke-SecurityScan.ps1 -Tool gitleaks `
    -Source "E:\Ethical hacking\vulnerable-environment" `
    -OutFile "E:\Ethical hacking\security\gitleaks\report.json"

# 3. Arrêter le laboratoire
docker compose -p cicd-goat down
```

## Structure
```
infrastructure/   Lab CICD Goat (clone + compose cœur) et architecture
vulnerable-environment/ / hardened-environment/   App de démo BEFORE / AFTER
security/         Configs + rapports Gitleaks / Semgrep / Trivy + scripts
attacks/          Scénarios d'exploitation documentés (Phase C)
evidence/         Preuves horodatées (before / after)
reports/          Rapports techniques et comparatif avant/après
.github/workflows/ Pipeline DevSecOps GitHub Actions
docs/             architecture, méthodologie, scénarios, remédiation, résultats
```

## Avancement
- [x] **Phase A** — Déploiement + inventaire + architecture du lab
- [x] **Phase B** — Reconnaissance et audit (Gitleaks + Semgrep + Trivy)
- [x] **Phase C** — Exploitation contrôlée (8 scénarios OWASP CI/CD, 7 vérifiés)
- [x] **Phase D** — Durcissement / remédiation
- [x] **Phase E** — Pipeline GitHub Actions DevSecOps (**vert** ✅, 4 jobs)
- [x] **Méthodo BEFORE/AFTER** (mesurée) + rapport LaTeX + slides + script vidéo

> Pipeline en exécution réelle : onglet **Actions** du dépôt (déclenché à chaque push).
> Rapports Semgrep/Trivy disponibles en **artefacts** de chaque run.

## Limitation d'environnement documentée
- RAM Docker ~7,6 Go → déploiement **stack cœur** (sans GitLab Omnibus). Voir `docs/architecture.md §2`.
- Disque **E: non partagé** avec Docker Desktop → les scans passent par une zone de transit C:
  gérée automatiquement par `security/scripts/Invoke-SecurityScan.ps1`.
