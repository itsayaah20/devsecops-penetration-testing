# Installation et utilisation

## 1. Prérequis
- Windows 11 + **Docker Desktop** (backend WSL2) démarré.
- Git, Python 3.12+.
- RAM Docker conseillée : ≥ 6 Go pour le stack cœur.
- Les outils Gitleaks/Semgrep/Trivy **ne s'installent pas** : ils tournent via Docker.

> ⚠️ **Disque C:** Docker Desktop (WSL2) stocke ses images sur C:. Prévoir plusieurs Go libres.
> Le disque **E: n'est pas partagé** avec Docker dans cet environnement : les scans passent par
> une zone de transit sur C: gérée automatiquement par le helper.

## 2. Déploiement du laboratoire (stack cœur)
```powershell
# Depuis la racine du projet
docker compose -f infrastructure/docker/docker-compose.core.yaml -p cicd-goat up -d
# Patienter ~5 min (configuration interne des conteneurs).
```
Vérification :
```powershell
docker compose -p cicd-goat ps
curl.exe -s -o NUL -w "%{http_code}" http://localhost:8000   # CTFd -> 200
```
Accès (lab) : CTFd `http://localhost:8000` (alice/alice) · Jenkins `:8080` (alice/alice) ·
Gitea `:3000` (thealice/thealice).

### Variante : déploiement complet avec GitLab (si ≥ 12 Go RAM)
```powershell
docker compose -f infrastructure/cicd-goat/docker-compose.yaml -p cicd-goat-full up -d
```

## 3. Lancer les audits de sécurité
```powershell
$h = ".\security\scripts\Invoke-SecurityScan.ps1"
# BEFORE
& $h -Tool gitleaks    -Source "E:\Ethical hacking\vulnerable-environment" -OutFile "E:\Ethical hacking\security\gitleaks\before-app.json"
& $h -Tool semgrep     -Source "E:\Ethical hacking\vulnerable-environment" -OutFile "E:\Ethical hacking\security\semgrep\before-app.json"
& $h -Tool trivy-fs    -Source "E:\Ethical hacking\vulnerable-environment" -OutFile "E:\Ethical hacking\security\trivy\before-fs.json"
& $h -Tool trivy-config -Source "E:\Ethical hacking\vulnerable-environment" -OutFile "E:\Ethical hacking\security\trivy\before-config.json"
# AFTER : remplacer vulnerable-environment par hardened-environment et before- par after-
# Scan d'une image : -Tool trivy-image -Source "cidersecurity/goat-prod:latest" -OutFile ...
```

## 4. Générer le comparatif BEFORE/AFTER
```powershell
python -m pip install -r requirements.txt   # matplotlib, etc.
python scripts\compare_security.py
# Sorties : reports/before-after/comparison.{md,json} + reports/figures/before_after_bars.png
```

## 5. Pipeline GitHub Actions (notre contrôle DevSecOps)
- Fichier : `.github/workflows/devsecops.yml`.
- S'exécute sur **GitHub** (push/PR/manuel), pas en local.
- Pousser le projet dans un dépôt GitHub **privé** (ne jamais publier le lab vulnérable).
- Résultats dans l'onglet **Security → Code scanning** (SARIF).

## 6. Arrêt / nettoyage
```powershell
docker compose -p cicd-goat down            # arrêter le lab (garde les volumes)
docker compose -p cicd-goat down -v         # + supprimer les volumes
```

## 7. Dépannage
| Symptôme | Cause / solution |
|---|---|
| Gitea page blanche | Rafraîchir (connu). |
| Un service ne démarre pas | Augmenter CPU/RAM Docker ; attendre 5 min. |
| `scanned ~0 bytes` (scan) | Disque de la source non partagé avec Docker → utiliser le helper (transit C:). |
| Docker « unable to start » | Disque C: plein → libérer de l'espace, relancer Docker Desktop. |
