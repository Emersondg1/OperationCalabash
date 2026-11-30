# Architecture — Opération Calabash (Dantokpa Express)

## 1. Vue d'ensemble
Opération Calabash modélise une plateforme de commerce et de livraison locale inspirée du marché Dantokpa (Cotonou), déployée intégralement en local sans cloud payant :

- **Hôte** : Parrot OS, exécution de Docker Engine, Docker Compose, supervision `scripts/supervise.sh`, injection de pannes `scripts/zangbeto.sh` et recette `scripts/recette.sh`.
- **Machine virtuelle IaaS** : `calabash-iaas` sous VirtualBox (`192.168.56.104`), utilisateur d'administration `ops` avec authentification par clé Ed25519 et `sudo` sans mot de passe.

## 2. Couches fonctionnelles
1. **IaaS (`192.168.56.104`)** :
   - Serveur Nginx hôte exposant la vitrine `Bienvenue sur Dantokpa Express` sur le port `80/tcp`.
   - Pare-feu `UFW` actif (`default deny incoming`, `default allow outgoing`, autorisations `22/tcp` et `80/tcp`).
   - Service `/usr/local/bin/sante.sh --repare` déclenché périodiquement par `calabash-sante.timer`.
2. **PaaS (réseau Docker `calabash-net`)** :
   - Trois réplicas du service `app` (Flask + Gunicorn) exposant `/info`, `/produits`, `/commandes` (`POST` et `GET`), `/commission` (`POST`) et `/meteo` (`GET`).
   - Reverse proxy / load balancer `lb` (`nginx:1.27-alpine`) sur le port hôte `8088`, résolvant dynamiquement `app` via le DNS interne Docker (`127.0.0.11`).
3. **FaaS (`commission`)** :
   - Fonction HTTP Python packagée avec `functions-framework` sur le port `8081`, calculant commission, frais Mobile Money et net commerçante.
4. **Stockage Objet (`minio`)** :
   - Service compatible S3 sur les ports `9000` (API S3) et `9001` (console), adossé au volume persistant `minio-data` et aux buckets privés `commandes` et `photos`.
5. **SaaS externe (`/meteo`)** :
   - Interrogation de l'API Open-Meteo (`latitude=6.37`, `longitude=2.39`, Cotonou) avec mise en cache mémoire (`METEO_CACHE_TTL=600`) et réponse de repli `{"source":"indisponible"}` en cas d'indisponibilité réseau.

## 3. Résilience et chaos engineering
- **`scripts/zangbeto.sh`** : injecte aléatoirement ou à la demande l'une des 6 pannes (`0`: arrêt `nginx` VM, `1`: arrêt d'un conteneur `app`, `2`: allocation `4G` dans `/var/tmp`, `3`: règle `ufw deny 80/tcp`, `4`: `docker pause` sur `commission`, `5`: arrêt de `minio`).
- **`scripts/supervise.sh`** : maintient la stack Compose active avec `--scale app=3` et dépauses les conteneurs en état `paused`.
- **`/usr/local/bin/sante.sh --repare`** : relance `nginx`, retire un éventuel blocage `UFW` sur `80/tcp` et purge les gros fichiers temporaires dans `/var/tmp` lorsque le seuil disque est atteint.
