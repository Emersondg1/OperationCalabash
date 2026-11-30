import json
import os
import socket
import time
import uuid

import boto3
from botocore.client import Config
from botocore.exceptions import ClientError
from flask import Flask, jsonify, request
import requests

app = Flask(__name__)

PRODUITS = [
    {"id": 1, "nom": "Ananas d'Allada", "prix_xof": 1500},
    {"id": 2, "nom": "Gari Sohoui", "prix_xof": 1000},
    {"id": 3, "nom": "Huile rouge artisanale", "prix_xof": 2500},
    {"id": 4, "nom": "Igname pilée portion", "prix_xof": 1200},
    {"id": 5, "nom": "Piment séché de Dantokpa", "prix_xof": 800},
]

_meteo_cache = {"data": None, "ts": 0.0}


def get_s3_client():
    return boto3.client(
        "s3",
        endpoint_url=os.environ.get("S3_ENDPOINT", "http://minio:9000"),
        aws_access_key_id=os.environ.get("S3_ACCESS_KEY", "calabash"),
        aws_secret_access_key=os.environ.get("S3_SECRET_KEY", ""),
        region_name=os.environ.get("AWS_DEFAULT_REGION", "us-east-1"),
        config=Config(signature_version="s3v4", s3={"addressing_style": "path"}),
    )


@app.route("/info")
def info():
    return jsonify(
        hote=socket.gethostname(),
        version=os.environ.get("APP_VERSION", "1.0"),
    )


@app.route("/produits")
def produits():
    return jsonify(PRODUITS)


@app.route("/commandes", methods=["POST"])
def creer_commande():
    data = request.get_json(silent=True) or {}
    if not data.get("client") or not isinstance(data.get("produits"), list) or "montant_xof" not in data:
        return jsonify({"erreur": "Champs requis: client, produits, montant_xof"}), 400

    cmd_id = str(uuid.uuid4())
    payload = {
        "id": cmd_id,
        "client": data["client"],
        "produits": data["produits"],
        "montant_xof": data["montant_xof"],
    }
    bucket = os.environ.get("S3_BUCKET_COMMANDES", "commandes")
    try:
        s3 = get_s3_client()
        s3.put_object(
            Bucket=bucket,
            Key=f"{cmd_id}.json",
            Body=json.dumps(payload).encode("utf-8"),
            ContentType="application/json",
        )
    except Exception:
        return jsonify({"erreur": "Stockage objet indisponible"}), 503

    return jsonify({"id": cmd_id}), 201


@app.route("/commandes/<cmd_id>", methods=["GET"])
def lire_commande(cmd_id):
    bucket = os.environ.get("S3_BUCKET_COMMANDES", "commandes")
    try:
        s3 = get_s3_client()
        obj = s3.get_object(Bucket=bucket, Key=f"{cmd_id}.json")
        contenu = json.loads(obj["Body"].read().decode("utf-8"))
        return jsonify(contenu), 200
    except ClientError as exc:
        code = exc.response.get("Error", {}).get("Code", "")
        if code in ("NoSuchKey", "404"):
            return jsonify({"erreur": "Commande introuvable"}), 404
        return jsonify({"erreur": "Erreur stockage objet"}), 503
    except Exception:
        return jsonify({"erreur": "Stockage objet indisponible"}), 503


@app.route("/commission", methods=["POST"])
def calculer_commission():
    payload = request.get_json(silent=True) or {}
    faas_url = os.environ.get("COMMISSION_URL", "http://commission:8081")
    try:
        resp = requests.post(faas_url, json=payload, timeout=2)
        return jsonify(resp.json()), resp.status_code
    except Exception:
        return jsonify({"erreur": "Service commission indisponible"}), 502


@app.route("/meteo", methods=["GET"])
def meteo():
    url = os.environ.get(
        "METEO_URL",
        "https://api.open-meteo.com/v1/forecast?latitude=6.37&longitude=2.39&current_weather=true",
    )
    ttl = int(os.environ.get("METEO_CACHE_TTL", "600"))
    now = time.time()

    try:
        resp = requests.get(url, timeout=2)
        resp.raise_for_status()
        body = resp.json()
        current = body.get("current_weather", body)
        _meteo_cache["data"] = current
        _meteo_cache["ts"] = now
        return jsonify({"source": "api", "meteo": current}), 200
    except Exception:
        if _meteo_cache["data"] is not None and (now - _meteo_cache["ts"]) <= ttl:
            return jsonify({"source": "cache", "meteo": _meteo_cache["data"]}), 200
        return jsonify({"source": "indisponible"}), 200


if __name__ == "__main__":
    port = int(os.environ.get("FLASK_PORT", "5000"))
    app.run(host="0.0.0.0", port=port)
