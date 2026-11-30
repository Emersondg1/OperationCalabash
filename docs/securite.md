# Sécurité et durcissement — Opération Calabash

## 1. Accès distant et authentification SSH (`calabash-iaas`)
- Connexion administrative via l'utilisateur non privilégié `ops` et une paire de clés **Ed25519** (`~/.ssh/id_ed25519`).
- Désactivation de l'authentification par mot de passe (`PasswordAuthentication no`) et de la connexion directe `root` (`PermitRootLogin no`) via `/etc/ssh/sshd_config.d/99-durcissement.conf`.
- `sudo` configuré pour `ops` (`NOPASSWD:ALL` sur `/etc/sudoers.d/90-ops` avec permissions `0440`) afin d'automatiser la maintenance et la réparation sans exposer de mots de passe en clair.

## 2. Périmètre réseau et protection système
- Pare-feu **UFW** actif avec politique par défaut `deny incoming` et `allow outgoing`, ouvrant uniquement `22/tcp` (SSH) et `80/tcp` (vitrine Nginx).
- Installation et activation de **fail2ban** pour limiter les tentatives répétées d'intrusion, et présence de **unattended-upgrades** pour les mises à jour de sécurité.

## 3. Sécurité du stockage objet (S3 / MinIO)
- Les buckets `commandes` et `photos` sont configurés en accès privé : un accès HTTP direct anonyme à un objet retourne `403`.
- L'accès temporaire à un objet passe par des **URLs pré-signées** à durée de vie limitée (`--expires-in`), qui deviennent invalides (`403`) une fois l'expiration écoulée.

## 4. Gestion des secrets et hygiène Git
- Les secrets (`S3_SECRET_KEY`) sont stockés dans `.env` et exclus du suivi de version via `.gitignore`.
- Seul `.env.example` (avec valeurs fictives) est destiné au dépôt Git, accompagné d'une vérification systématique de l'historique avant publication.
