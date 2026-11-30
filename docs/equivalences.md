# Équivalences locales et choix techniques

Ce document recense les correspondances entre les briques cloud classiques et leur implémentation locale dans **Opération Calabash**.

| Couche / brique | Référence cloud | Implémentation locale Calabash | Justification et limites |
| :--- | :--- | :--- | :--- |
| **IaaS** | Instance VM cloud | VM VirtualBox `calabash-iaas` (`192.168.56.104`) sous Ubuntu Server | Isolation réseau privée hôte-VM, accès SSH par clé Ed25519, pare-feu `UFW` et durcissement système. |
| **PaaS / Réplicas** | Groupe d'instances / conteneurs managés | Docker Engine + Compose (`app` scalé à `3` réplicas + `lb` Nginx sur `8088`) | Répartition de charge sur plusieurs conteneurs Flask/Gunicorn via la résolution DNS interne Docker. |
| **FaaS** | Fonction HTTP managée | Conteneur Python avec `functions-framework` (`commission` sur `8081`) | Exécution HTTP isolée et testable unitairement en local avec les mêmes signatures de requête/réponse. |
| **Stockage Objet** | Stockage objet S3 managé | `bitnamilegacy/minio:latest` sur ports `9000`/`9001` + volume `minio-data` | Compatibilité API S3 (`boto3` et `aws --endpoint-url`), buckets privés `commandes` et `photos`, URLs pré-signées. |
| **SaaS externe** | API météo / service tiers | Open-Meteo (`6.37, 2.39`) + cache TTL (`600s`) + repli `indisponible` | Aucune carte bancaire ni clé payante ; résilience aux coupures externes via cache récent et réponse `200` maîtrisée. |
| **Chaos / Supervision** | Fault injection & auto-healing | `zangbeto.sh`, `supervise.sh` et `sante.sh --repare` (`calabash-sante.timer`) | Simulation reproductible de pannes IaaS/PaaS/FaaS/Objet et vérification continue par `recette.sh`. |

## Remarques d'exploitation observées
- Sur l'hôte Parrot OS, Docker a été configuré avec le démon Docker standard et le plugin Compose (`~/.docker/cli-plugins/docker-compose`), en veillant à cibler le socket Docker plutôt que Podman.
- L'image `bitnamilegacy/minio:latest` a permis de disposer d'un serveur S3 local fonctionnel avec création des buckets `commandes` et `photos` et gestion des URLs pré-signées.
