---
marp: true
theme: default
paginate: true
header: 'DevSecOps Penetration Testing — CI/CD'
footer: 'EMSI 5CIR — Ethical Hacking & Pentesting'
---

<!-- _class: lead -->
# DevSecOps Penetration Testing
## Audit avancé d'une infrastructure CI/CD
**Sujet 9 — EMSI 5CIR**

Laboratoire : CI/CD Goat · Outils : Gitleaks, Semgrep, Trivy, GitHub Actions

---

# Problématique

> Comment **identifier, vérifier et analyser** les vulnérabilités d'une infrastructure
> DevOps — **pipelines CI/CD**, **gestion des secrets**, **chaîne d'approvisionnement** —
> puis **mesurer** l'efficacité d'un durcissement DevSecOps ?

Deux environnements à ne pas confondre :
- **CI/CD Goat** = la *cible* vulnérable auditée
- **Notre pipeline GitHub Actions** = le *contrôle* DevSecOps construit

*Portée : identification + vérification + mesure. Exploitation active **documentée**, non exécutée (rigueur).*

---

# Démarche en 5 phases

| Phase | Contenu |
|---|---|
| A | Déploiement + architecture du lab |
| B | Reconnaissance & audit (Gitleaks, Semgrep, Trivy) |
| C | Étude contrôlée des scénarios (OWASP Top 10 CI/CD) |
| D | Durcissement / remédiation |
| E | Intégration DevSecOps (GitHub Actions) |

➡️ + **mesure objective BEFORE / AFTER**

---

# Architecture (stack cœur)

6 conteneurs Docker (~1,8 Go RAM) :
**Jenkins + agent · Gitea · CTFd · LocalStack · prod (privileged)**

- Contrainte RAM 7,6 Go → GitLab Omnibus écarté (**repli documenté**)
- Frontières de confiance : Gitea→Jenkins, serveur↔agent, Jenkins→prod,
  conteneur privilégié↔hôte

*Inventaire réel : 9 pipelines Jenkins, 7 dépôts Gitea.*

---

# Scénarios d'attaque (OWASP Top 10 CI/CD)

| ID | Scénario | Statut (vérifié) | Risque |
|---|---|---|---|
| AT-01 | Exposition de secrets | Détection (64) | 🔴 |
| AT-02 | Poisoned Pipeline Execution | Surface vérifiée | 🔴 |
| AT-04 | Dependency Chain Abuse | Détection (51) | 🔴 |
| AT-07 | Runners privilégiés | Configuration | 🔴 |
| AT-08 | Images vulnérables | Détection (1161) | 🔴 |

**0 scénario « exploité avec preuve d'impact »** — détections / configurations / surfaces vérifiées ;
exploitations actives **documentées** (honnêteté méthodologique).

---

# Preuve — PPE (white-rabbit)

Le pipeline exécute du code **versionné dans le dépôt** :
```groovy
sh "pip3 install -r requirements.txt"
sh "pytest"
```
➡️ Modifier `Jenkinsfile`, `requirements.txt` ou `conftest.py`
= **exécution de code sur l'agent Jenkins** (PPE direct + indirect)

Preuve : `attacks/pipeline-injection/PREUVE_white-rabbit_Jenkinsfile.groovy`

---

# Durcissement (Phase D)

- 🔑 Secrets hors code → coffre, `withCredentials`, `.gitignore`
- 👤 Moindre privilège (RBAC, permissions workflow)
- 🧬 Anti-PPE : pipeline figé, protection de branches
- 📦 Dépendances épinglées + SCA en CI
- 🐳 Images minimales **non-root**, épinglées, sans secret
- 🏃 Runners éphémères non privilégiés

---

# Pipeline DevSecOps (Phase E)

`.github/workflows/devsecops.yml` — à chaque push/PR :
1. **Gitleaks** (secrets) 2. **Semgrep** (SAST) 3. **Trivy** (deps/config)
4. **Gate bloquant** sur **CRITICAL** (`ignore-unfixed`) ; HIGH remontés, non bloquants

✅ Permissions **moindre privilège** · ✅ Actions **épinglées par SHA** (anti-supply-chain)
✅ Rapports **SARIF** en artefacts (Code Scanning si GHAS — repo privé)

---

# Démonstration : le gate bloque réellement

Vulnérabilité **synthétique et contrôlée** (PyYAML) sur une branche dédiée
`demo/pipeline-fail-pass` — **`main` jamais modifiée**, aucun secret réel :

| Run | PyYAML | Gate CRITICAL | Résultat |
|---|---|---|---|
| 1 | 5.1 | ❌ 3 CVE CRITICAL | pipeline **rouge** |
| 2 | 6.0.2 | ✅ | pipeline **vert** |

➡️ Boucle DevSecOps **détecter → corriger → valider**
Preuves (logs + captures) : `evidence/pipeline-demo/`

---

# Résultats — BEFORE / AFTER

| Indicateur | Avant | Après | Réduction |
|---|---:|---:|---:|
| Secrets (Gitleaks) | 2 | 0 | **−100 %** |
| SAST (Semgrep) | 14 | 0 | **−100 %** |
| Deps (Trivy) | 51 | 25 | −51 % |
| — dont CRITICAL | 3 | **0** | **−100 %** |
| Misconfig Docker | 4 | 0 | **−100 %** |
| Contrôles actifs | 0 | **7** | +7 |

---

# Conclusion

- Risques CI/CD identifiés **avec preuves** (OWASP Top 10 CI/CD)
- Remédiations **implémentées et mesurées**
- **7 contrôles DevSecOps automatisés** là où il n'y en avait aucun
- Approche **shift-left** validée objectivement

**Limites assumées :** stack sans GitLab (RAM), certains scénarios documentés.

---

<!-- _class: lead -->
# Merci
### Questions ?

Dépôt : code, scripts, preuves (`evidence/`, `security/`), rapport LaTeX.

---

# Export de cette présentation

```bash
# PPTX
npx @marp-team/marp-cli slides.md --pptx -o slides.pptx
# PDF
npx @marp-team/marp-cli slides.md --pdf -o slides.pdf
```
Ou extension **Marp for VS Code** → *Export slide deck*.
