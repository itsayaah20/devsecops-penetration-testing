# Rapport LaTeX — compilation en PDF

`rapport.tex` est le rapport technique complet (prêt à compiler).

> ⚠️ **Le PDF n'a pas été compilé automatiquement** : aucun moteur LaTeX (pdflatex/tectonic)
> n'est installé sur la machine, et l'environnement Docker est sous contrainte d'espace disque
> (le pull d'une image TeX Live de ~4 Go risquait de saturer C:). La source `.tex` est le
> livrable LaTeX ; la génération du PDF se fait en 30 s par l'une des méthodes ci-dessous.

## Option A — Overleaf (recommandé, zéro installation)
1. Aller sur https://www.overleaf.com → *New Project* → *Upload Project*.
2. Téléverser `rapport.tex` **et** `architecture.png` (déjà présent dans ce dossier).
3. **(Optionnel) Logos de la page de titre** : ajouter `images.png` (logo EMSI) et
   `honoris.jpg` (logo Honoris) dans le même dossier. S'ils sont absents, le rapport compile
   quand même (un texte de repli s'affiche à la place grâce à `\IfFileExists`).
4. Moteur : **pdfLaTeX**. Cliquer *Recompile*.

> Le graphique avant/après est tracé **nativement en LaTeX** (pgfplots), aucune image requise.
> Le schéma d'architecture utilise `architecture.png` (fourni ici).

## Option B — MiKTeX / TeX Live local
```powershell
# depuis reports/technical/
pdflatex rapport.tex
pdflatex rapport.tex   # 2e passe pour la table des matières
```

## Option C — Docker (si espace disque suffisant, >6 Go libres sur C:)
```powershell
docker run --rm -v "${PWD}\..:/data" -w /data/technical texlive/texlive:latest `
  sh -c "pdflatex rapport.tex && pdflatex rapport.tex"
```

Le PDF `rapport.pdf` est alors généré dans `reports/technical/`.
