"""
Taskboard API — application de DÉMONSTRATION volontairement vulnérable (état BEFORE).
⚠️ NE PAS déployer en production. Faiblesses injectées pour l'audit DevSecOps.
Tous les "secrets" ci-dessous sont FICTIFS (valeurs d'exemple publiques).
"""
import os
import sqlite3
import subprocess
import hashlib
import yaml
from flask import Flask, request, jsonify, render_template_string

app = Flask(__name__)

# [VULN-1] Secrets codés en dur (CICD-SEC-6 / exposition de secrets)
#          Valeurs d'EXEMPLE publiques — aucun secret réel.
AWS_ACCESS_KEY_ID = "AKIAIOSFODNN7EXAMPLE"
AWS_SECRET_ACCESS_KEY = "wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY"
APP_SECRET_KEY = "super-secret-flask-key-donotuse-1234567890"
DB_PASSWORD = "admin123"
app.config["SECRET_KEY"] = APP_SECRET_KEY


def get_db():
    conn = sqlite3.connect(":memory:")
    conn.execute("CREATE TABLE IF NOT EXISTS users (id INTEGER, name TEXT, role TEXT)")
    conn.execute("INSERT INTO users VALUES (1, 'alice', 'user')")
    return conn


@app.route("/user")
def get_user():
    # [VULN-2] Injection SQL (concaténation de l'entrée utilisateur)
    name = request.args.get("name", "")
    conn = get_db()
    query = "SELECT * FROM users WHERE name = '" + name + "'"
    rows = conn.execute(query).fetchall()
    return jsonify(rows)


@app.route("/ping")
def ping():
    # [VULN-3] Injection de commande (shell=True + entrée non filtrée)
    host = request.args.get("host", "127.0.0.1")
    out = subprocess.check_output("ping -c 1 " + host, shell=True)
    return out


@app.route("/render")
def render():
    # [VULN-4] SSTI — template rendu depuis l'entrée utilisateur
    tpl = request.args.get("tpl", "hello")
    return render_template_string(tpl)


@app.route("/load", methods=["POST"])
def load():
    # [VULN-5] Désérialisation YAML non sûre (yaml.load sans SafeLoader)
    data = yaml.load(request.data)  # noqa: S506
    return jsonify({"loaded": str(data)})


@app.route("/hash")
def hash_pw():
    # [VULN-6] Hachage faible (MD5) pour des mots de passe
    pw = request.args.get("pw", "")
    return hashlib.md5(pw.encode()).hexdigest()


if __name__ == "__main__":
    # [VULN-7] debug=True + bind 0.0.0.0 (exécution de code via la console Werkzeug)
    app.run(host="0.0.0.0", port=5000, debug=True)
