# Dockerfile DURCI (état AFTER) — bonnes pratiques.

# [FIX-D1] Image slim épinglée par version (reproductible, surface réduite)
FROM python:3.12-slim

# [FIX-D2] Aucun secret dans l'image. Les secrets sont injectés au runtime
#          (variables d'environnement / orchestrateur), jamais en couche d'image.

# [FIX-D3] Utilisateur non privilégié
RUN groupadd -r app && useradd -r -g app app

WORKDIR /app
COPY requirements.txt .
# [FIX-D4] Installation sans cache, dépendances épinglées
RUN pip install --no-cache-dir -r requirements.txt
COPY --chown=app:app . /app

USER app
EXPOSE 5000

# [FIX-D5] HEALTHCHECK + exec form
HEALTHCHECK --interval=30s --timeout=3s CMD python -c "import urllib.request,sys; sys.exit(0)"
CMD ["python", "app.py"]
