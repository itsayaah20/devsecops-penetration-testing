# 🎓 Fiche de défense — Soutenance

> Support de révision personnel. Objectif : **comprendre et défendre** chaque choix.
> Projet : Sujet 9 — DevSecOps Penetration Testing, audit d'une infrastructure CI/CD.

---

## 1. Pitch d'ouverture (30 secondes, à connaître par cœur)
> « J'ai audité une infrastructure CI/CD volontairement vulnérable, **CI/CD Goat**, en suivant
> l'**OWASP Top 10 CI/CD**. J'ai identifié et prouvé les failles (secrets, PPE, dépendances,
> conteneurs privilégiés), puis je les ai corrigées et j'ai construit un **pipeline DevSecOps
> GitHub Actions** qui détecte automatiquement ce type de failles. Enfin, j'ai **mesuré
> objectivement** l'amélioration avant/après. »

**La phrase qui structure tout :**
> *« Deux environnements : CI/CD Goat est la CIBLE que j'attaque ; mon pipeline GitHub Actions
> est le CONTRÔLE que je construis pour défendre. »*

---

## 2. Chiffres clés à retenir (par cœur)
| Chiffre | Signification |
|---|---|
| **6 conteneurs** | Stack cœur déployé (~1,8 Go RAM) |
| **9 / 7** | Pipelines Jenkins / dépôts Gitea inventoriés |
| **64** | Secrets trouvés dans la source du lab (Gitleaks) |
| **1161** | Vulnérabilités de l'image `goat-prod` (31 critiques) |
| **8 scénarios** | Dont 7 vérifiés avec preuve |
| **BEFORE → AFTER** | Secrets 2→0, SAST 14→0, deps 51→25, **CRITICAL 3→0**, misconfig 4→0 |
| **0 → 7** | Contrôles de sécurité automatisés |

---

## 3. Concepts à maîtriser (explications simples)

**CI/CD** : intégration/déploiement continus — automatisation build → test → déploiement.

**DevSecOps / shift-left** : intégrer la sécurité **au plus tôt** dans le cycle (dans le
pipeline), au lieu de tester à la fin.

**OWASP Top 10 CI/CD** : liste de référence des 10 risques majeurs des pipelines CI/CD.

**Les 3 familles d'outils :**
- **Gitleaks** = détection de **secrets** (clés, tokens) dans le code et l'historique Git.
- **Semgrep** = **SAST** (Static Application Security Testing) : analyse le **code source** pour
  trouver des bugs de sécurité (injection SQL, etc.).
- **Trivy** = **SCA** (dépendances vulnérables) + misconfig + scan d'**images Docker**.

**PPE (Poisoned Pipeline Execution)** : la logique du pipeline est **versionnée dans le dépôt**
(`Jenkinsfile`). Un attaquant qui peut pousser une branche la modifie → **exécution de code sur
l'agent**. *Direct* = modifier le Jenkinsfile ; *indirect (3PE)* = modifier un fichier exécuté
par le build (`requirements.txt`, `conftest.py`).

**Supply chain / Dependency Chain Abuse** : compromettre une **dépendance** (paquet, image) pour
exécuter du code pendant le build.

**Conteneur privilégié** (`privileged: true`) : conteneur avec quasi tous les droits de l'hôte →
s'il est compromis, risque d'**évasion vers la machine hôte**.

**Moindre privilège** : donner le **minimum** de droits nécessaires (comptes, tokens, workflow).

**SARIF** : format standard de rapport de sécurité, lisible par GitHub « Code scanning ».

**Épinglage par SHA** : référencer une action GitHub par son **hash de commit** (pas `@v4`) pour
éviter qu'une version malveillante soit injectée → protection **supply chain**.

**Frontière de confiance** : limite entre deux zones de niveaux de confiance différents ; chaque
franchissement est un point à sécuriser.

---

## 4. Questions probables du jury + réponses

### Architecture & choix techniques
**Q : Pourquoi ne pas avoir déployé GitLab / les 9 conteneurs ?**
R : Contrainte matérielle réelle : 7,6 Go de RAM Docker, GitLab Omnibus en réclame ~4 à lui
seul → risque d'OOM et d'instabilité. J'ai déployé le **stack cœur de 6 conteneurs** (~1,8 Go),
qui couvre **tous les scénarios demandés** (PPE, flow control, dependency abuse, PBAC, secrets).
C'est la **solution de repli documentée** explicitement prévue par le sujet (§8). GitLab reste
activable via le compose original.

**Q : Pourquoi exécuter les outils via Docker et pas les installer ?**
R : Reproductibilité et isolation : même version pour tout le monde, pas de pollution de la
machine, et c'est exactement ce qu'on fait en CI.

**Q : C'est quoi la différence entre CI/CD Goat et ton pipeline ?**
R : Goat = la **cible vulnérable** que j'audite. Mon pipeline GitHub Actions = le **contrôle
défensif** que je construis. L'un sert à attaquer, l'autre à défendre.

### Attaques
**Q : As-tu vraiment réussi les attaques ou tu les décris ?**
R : Je distingue honnêtement. **7 scénarios sur 8 sont vérifiés avec preuve** (fichiers dans
`evidence/` et `security/`). Exemple : j'ai cloné les dépôts et prouvé que le pipeline
`white-rabbit` exécute du code versionné (surface PPE). Le scénario AT-03 est documenté
(méthode) car son exploitation complète = résoudre le défi CTFd, hors temps imparti. **Je n'ai
jamais prétendu une réussite sans preuve.**

**Q : Explique concrètement le PPE sur white-rabbit.**
R : Le `Jenkinsfile` du dépôt contient `pip install -r requirements.txt` et `pytest`. Ces
commandes exécutent du code **venant du dépôt**. Si je modifie `requirements.txt`, `conftest.py`
ou le Jenkinsfile via une branche, mon code s'exécute sur l'agent Jenkins → vol de secrets, RCE.

**Q : Pourquoi l'image prod est-elle si grave (1161 vulns) ?**
R : Elle est basée sur **Alpine 3.20.1 en fin de support** (plus de correctifs) et c'est un
conteneur **privilégié**. Combinaison critique : beaucoup de CVE + fort impact si compromis.

### Remédiation & pipeline
**Q : Comment corriges-tu le PPE ?**
R : Pipeline figé (pas de script arbitraire du dépôt), **protection de branches**, approbation
des PR externes, exécution isolée, et secrets via `withCredentials` (masqués).

**Q : Pourquoi épingler les actions par SHA ?**
R : Un tag comme `@v4` est **mutable** : si le dépôt de l'action est compromis, `@v4` peut
pointer vers du code malveillant. Le **SHA** est immuable → protection supply chain.

**Q : Ton pipeline a d'abord échoué, pourquoi ?**
R : Le 1er run m'a appris 2 choses : (1) l'upload SARIF vers « Code scanning » exige **GitHub
Advanced Security**, indisponible sur dépôt privé gratuit → j'ai basculé en **artefacts** ;
(2) Gitleaks détectait les faux secrets du code-démo (il faisait son travail) → j'ai ajouté un
`.gitleaks.toml` qui allowliste le dossier pédagogique. Le pipeline est maintenant **vert**.

**Q : Pourquoi le gate bloque sur CRITICAL seulement ?**
R : Choix de **politique** : interdire une release s'il reste une faille **critique** (l'app
durcie en a 0). Les HIGH sont **remontés** dans l'artefact Trivy mais non bloquants, pour ne pas
figer la livraison sur des correctifs parfois indisponibles.

### Mesure BEFORE/AFTER
**Q : Comment garantis-tu que les chiffres ne sont pas inventés ?**
R : Un script Python (`compare_security.py`) **parse les vrais rapports JSON** des outils. Un
indicateur non mesuré est marqué **N/A**, jamais 0. Les rapports bruts sont dans le dépôt.

**Q : Pourquoi reste-t-il 25 vulnérabilités de dépendances après ?**
R : Résultat **honnête** : même les versions récentes portent des CVE résiduelles, mais **0
critique** (contre 3 avant) et HIGH divisées par ~2. Ça illustre que la gestion des dépendances
est un **processus continu**, d'où le gate en CI.

### Limites (assume-les, ne les cache pas)
**Q : Quelles sont les limites de ton travail ?**
R : (1) GitLab non déployé (RAM) → scénarios GitLab non couverts. (2) 1 scénario documenté sans
exécution complète. (3) PDF du rapport compilé via Overleaf (pas de LaTeX local). (4) Mesure
BEFORE/AFTER sur une app de démo représentative pour garantir des conditions identiques.
**Toutes sont documentées** — c'est de la rigueur, pas une faiblesse.

---

## 5. Déroulé de la démo (si demandée)
1. `docker compose -p cicd-goat ps` → le lab tourne.
2. Ouvrir Jenkins (:8080) + CTFd (:8000).
3. Lancer un scan : `Invoke-SecurityScan.ps1 -Tool gitleaks ...` → secrets trouvés.
4. Montrer la preuve PPE (`attacks/pipeline-injection/`).
5. `python scripts\compare_security.py` → tableau BEFORE/AFTER.
6. Onglet **Actions** du dépôt → pipeline **vert**.

---

## 6. Pièges à éviter
- ❌ Confondre CI/CD Goat et ton pipeline GitHub Actions.
- ❌ Dire « l'attaque a réussi » sans montrer la preuve.
- ❌ Présenter les limites comme des échecs → ce sont des **décisions justifiées**.
- ❌ Ne pas savoir ce que fait un outil → révise SAST / SCA / secrets (section 3).
- ✅ Toujours relier une faille à : **preuve → impact → remédiation**.

---

## 7. Mots-clés à placer
DevSecOps · shift-left · OWASP Top 10 CI/CD · SAST / SCA · PPE (direct/indirect) · supply chain ·
moindre privilège · épinglage SHA · frontières de confiance · conteneur privilégié · SARIF · gate.
