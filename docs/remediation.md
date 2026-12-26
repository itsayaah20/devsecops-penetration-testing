# Durcissement et remédiation (Phase D)

Pour chaque faiblesse, la correction est **implémentée** dans `hardened-environment/` et/ou
dans le pipeline `.github/workflows/devsecops.yml`. Le laboratoire vulnérable est **conservé
intact** comme référence (règle §9).

## 1. Protection des secrets (AT-01, AT-06)
- **Avant** : secrets codés en dur (`app.py`), fichier `deploy.env` versionné, secret imprimé
  dans le `Jenkinsfile`.
- **Après** : secrets lus depuis l'environnement (`os.environ`), `.env.example` sans valeur
  réelle, `withCredentials` dans le Jenkinsfile (masquage), `.gitignore` bloquant `*.env`/clés.
- **CI** : job Gitleaks sur tout le dépôt (bloque un secret commité).

## 2. Moindre privilège (AT-05)
- RBAC strict (pas d'accès admin par défaut), tokens à portée et durée limitées.
- Pipeline GitHub Actions : `permissions: contents: read` par défaut, élévation ciblée
  (`security-events: write`) seulement là où c'est nécessaire.

## 3. Anti-PPE / validation des pipelines (AT-02, AT-03)
- Pipeline figé (`make build`) plutôt que script arbitraire du dépôt.
- Pas d'interpolation Groovy de variables contrôlables.
- Protection de branches + approbation des PR externes + builds de PR isolés.

## 4. Contrôle des dépendances (AT-04)
- Versions **épinglées et maintenues** (`hardened-environment/requirements.txt`).
- SCA en CI (Trivy fs) + **gate bloquant** sur CRITICAL/HIGH corrigeables.
- Résultat mesuré : vulnérabilités de deps **51 → 25** ; **CRITICAL 3 → 0**.

## 5. Sécurisation des images Docker (AT-08)
- **Avant** : `FROM python:3.8` non épinglé, secrets en `ENV`, exécution en root, pas de HEALTHCHECK.
- **Après** : `python:3.12-slim` épinglé, **aucun secret** dans l'image, **USER non root**,
  `--no-cache-dir`, `HEALTHCHECK`, `COPY --chown`.
- Résultat mesuré : misconfig Docker **4 → 0**.
- CI : scan d'image/config Trivy, politique « no CRITICAL ».

## 6. Restriction des runners (AT-07)
- Agents **éphémères et non privilégiés**, pas de montage du socket Docker.
- Séparation des environnements (build ≠ prod).

## 7. Durcissement du code applicatif (SAST)
| Faiblesse | Correctif |
|---|---|
| Injection SQL | Requêtes paramétrées (`?`) |
| Injection de commande | `shell=False` + validation d'IP |
| SSTI | Suppression du rendu de template utilisateur, échappement |
| Désérialisation YAML | `yaml.safe_load` |
| Hachage MD5 | PBKDF2-SHA256 + sel |
| `debug=True` | `debug=False`, bind localhost par défaut |

Résultat mesuré : findings SAST **14 → 0**, secrets (Gitleaks) **2 → 0**.

## 8. Intégration des contrôles en CI (Phase E)
Le pipeline `devsecops.yml` rejoue automatiquement Gitleaks + Semgrep + Trivy à chaque
push/PR, remonte les SARIF dans « Code scanning » et **bloque** selon la criticité.
Actions tierces **épinglées par SHA** (anti-supply-chain).
