# Résultats

> **Provenance des données** — deux cibles distinctes, jamais confondues :
> **[LAB]** = laboratoire CI/CD Goat (audité) · **[APP DÉMO]** = notre application de
> démonstration (`vulnerable-environment/` → `hardened-environment/`) servant à mesurer le
> durcissement dans des conditions identiques.

## Versions des outils (reproductibilité)
| Outil | Version | Image Docker utilisée |
|---|---|---|
| Gitleaks | **8.30.1** | `zricethezav/gitleaks:latest` |
| Semgrep | **1.189.0** | `semgrep/semgrep:latest` |
| Trivy | **0.77.0** | `aquasec/trivy:latest` |

> ⚠️ Les images sont tirées en `:latest` (non figé) → pour une reproductibilité stricte,
> épingler par **digest** (`@sha256:...`). Les versions ci-dessus sont celles réellement
> utilisées lors des mesures de ce rapport (relevées dans les rapports JSON).

## 1. Comparaison BEFORE / AFTER — **[APP DÉMO]** (mesurée)

| Indicateur | Avant | Après | Réduction |
|---|---:|---:|---:|
| Secrets détectés (Gitleaks) | 2 | 0 | **−100 %** |
| Findings SAST (Semgrep) | 14 | 0 | **−100 %** |
| Vulnérabilités dépendances (Trivy) | 51 | 25 | **−51 %** |
| Problèmes Docker / misconfig (Trivy) | 4 | 0 | **−100 %** |
| Secrets détectés (Trivy) | 3 | 0 | **−100 %** |

> Source : `scripts/compare_security.py` → `reports/before-after/comparison.md` + `comparison.json`.
> Graphique : `reports/figures/before_after_bars.png`.

### Détail par sévérité — vulnérabilités de dépendances (Trivy)
| Sévérité | Avant | Après |
|---|---:|---:|
| CRITICAL | 3 | **0** |
| HIGH | 21 | 9 |
| MEDIUM | 22 | 13 |
| LOW | 5 | 3 |
| **Total** | **51** | **25** |

**Lecture** : le durcissement élimine **100 % des vulnérabilités CRITICAL** et réduit les HIGH
de 57 %. Les 25 vulnérabilités résiduelles (aucune critique) illustrent honnêtement que la
gestion des dépendances est un processus continu, d'où le **gate CI** sur CRITICAL/HIGH.

## 2. Mesures de l'audit du laboratoire — **[LAB]** (recon)
| Mesure | Valeur | Preuve |
|---|---|---|
| Pipelines Jenkins découverts | 9 (dont 7 multibranch) | `evidence/before/jenkins_jobs.txt` |
| Dépôts Gitea | 7 | `evidence/before/gitea_repos.txt` |
| Secrets dans la source du lab (Gitleaks) | 64 | `security/gitleaks/gitleaks-cicd-goat.json` |
| Vulnérabilités image `goat-prod` | 1161 (31 CRIT, 444 HIGH) | `security/trivy/image-goat-prod.json` |
| Conteneurs privilégiés | `prod`, `gitlab-runner`, `docker` | `docker-compose.yaml` |

## 3. Scénarios d'attaque
7 scénarios sur 8 avec statut **vérifié** (preuve jointe), 1 documenté (flow control).
Voir `docs/attack-scenarios.md`.

## 4. Contrôles de sécurité actifs (avant/après)
| Contrôle | Avant | Après |
|---|:--:|:--:|
| Détection de secrets en CI | ❌ | ✅ Gitleaks |
| SAST en CI | ❌ | ✅ Semgrep |
| SCA dépendances en CI | ❌ | ✅ Trivy |
| Scan misconfig/Docker en CI | ❌ | ✅ Trivy |
| Gate bloquant par criticité | ❌ | ✅ |
| Moindre privilège (permissions workflow) | ❌ | ✅ |
| Actions épinglées par SHA | ❌ | ✅ |
| **Total contrôles actifs** | **0** | **7** |

## 4bis. Démonstration pipeline fail → pass (P5) — **[CI]**
Preuve que le gate bloque réellement une vulnérabilité critique, puis laisse passer la correction
(branche dédiée `demo/pipeline-fail-pass`, vulnérabilité **synthétique** PyYAML, aucun secret) :

| Exécution | PyYAML | Gate CRITICAL | Résultat |
|---|---|---|---|
| 1 — vulnérable | 5.1 | **ÉCHEC** (3 CVE : CVE-2019-20477, CVE-2020-14343, CVE-2020-1747) | pipeline rouge |
| 2 — corrigé | 6.0.2 | **SUCCÈS** | pipeline vert |

> Preuves : `evidence/pipeline-demo/` (logs des deux exécutions + URLs). `main` reste inchangée.

## 5. Synthèse
Le durcissement supprime la totalité des secrets exposés, des findings SAST, des misconfig
Docker et des vulnérabilités **critiques** de dépendances sur l'application de démonstration,
et met en place **7 contrôles DevSecOps automatisés** là où il n'y en avait aucun.
