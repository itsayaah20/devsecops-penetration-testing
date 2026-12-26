"""
Taskboard API — version DURCIE (état AFTER).
Chaque faiblesse de vulnerable-environment/app.py est corrigée. Comparer les deux
fichiers pour la démonstration BEFORE/AFTER.
"""
import os
import sqlite3
import subprocess
import hashlib
import ipaddress
import yaml
from flask import Flask, request, jsonify, abort

app = Flask(__name__)

# [FIX-1] Secrets lus depuis l'environnement, jamais codés en dur.
app.config["SECRET_KEY"] = os.environ["APP_SECRET_KEY"]  # échoue si non fourni (fail-safe)
DB_PASSWORD = os.environ.get("DB_PASSWORD")


def get_db():
    conn = sqlite3.connect(":memory:")
    conn.execute("CREATE TABLE IF NOT EXISTS users (id INTEGER, name TEXT, role TEXT)")
    conn.execute("INSERT INTO users VALUES (1, 'alice', 'user')")
    return conn


@app.route("/user")
def get_user():
    # [FIX-2] Requête paramétrée (plus de concaténation) -> anti-injection SQL
    name = request.args.get("name", "")
    conn = get_db()
    rows = conn.execute("SELECT * FROM users WHERE name = ?", (name,)).fetchall()
    return jsonify(rows)


@app.route("/ping")
def ping():
    # [FIX-3] Validation stricte de l'entrée + exécution sans shell (liste d'arguments)
    host = request.args.get("host", "127.0.0.1")
    try:
        ipaddress.ip_address(host)  # refuse tout ce qui n'est pas une IP valide
    except ValueError:
        abort(400, "host invalide")
    out = subprocess.check_output(["ping", "-c", "1", host], shell=False)
    return out


@app.route("/render")
def render():
    # [FIX-4] Plus de rendu de template depuis l'entrée utilisateur (anti-SSTI) :
    #         on renvoie du texte échappé.
    from markupsafe import escape
    return str(escape(request.args.get("tpl", "hello")))


@app.route("/load", methods=["POST"])
def load():
    # [FIX-5] Désérialisation YAML sûre
    data = yaml.safe_load(request.data)
    return jsonify({"loaded": str(data)})


@app.route("/hash")
def hash_pw():
    # [FIX-6] Hachage fort avec sel (PBKDF2-SHA256)
    pw = request.args.get("pw", "")
    salt = os.urandom(16)
    dk = hashlib.pbkdf2_hmac("sha256", pw.encode(), salt, 200_000)
    return dk.hex()


if __name__ == "__main__":
    # [FIX-7] debug désactivé ; bind configurable, défaut localhost
    app.run(host=os.environ.get("BIND", "127.0.0.1"), port=5000, debug=False)
