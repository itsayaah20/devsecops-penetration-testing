# demo-app — démonstration pipeline fail → pass (branche dédiée)
Vulnérabilité synthétique contrôlée (PyYAML 5.1, CVE CRITICAL corrigeables), sans aucun secret.
- Commit "vulnérable" : PyYAML==5.1  -> le gate CRITICAL **échoue**.
- Commit "corrigé"    : PyYAML==6.0.2 -> le gate **passe**.
Ne jamais fusionner cette branche dans main.
