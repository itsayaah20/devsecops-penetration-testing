# Rapport LaTeX — compilation en PDF

`rapport.tex` est le rapport technique complet. **`rapport.pdf` (13 pages) est fourni compilé**
dans ce dossier.

> ✅ **PDF compilé et vérifié** avec **Tectonic 0.17.0** (moteur XeTeX) : 0 erreur, 0 débordement
> de marge, 0 glyphe manquant, table des matières et références croisées résolues. Le préambule
> est **compatible pdfLaTeX (Overleaf) ET XeTeX/LuaTeX** (bloc `\ifPDFTeX` : `inputenc`+`lmodern`
> sous pdfLaTeX, `fontspec` sinon). Pour régénérer le PDF, utiliser l'une des méthodes ci-dessous.

## Option A — Overleaf (recommandé, zéro installation)
1. Aller sur https://www.overleaf.com → *New Project* → *Upload Project*.
2. Téléverser `rapport.tex` **et** `architecture.png` (déjà présent dans ce dossier).
3. **(Optionnel) Logos de la page de titre** : ajouter `images.png` (logo EMSI) et
   `honoris.jpg` (logo Honoris) dans le même dossier. S'ils sont absents, le rapport compile
   quand même (un texte de repli s'affiche à la place grâce à `\IfFileExists`).
4. Moteur : **pdfLaTeX**. Cliquer *Recompile*.

> Le graphique avant/après est tracé **nativement en LaTeX** (pgfplots), aucune image requise.
> Le schéma d'architecture utilise `architecture.png` (fourni ici).

## Option B — Tectonic (léger, utilisé pour compiler ce PDF)
```powershell
# depuis reports/technical/ ; Tectonic télécharge les paquets à la 1re passe (cache réutilisé)
tectonic rapport.tex
```

## Option C — MiKTeX / TeX Live local
```powershell
# depuis reports/technical/
pdflatex rapport.tex
pdflatex rapport.tex   # 2e passe pour la table des matières
```

## Option D — Docker (si espace disque suffisant, >6 Go libres sur C:)
```powershell
docker run --rm -v "${PWD}\..:/data" -w /data/technical texlive/texlive:latest `
  sh -c "pdflatex rapport.tex && pdflatex rapport.tex"
```

Le PDF `rapport.pdf` est alors généré dans `reports/technical/`.
