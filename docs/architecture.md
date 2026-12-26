# Architecture technique — Laboratoire CI/CD Goat

> Projet : **Sujet 9 — DevSecOps Penetration Testing : audit avancé d'une infrastructure CI/CD**
> EMSI 5CIR — Ethical Hacking & Pentesting
> Laboratoire : [CI/CD Goat](https://github.com/cider-security-research/cicd-goat) (Palo Alto Networks / Cider Security)

---

## 1. Vue d'ensemble

CI/CD Goat est une infrastructure CI/CD **volontairement vulnérable**, conçue pour pratiquer
les **[OWASP Top 10 CI/CD Security Risks](https://owasp.org/www-project-top-10-ci-cd-security-risks/)**.
Elle reconstitue une chaîne DevOps réaliste : un serveur Git, un orchestrateur de pipelines,
des agents d'exécution, un émulateur cloud et un environnement de production.

Le projet contient **11 défis** (thème « Alice au pays des merveilles »), chacun ciblant un
vecteur d'attaque CI/CD principal (PPE, Insufficient Flow Control, Dependency Chain Abuse,
PBAC, exposition de secrets, etc.).

> ⚠️ **Distinction fondamentale** (exigence du sujet) :
> - **CI/CD Goat** = la *cible* vulnérable que nous auditons et attaquons.
> - **Notre pipeline GitHub Actions** (`.github/workflows/devsecops.yml`) = le *contrôle
>   DevSecOps* que **nous construisons** pour détecter ce type de failles. Ce sont deux choses
>   différentes qu'il ne faut jamais confondre.

---

## 2. Composants déployés

### 2.1 Décision de déploiement (contrainte matérielle)

L'environnement complet compte **9 conteneurs**. Or le moteur Docker local ne dispose que de
**~7,6 Go de RAM**. Le conteneur **GitLab Omnibus** réclame à lui seul ~4 Go, et avec
`gitlab-runner` + `docker` (DinD) il aurait saturé la mémoire et rendu tout le lab instable.

Conformément au §8 du cahier des charges (« si le déploiement complet est trop coûteux en
ressources, identifie les composants indispensables et propose une solution de repli
documentée »), nous déployons un **stack cœur de 6 conteneurs** :

| Déployé (stack cœur) | Retiré (fallback documenté) |
|---|---|
| jenkins-server, jenkins-agent | gitlab (Omnibus ~4 Go) |
| gitea | gitlab-runner |
| ctfd | docker (DinD autonome lié au registre GitLab) |
| localstack | |
| prod | |

**Consommation mesurée du stack cœur : ~1,8 Go de RAM** (voir `evidence/`), donc stable avec
une large marge. Les scénarios exigés par le sujet (PPE, Insufficient Flow Control, Dependency
Chain Abuse, PBAC, exposition de secrets) sont **tous couverts** par Jenkins + Gitea + prod.
GitLab reste activable séparément via le compose original si nécessaire.

> Fichier de déploiement : [`infrastructure/docker/docker-compose.core.yaml`](../infrastructure/docker/docker-compose.core.yaml)
> Compose original conservé intact : [`infrastructure/cicd-goat/docker-compose.yaml`](../infrastructure/cicd-goat/docker-compose.yaml)

### 2.2 Rôle de chaque composant

| Service | Image | Rôle dans la chaîne CI/CD | Exposé sur l'hôte |
|---|---|---|---|
| **jenkins-server** | `cidersecurity/goat-jenkins-server` | Orchestrateur de pipelines (jobs, credentials, folders) | `:8080` (UI), `:50000` (agents JNLP) |
| **jenkins-agent** | `cidersecurity/goat-jenkins-agent` | Nœud d'exécution des builds (SSH) | interne (`22/tcp`) |
| **gitea** | `cidersecurity/goat-gitea` | Serveur Git (dépôts, webhooks, tokens) | `:3000` |
| **ctfd** | `cidersecurity/goat-ctfd` | Plateforme de défis (énoncés, indices, validation des flags) | `:8000` |
| **localstack** | `localstack/localstack:3.0.2` | Émulateur de services AWS (S3, IAM…) pour scénarios cloud | interne (`:4566`) |
| **prod** | `cidersecurity/goat-prod` | Cible de « production » : Lighttpd + Docker-in-Docker, **privileged** | `:8008` (web), `:2222` (SSH) |

---

## 3. Schéma d'architecture

![Architecture du laboratoire CI/CD Goat et du pipeline DevSecOps](../reports/figures/architecture.png)

> Image générée par [`scripts/draw_architecture.py`](../scripts/draw_architecture.py)
> (versions `reports/figures/architecture.png` et `.svg`).

### Version Mermaid (rendue automatiquement par GitHub)

```mermaid
flowchart LR
  subgraph HOST["HÔTE Windows 11 — Docker Desktop (WSL2)"]
    subgraph NET["Réseau Docker bridge « cicd-goat_goat »"]
      CTFD["CTFd<br/>défis / flags<br/>:8000"]
      GITEA["Gitea<br/>dépôts, tokens<br/>:3000"]
      JS["jenkins-server<br/>pipelines, credentials<br/>:8080"]
      JA["jenkins-agent<br/>exécution des builds"]
      LS["localstack<br/>émulateur AWS"]
      PROD["prod<br/>Lighttpd + DinD<br/>(privileged) :8008/:2222"]
      GITEA -- "webhook → déclenche" --> JS
      JS -- "SSH" --> JA
      JA -- "déploie" --> PROD
      JA -- "appelle" --> LS
    end
  end

  subgraph GH["GitHub Actions — NOTRE contrôle DevSecOps"]
    direction TB
    GL["Gitleaks (secrets)"] --> SG["Semgrep (SAST)"] --> TR["Trivy (deps/config)"] --> GATE["Gate — bloque si CRITICAL"]
  end

  NET -. "détecte ces failles" .-> GH

  classDef risk fill:#D1495B,stroke:#9c2a3a,color:#fff;
  classDef ci fill:#264653,stroke:#17323d,color:#fff;
  classDef git fill:#2A9D8F,stroke:#1f7267,color:#fff;
  class PROD risk;
  class JS,JA ci;
  class GITEA git;
```

### Version ASCII (pour le rapport hors ligne)

```
                        HÔTE Windows 11 (Docker Desktop / WSL2)
  ┌──────────────────────────────────────────────────────────────────────────┐
  │  Ports publiés sur localhost                                               │
  │   :8000 CTFd    :8080 Jenkins    :3000 Gitea    :8008 prod/web   :2222 SSH │
  └───┬─────────────┬───────────────┬────────────────┬───────────────┬────────┘
      │             │               │                │               │
  ┌───▼─────────────▼───────────────▼────────────────▼───────────────▼────────┐
  │                  Réseau Docker bridge  « cicd-goat_goat »                   │
  │                                                                            │
  │   ┌─────────┐      webhooks / git     ┌───────────────┐                    │
  │   │  CTFd   │                         │    Gitea      │  (dépôts, tokens)  │
  │   │ (défis) │                         │  git server   │                    │
  │   └─────────┘                         └───────┬───────┘                    │
  │                                               │ déclenche                   │
  │                                      ┌────────▼────────┐  SSH   ┌─────────┐ │
  │                                      │ jenkins-server  │──────► │ jenkins │ │
  │                                      │  (pipelines,    │        │  agent  │ │
  │                                      │   credentials)  │        │ (build) │ │
  │                                      └────────┬────────┘        └────┬────┘ │
  │                                               │ déploie              │      │
  │                       ┌──────────────┐        │        exécute du    │      │
  │                       │  localstack  │◄───────┘        code/artefacts │      │
  │                       │  (AWS emul.) │                               ▼      │
  │                       └──────────────┘                      ┌──────────────┐│
  │                                                             │     prod     ││
  │                                                             │ Lighttpd +   ││
  │                                                             │ DinD (privil)││
  │                                                             └──────────────┘│
  └────────────────────────────────────────────────────────────────────────────┘
```

---

## 4. Frontières de confiance (Trust Boundaries)

| # | Frontière | Enjeu de sécurité |
|---|---|---|
| TB1 | Hôte ↔ conteneurs (ports publiés) | Surface d'exposition : UI/API accessibles, auth faible |
| TB2 | Gitea ↔ Jenkins (webhooks / tokens) | Un push ou une PR peut déclencher un pipeline → **PPE** |
| TB3 | jenkins-server ↔ jenkins-agent | Le code de pipeline s'exécute sur l'agent → fuite de secrets, RCE |
| TB4 | Jenkins ↔ prod (déploiement) | Un build compromis atteint la « production » |
| TB5 | prod (privileged + DinD) ↔ hôte | Conteneur privilégié = risque d'évasion |
| TB6 | Pipelines ↔ credentials/secrets | Secrets injectés dans les builds, exfiltrables |
| TB7 | Pipelines ↔ dépendances externes | **Dependency Chain Abuse** (paquets, images) |

Chaque franchissement de frontière est un **vecteur d'attaque** analysé en Phase B/C.

---

## 5. Comptes et accès (laboratoire uniquement)

| Service | URL | Utilisateur | Mot de passe |
|---|---|---|---|
| CTFd | http://localhost:8000 | `alice` | `alice` |
| Jenkins | http://localhost:8080 | `alice` | `alice` |
| Gitea | http://localhost:3000 | `thealice` | `thealice` |

> Ces identifiants sont ceux, **publics et volontairement faibles**, du laboratoire pédagogique.
> Aucun secret réel n'est utilisé. Comptes `admin` / `red-queen` hors périmètre (règle du lab).

---

## 6. Correspondance OWASP Top 10 CI/CD ↔ scénarios du projet

| OWASP CI/CD | Scénario Phase C | Composants concernés |
|---|---|---|
| CICD-SEC-1 Insufficient Flow Control | Modification de pipeline non contrôlée | Gitea → Jenkins |
| CICD-SEC-2 Inadequate IAM | Permissions excessives comptes/tokens | Gitea, Jenkins |
| CICD-SEC-3 Dependency Chain Abuse | Paquet/image malveillant | jenkins-agent, prod |
| CICD-SEC-4 PPE | Poisoned Pipeline Execution | Gitea → Jenkins → agent |
| CICD-SEC-5 PBAC | Pipeline-Based Access Controls | jenkins-agent → prod/localstack |
| CICD-SEC-6 Credential Hygiene | Secrets mal gérés | Jenkins credentials, dépôts |
| CICD-SEC-7 Insecure System Config | Config Jenkins/Gitea | tous |
| CICD-SEC-8 Ungoverned 3rd-party | Plugins/scripts tiers | Jenkins |
| CICD-SEC-9 Improper Artifact Integrity | Artefacts non signés | agent → prod |
| CICD-SEC-10 Insufficient Logging | Traçabilité | tous |

---

*Document généré en Phase A. Les preuves (captures, sorties de commandes) sont dans `evidence/`.*
