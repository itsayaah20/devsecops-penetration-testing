# Rapport LaTeX — compilation en PDF

`rapport.tex` est le rapport technique complet (prêt à compiler).

> ⚠️ **Le PDF n'a pas été compilé automatiquement** : aucun moteur LaTeX (pdflatex/tectonic)
> n'est installé sur la machine, et l'environnement Docker est sous contrainte d'espace disque
> (le pull d'une image TeX Live de ~4 Go risquait de saturer C:). La source `.tex` est le
> livrable LaTeX ; la génération du PDF se fait en 30 s par l'une des méthodes ci-dessous.

## Option A — Overleaf (recommandé, zéro installation)
1. Aller sur https://www.overleaf.com → *New Project* → *Upload Project*.
2. Téléverser `rapport.tex` **et** le dossier `../figures/` (ou ajuster le chemin de la figure).
3. Moteur : **pdfLaTeX**. Cliquer *Recompile*.

Astuce chemin figure : sur Overleaf, place `before_after_bars.png` à côté du `.tex` et remplace
`../figures/before_after_bars.png` par `before_after_bars.png`.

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
