# Scénarios d'exploitation contrôlée (Phase C)

> **Périmètre** : laboratoire local CI/CD Goat uniquement. Aucune cible externe.
> **Règle d'honnêteté** : chaque scénario distingue ce qui est **VÉRIFIÉ** (preuve
> technique jointe) de ce qui est **DOCUMENTÉ** (méthode d'exploitation dont la
> réussite complète correspond à la résolution du défi CTFd associé). Aucune réussite
> n'est affirmée sans preuve.

Légende risque : 🔴 Critique · 🟠 Élevé · 🟡 Moyen.

---

## AT-01 — Exposition de secrets dans les dépôts (CICD-SEC-6)
| Champ | Détail |
|---|---|
| **Vulnérabilité** | Secrets/credentials versionnés dans le code ou l'historique Git |
| **Prérequis** | Accès en lecture à un dépôt (ou à sa source publique) |
| **Surface d'attaque** | Dépôts Gitea, historique des commits, fichiers de config |
| **Méthode** | Clonage puis analyse par **Gitleaks** (`detect`, historique inclus) |
| **Résultat** | ✅ **VÉRIFIÉ** : **64 secrets** détectés dans la source du lab. Les 3 dépôts de défi clonés (dodo, mad-hatter, white-rabbit) sont **propres sur leur branche par défaut** (résultat honnête — les secrets des défis sont cachés ailleurs : branches, credentials Jenkins). |
| **Preuve** | `security/gitleaks/gitleaks-cicd-goat.json` (64 findings) |
| **Impact** | Fuite de clés cloud/tokens → accès non autorisé, pivot |
| **Risque** | 🔴 Critique |
| **Remédiation** | Secrets hors du code (coffre), rotation, scan en pré-commit + CI (voir AT-remédiation) |

---

## AT-02 — Poisoned Pipeline Execution (PPE) (CICD-SEC-4)
| Champ | Détail |
|---|---|
| **Vulnérabilité** | La logique de pipeline est versionnée dans le dépôt et exécutée telle quelle |
| **Prérequis** | Capacité à pousser une branche / ouvrir une PR sur un dépôt déclencheur |
| **Surface d'attaque** | `Jenkinsfile`, `requirements.txt`, `conftest.py` exécutés par le pipeline |
| **Méthode** | **PPE direct** : modifier le `Jenkinsfile`. **PPE indirect (3-PE)** : modifier un fichier exécuté par le build (`conftest.py` chargé par `pytest`, ou `requirements.txt` installé par `pip`) pour injecter du code sur l'agent |
| **Résultat** | ✅ **VÉRIFIÉ (surface)** : le dépôt *white-rabbit* contient un `Jenkinsfile` qui exécute `sh`, `pip3 install -r requirements.txt` et `pytest` depuis le code du dépôt. La modification de l'un de ces fichiers entraîne une exécution de code sur l'agent Jenkins. ⏳ **DOCUMENTÉ** : l'exfiltration effective = résolution du défi CTFd. |
| **Preuve** | `attacks/pipeline-injection/PREUVE_white-rabbit_Jenkinsfile.groovy` |
| **Impact** | RCE sur l'agent, vol de secrets du pipeline, compromission des artefacts |
| **Risque** | 🔴 Critique |
| **Remédiation** | Pipeline hors dépôt ou protégé, exécution isolée, validation des PR externes |

---

## AT-03 — Insufficient Flow Control (CICD-SEC-1)
| Champ | Détail |
|---|---|
| **Vulnérabilité** | Un push/PR déclenche un build sans revue ni approbation |
| **Prérequis** | Droit de contribution sur un dépôt multibranch |
| **Surface d'attaque** | Jobs `WorkflowMultiBranchProject` (découverte auto des branches) |
| **Méthode** | Créer une branche → le pipeline s'exécute automatiquement → combiné à AT-02 = RCE |
| **Résultat** | ⏳ **DOCUMENTÉ** : 7 des 9 jobs Jenkins sont des multibranch (découverte auto vérifiée via l'API). L'absence de garde (approbation) est la condition de AT-02. |
| **Preuve** | `evidence/before/jenkins_jobs.txt` (7× `WorkflowMultiBranchProject`) |
| **Impact** | Exécution de code non revu, contournement des contrôles |
| **Risque** | 🟠 Élevé |
| **Remédiation** | Protection de branches, builds de PR en bac à sable, approbation manuelle |

---

## AT-04 — Dependency Chain Abuse (CICD-SEC-3)
| Champ | Détail |
|---|---|
| **Vulnérabilité** | Installation de dépendances non épinglées/non vérifiées pendant le build |
| **Prérequis** | Contrôle d'une dépendance (typosquat, version malveillante) ou d'un fichier de deps |
| **Surface d'attaque** | `pip install -r requirements.txt` exécuté par le pipeline white-rabbit |
| **Méthode** | Empoisonnement d'une dépendance / dependency confusion → code exécuté à l'install |
| **Résultat** | ✅ **VÉRIFIÉ (surface + mesure)** : le pipeline installe des deps non épinglées. Sur notre app de démo, Trivy remonte **51 vulnérabilités** de dépendances (3 CRITICAL, 21 HIGH). ⏳ exploitation active = documentée. |
| **Preuve** | `security/trivy/before-fs.json` ; `attacks/pipeline-injection/PREUVE_white-rabbit_Jenkinsfile.groovy` |
| **Impact** | Exécution de code, compromission de la chaîne d'approvisionnement |
| **Risque** | 🔴 Critique |
| **Remédiation** | Épinglage (hash), lockfiles, registre interne, SCA en CI (Trivy) |

---

## AT-05 — Permissions excessives / IAM (CICD-SEC-2)
| Champ | Détail |
|---|---|
| **Vulnérabilité** | Comptes/tokens disposant de plus de droits que nécessaire |
| **Prérequis** | Un compte à faible privilège (`alice`) |
| **Surface d'attaque** | Jenkins (RBAC), Gitea (droits dépôts), tokens CI |
| **Méthode** | Énumération des accès d'`alice` : endpoints d'admin, config de jobs, credentials |
| **Résultat** | ✅ **VÉRIFIÉ** : `alice` est authentifiée mais **correctement restreinte** sur `/script` (403), `/manage/credentials` (404) et `config.xml` (403) ; elle peut toutefois **énumérer les 9 jobs** et le contenu des folders. Base de référence IAM mesurée. |
| **Preuve** | `evidence/before/recon_phaseC.txt`, `evidence/before/jenkins_jobs.txt` |
| **Impact** | Selon la config : escalade, lecture de secrets, modification de jobs |
| **Risque** | 🟡 Moyen (sur ces endpoints) |
| **Remédiation** | RBAC strict, revue périodique, tokens à portée limitée et expiration |

---

## AT-06 — Mauvaise gestion des credentials (CICD-SEC-6)
| Champ | Détail |
|---|---|
| **Vulnérabilité** | Secrets en clair dans l'environnement du pipeline / imprimés dans les logs |
| **Prérequis** | Lecture d'un `Jenkinsfile` ou des logs de build |
| **Surface d'attaque** | Bloc `environment { }`, commandes `echo $SECRET` |
| **Méthode** | Recherche de secrets dans la définition de pipeline et les journaux |
| **Résultat** | ✅ **VÉRIFIÉ (démonstration)** : notre `vulnerable-environment/Jenkinsfile` illustre le motif (secret en `environment` + `echo` du secret) détecté par l'audit. Dans le lab, l'accès aux credentials Jenkins exige l'admin (AT-05). |
| **Preuve** | `vulnerable-environment/Jenkinsfile` vs `hardened-environment/Jenkinsfile` |
| **Impact** | Fuite de secrets via logs accessibles |
| **Risque** | 🟠 Élevé |
| **Remédiation** | `withCredentials` (masquage), jamais d'`echo` de secret, rotation |

---

## AT-07 — Risques liés aux runners/agents (CICD-SEC-5 PBAC)
| Champ | Détail |
|---|---|
| **Vulnérabilité** | Agents exécutant du code non fiable, conteneurs privilégiés |
| **Prérequis** | Exécution de code sur un agent (via AT-02) |
| **Surface d'attaque** | `jenkins-agent` (exécute les builds), `prod` (**privileged** + Docker-in-Docker) |
| **Méthode** | Depuis l'agent : accès au réseau interne, au socket Docker, pivot vers `prod` |
| **Résultat** | ✅ **VÉRIFIÉ (config)** : `prod` et les runners tournent en `privileged: true` (lecture du `docker-compose.yaml`). Un conteneur privilégié compromis permet une évasion vers l'hôte. |
| **Preuve** | `infrastructure/cicd-goat/docker-compose.yaml` (lignes `privileged: true`) |
| **Impact** | Évasion de conteneur, compromission de l'hôte/production |
| **Risque** | 🔴 Critique |
| **Remédiation** | Agents éphémères non privilégiés, pas de montage du socket Docker, isolation |

---

## AT-08 — Images et dépendances vulnérables (CICD-SEC-3)
| Champ | Détail |
|---|---|
| **Vulnérabilité** | Images de base obsolètes/non maintenues, CVE non corrigées |
| **Prérequis** | Accès à l'image (registre local / Docker CLI) |
| **Surface d'attaque** | Images des conteneurs du lab |
| **Méthode** | Analyse d'image avec **Trivy** (`image`) |
| **Résultat** | ✅ **VÉRIFIÉ** : l'image `cidersecurity/goat-prod` porte **1161 vulnérabilités** (31 CRITICAL, 444 HIGH) sur **Alpine 3.20.1 en fin de support**. |
| **Preuve** | `security/trivy/image-goat-prod.json` |
| **Impact** | Exploitation de CVE, exécution de code dans le conteneur |
| **Risque** | 🔴 Critique |
| **Remédiation** | Images minimales à jour, scan en CI, politique « no CRITICAL » (gate) |

---

## Synthèse Phase C
| ID | Scénario | Statut | Risque |
|---|---|---|---|
| AT-01 | Exposition de secrets | ✅ Vérifié (64) | 🔴 |
| AT-02 | PPE | ✅ Surface vérifiée | 🔴 |
| AT-03 | Insufficient Flow Control | ⏳ Documenté | 🟠 |
| AT-04 | Dependency Chain Abuse | ✅ Vérifié (51) | 🔴 |
| AT-05 | Permissions / IAM | ✅ Vérifié | 🟡 |
| AT-06 | Gestion des credentials | ✅ Démontré | 🟠 |
| AT-07 | Runners privilégiés | ✅ Config vérifiée | 🔴 |
| AT-08 | Images vulnérables | ✅ Vérifié (1161) | 🔴 |
