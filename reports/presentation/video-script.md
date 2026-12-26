# Script — Démonstration vidéo (2 minutes)

> Objectif : prouver que le projet est **réel et fonctionnel** en 120 s. Montrer l'écran,
> parler clairement. Chronométrage indicatif.

## [0:00–0:15] Introduction
**Voix :** « Sujet 9 : audit DevSecOps d'une infrastructure CI/CD. J'audite le laboratoire
vulnérable CI/CD Goat, puis je durcis et je mesure l'amélioration. »
**Écran :** page de titre des slides, puis `docs/architecture.md`.

## [0:15–0:35] Le laboratoire tourne
**Voix :** « Le lab est déployé : 6 conteneurs Docker. »
**Écran — terminal :**
```powershell
docker compose -p cicd-goat ps
```
Puis ouvrir `http://localhost:8000` (CTFd) et `http://localhost:8080` (Jenkins, login alice).
Montrer les 9 pipelines `wonderland-*`.

## [0:35–0:60] Audit — détection réelle
**Voix :** « J'exécute les outils de sécurité via Docker. »
**Écran — terminal :**
```powershell
.\security\scripts\Invoke-SecurityScan.ps1 -Tool gitleaks `
  -Source "E:\Ethical hacking\vulnerable-environment" -OutFile ".\security\gitleaks\demo.json"
```
Montrer « leaks found ». Puis ouvrir `security/trivy/image-goat-prod.json` :
**« 1161 vulnérabilités sur l'image prod, dont 31 critiques. »**

## [0:60–0:85] Une attaque : PPE
**Voix :** « Surface d'attaque PPE : le pipeline exécute du code versionné dans le dépôt. »
**Écran :** ouvrir `attacks/pipeline-injection/PREUVE_white-rabbit_Jenkinsfile.groovy`,
surligner `pip install -r requirements.txt` et `pytest`.
**« Modifier ces fichiers = exécution de code sur l'agent. »**

## [0:85–1:05] Durcissement + pipeline CI
**Voix :** « Je corrige : secrets hors code, image non-root, dépendances épinglées. »
**Écran :** diff `vulnerable-environment/app.py` vs `hardened-environment/app.py` ;
puis `.github/workflows/devsecops.yml` — montrer `permissions: contents: read`,
les SHA épinglés et le **gate CRITICAL/HIGH**.

## [1:05–1:45] Résultats BEFORE / AFTER
**Voix :** « Je mesure objectivement. »
**Écran — terminal :**
```powershell
python scripts\compare_security.py
```
Montrer le tableau : secrets 2→0, SAST 14→0, misconfig 4→0, deps 51→25 (CRITICAL 3→0).
Ouvrir `reports/figures/before_after_bars.png`.

## [1:45–2:00] Conclusion
**Voix :** « Risques identifiés avec preuves, remédiations mesurées, 7 contrôles DevSecOps
automatisés. Approche shift-left validée. Merci. »
**Écran :** dernière slide.

---
### Conseils de tournage
- Pré-lancer le lab (5 min de config) **avant** d'enregistrer.
- Pré-télécharger les images Docker (éviter les barres de téléchargement).
- Outil : Xbox Game Bar (Win+G) ou OBS. Résolution 1080p.
