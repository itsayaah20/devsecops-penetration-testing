# Dockerfile VOLONTAIREMENT à mauvaises pratiques (état BEFORE)
# Trivy (config/misconfig) doit remonter plusieurs problèmes.

# [VULN-D1] Image de base non épinglée + distribution lourde et obsolète
FROM python:3.8

# [VULN-D2] Secret injecté en variable d'environnement (fuite dans l'historique d'image)
ENV AWS_SECRET_ACCESS_KEY="wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY"
ENV API_TOKEN="ghp_FAKE0000000000000000000000000000000000"

WORKDIR /app
COPY . /app

# [VULN-D3] Pas de --no-cache, pas de pinning d'index, exécution en root
RUN pip install -r requirements.txt

# [VULN-D4] Conteneur exécuté en root (aucun USER non privilégié)
EXPOSE 5000

# [VULN-D5] Pas de HEALTHCHECK, CMD en shell form
CMD python app.py
