# Scénarios d'exploitation contrôlée (Phase C)

> **Périmètre** : laboratoire local CI/CD Goat uniquement. Aucune cible externe.

## Taxonomie des statuts (rigueur méthodologique)
Chaque scénario est classé selon un niveau **précis** — une détection n'est **jamais** présentée
comme une exploitation :

| Niveau | Signification |
|---|---|
| **Identifié** | Faiblesse repérée par analyse (théorie / configuration), sans mesure. |
| **Vérifié — détection** | Prouvé par un **outil** ou une **mesure** reproductible (findings réels). |
| **Vérifié — configuration** | Prouvé par **lecture de configuration** (ex. `privileged: true`). |
| **Vérifié — test d'accès** | Prouvé par une **sonde d'autorisation** (ex. HTTP 403/404). |
| **Exploité (preuve d'impact)** | Exploitation **réellement exécutée** avec preuve d'impact. |
| **Documenté** | Méthode décrite ; exploitation complète **non exécutée** (hors temps/scope). |

> ⚠️ **Déclaration d'honnêteté** : dans ce projet, **aucun scénario n'atteint le niveau
> « Exploité (preuve d'impact) »**. Les résultats sont des **détections**, des **vérifications de
> configuration** et des **surfaces d'attaque prouvées**. L'exploitation active complète (ex.
> exfiltration via PPE, évasion de conteneur) reste **documentée**, car elle correspond à la
> résolution des défis CTFd / à des manipulations hors de la fenêtre de temps.

## Provenance des données
Les mesures proviennent de **deux cibles distinctes** — jamais confondues :
- **[LAB]** = laboratoire CI/CD Goat (ce qu'on audite/attaque).
- **[APP DÉMO]** = notre application de démonstration BEFORE/AFTER (`vulnerable-environment/` →
  `hardened-environment/`), utilisée pour mesurer objectivement le durcissement.

Légende risque : 🔴 Critique · 🟠 Élevé · 🟡 Moyen.

---

## AT-01 — Exposition de secrets dans les dépôts (CICD-SEC-6)
| Champ | Détail |
|---|---|
| **Vulnérabilité** | Secrets/credentials versionnés dans le code ou l'historique Git |
| **Prérequis** | Accès en lecture à un dépôt (ou à sa source) |
| **Surface d'attaque** | Dépôts Gitea, historique des commits, fichiers de config |
| **Méthode** | Analyse par **Gitleaks** (`detect`, historique inclus) |
| **Statut** | **Vérifié — détection** |
| **Résultat** | **[LAB]** 64 secrets détectés dans la source du lab. **[APP DÉMO]** 2 secrets dans `vulnerable-environment`. Les 3 dépôts de défi clonés (dodo, mad-hatter, white-rabbit) sont propres sur leur branche par défaut (résultat honnête). *Exploitation (usage des secrets) : Documenté, non exécutée.* |
| **Preuve** | `security/gitleaks/gitleaks-cicd-goat.json` [LAB] ; `security/gitleaks/before-app.json` [APP DÉMO] |
| **Impact** | Fuite de clés cloud/tokens → accès non autorisé, pivot |
| **Risque** | 🔴 Critique |
| **Remédiation** | Secrets hors du code (coffre), rotation, scan en pré-commit + CI |

---

## AT-02 — Poisoned Pipeline Execution (PPE) (CICD-SEC-4)
| Champ | Détail |
|---|---|
| **Vulnérabilité** | La logique de pipeline est versionnée dans le dépôt et exécutée telle quelle |
| **Prérequis** | Capacité à pousser une branche / ouvrir une PR sur un dépôt déclencheur |
| **Surface d'attaque** | `Jenkinsfile`, `requirements.txt`, `conftest.py` exécutés par le pipeline |
| **Méthode** | PPE direct (modifier le `Jenkinsfile`) ou indirect / 3PE (modifier un fichier exécuté par le build) |
| **Statut** | **Vérifié — configuration (surface)** · *Exploitation : Documenté* |
| **Résultat** | **[LAB]** Le dépôt *white-rabbit* contient un `Jenkinsfile` qui exécute `sh`, `pip3 install -r requirements.txt` et `pytest` depuis le code du dépôt → la modification de l'un de ces fichiers entraînerait une exécution de code sur l'agent. **La surface est prouvée ; l'exfiltration effective n'a pas été exécutée** (= défi CTFd). |
| **Preuve** | `attacks/pipeline-injection/PREUVE_white-rabbit_Jenkinsfile.groovy` [LAB] |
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
| **Méthode** | Créer une branche → build automatique → combiné à AT-02 = RCE |
| **Statut** | **Vérifié — configuration** · *Exploitation : Documenté* |
| **Résultat** | **[LAB]** 7 des 9 jobs Jenkins sont des multibranch (découverte auto vérifiée via l'API). L'absence de garde (approbation) est la condition de AT-02. *Déclenchement malveillant non exécuté.* |
| **Preuve** | `evidence/before/jenkins_jobs.txt` [LAB] (7× `WorkflowMultiBranchProject`) |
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
| **Statut** | **Vérifié — détection + surface** · *Exploitation : Documenté* |
| **Résultat** | **[LAB]** le pipeline installe des deps non épinglées (surface prouvée). **[APP DÉMO]** Trivy remonte 51 vulnérabilités de dépendances (3 CRITICAL, 21 HIGH). *Empoisonnement actif non exécuté.* |
| **Preuve** | `security/trivy/before-fs.json` [APP DÉMO] ; `attacks/pipeline-injection/PREUVE_white-rabbit_Jenkinsfile.groovy` [LAB] |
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
| **Statut** | **Vérifié — test d'accès** · *Escalade : non réalisée* |
| **Résultat** | **[LAB]** `alice` est authentifiée mais **restreinte** sur `/script` (403), `/manage/credentials` (404) et `config.xml` (403) ; elle peut énumérer les 9 jobs et le contenu des folders. Base IAM mesurée ; **aucune escalade de privilège exécutée**. |
| **Preuve** | `evidence/before/recon_phaseC.txt`, `evidence/before/jenkins_jobs.txt` [LAB] |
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
| **Statut** | **Vérifié — démonstration [APP DÉMO]** · *Sur le lab : Documenté* |
| **Résultat** | **[APP DÉMO]** notre `vulnerable-environment/Jenkinsfile` illustre le motif (secret en `environment` + `echo` du secret), détecté par l'audit. **[LAB]** l'accès aux credentials Jenkins exige l'admin (cf. AT-05) → non obtenu. |
| **Preuve** | `vulnerable-environment/Jenkinsfile` vs `hardened-environment/Jenkinsfile` [APP DÉMO] |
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
| **Méthode** | Depuis l'agent : accès réseau interne, socket Docker, pivot vers `prod` |
| **Statut** | **Vérifié — configuration** · *Évasion : non testée* |
| **Résultat** | **[LAB]** `prod` et les runners tournent en `privileged: true` (lecture du `docker-compose.yaml`). Un conteneur privilégié compromis **permettrait** une évasion vers l'hôte. **Évasion réelle non exécutée.** |
| **Preuve** | `infrastructure/cicd-goat/docker-compose.yaml` (lignes `privileged: true`) [LAB] |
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
| **Statut** | **Vérifié — détection** · *Exploitation CVE : Documenté* |
| **Résultat** | **[LAB]** l'image `cidersecurity/goat-prod` porte 1161 vulnérabilités (31 CRITICAL, 444 HIGH) sur Alpine 3.20.1 en fin de support. *Aucune CVE exploitée activement.* |
| **Preuve** | `security/trivy/image-goat-prod.json` [LAB] |
| **Impact** | Exploitation de CVE, exécution de code dans le conteneur |
| **Risque** | 🔴 Critique |
| **Remédiation** | Images minimales à jour, scan en CI, politique « no CRITICAL » (gate) |

---

## Synthèse Phase C
| ID | Scénario | Statut (taxonomie) | Source | Risque |
|---|---|---|---|---|
| AT-01 | Exposition de secrets | Vérifié — détection | LAB + APP DÉMO | 🔴 |
| AT-02 | PPE | Vérifié — surface ; exploitation documentée | LAB | 🔴 |
| AT-03 | Insufficient Flow Control | Vérifié — configuration | LAB | 🟠 |
| AT-04 | Dependency Chain Abuse | Vérifié — détection + surface | APP DÉMO + LAB | 🔴 |
| AT-05 | Permissions / IAM | Vérifié — test d'accès | LAB | 🟡 |
| AT-06 | Gestion des credentials | Vérifié — démonstration | APP DÉMO | 🟠 |
| AT-07 | Runners privilégiés | Vérifié — configuration | LAB | 🔴 |
| AT-08 | Images vulnérables | Vérifié — détection | LAB | 🔴 |

**Bilan honnête :** 8 scénarios **identifiés et vérifiés** (détection, configuration ou surface) ;
**0 exploité avec preuve d'impact** ; les exploitations actives sont **documentées**. Cette
distinction est volontaire et assumée — elle garantit qu'aucune détection n'est survendue comme
une compromission réussie.
