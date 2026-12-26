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

> Comment **identifier et exploiter** les vulnérabilités d'une infrastructure DevOps
> pour évaluer les risques liés aux **pipelines CI/CD**, à la **gestion des secrets**
> et à la **chaîne d'approvisionnement** ?

Deux environnements à ne pas confondre :
- **CI/CD Goat** = la *cible* vulnérable auditée
- **Notre pipeline GitHub Actions** = le *contrôle* DevSecOps construit

---

# Démarche en 5 phases

| Phase | Contenu |
|---|---|
| A | Déploiement + architecture du lab |
| B | Reconnaissance & audit (Gitleaks, Semgrep, Trivy) |
| C | Exploitation contrôlée (OWASP Top 10 CI/CD) |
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

| ID | Scénario | Statut | Risque |
|---|---|---|---|
| AT-01 | Exposition de secrets | ✅ 64 | 🔴 |
| AT-02 | Poisoned Pipeline Execution | ✅ surface | 🔴 |
| AT-04 | Dependency Chain Abuse | ✅ 51 | 🔴 |
| AT-07 | Runners privilégiés | ✅ config | 🔴 |
| AT-08 | Images vulnérables | ✅ 1161 | 🔴 |

*Chaque attaque : preuve vérifiable (aucun résultat inventé).*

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
4. **Gate bloquant** sur CRITICAL/HIGH

✅ Permissions **moindre privilège** · ✅ Actions **épinglées par SHA** (anti-supply-chain)
✅ Rapports **SARIF** → onglet *Code scanning*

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
