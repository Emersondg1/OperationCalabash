# Analyse économique (XOF) — Dantokpa Express

## 1. Règles de tarification et de commission
Pour chaque transaction de montant `M` (en `XOF`, strictement positif) :

- **Commission plateforme (`comm`)** :
  - `2 %` de `M`, majorée d'une part fixe de `25 XOF` lorsque `M` est strictement inférieur à `5000 XOF` :
    - Si `M < 5000` : `comm = 0.02 * M + 25`
    - Si `M >= 5000` : `comm = 0.02 * M`
- **Frais Mobile Money (`frais_mm`)** :
  - `1.5 %` de `M` : `frais_mm = 0.015 * M`
- **Net reversé à la commerçante (`net_commercante`)** :
  - `net_commercante = M - comm - frais_mm`

## 2. Exemples numériques vérifiés
| Montant (`XOF`) | Seuil `< 5000` | Commission (`2%` + fixe) | Frais Mobile Money (`1.5%`) | Net commerçante (`XOF`) | Taux total prélevé |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `1000` | Oui (`+25`) | `45` | `15` | `940` | `6.00 %` |
| `2000` | Oui (`+25`) | `65` | `30` | `1905` | `4.75 %` |
| `2500` | Oui (`+25`) | `75` | `37.5` | `2387.5` | `4.50 %` |
| `5000` | Non (`+0`) | `100` | `75` | `4825` | `3.50 %` |
| `10000` | Non (`+0`) | `200` | `150` | `9650` | `3.50 %` |

### Impact de la part fixe de 25 XOF sur les micro-paniers
Sur les petits paniers du quotidien (par exemple `1000 XOF` ou `2000 XOF`), la part fixe de `25 XOF` pèse nettement plus en pourcentage (`2.5 %` à `1000 XOF`, `1.25 %` à `2000 XOF`) qu'au-delà de `5000 XOF` où le prélèvement se stabilise à `3.5 %` (`2 % + 1.5 %`). Cela protège la viabilité économique des petites transactions tout en restant lisible pour les vendeuses de Dantokpa.

## 3. Coût d'infrastructure : zéro cloud payant vs cloud managé
- **Architecture Opération Calabash (hôte local + VM VirtualBox)** : **0 XOF / mois** de facturation cloud (utilisation du matériel existant, images et logiciels libres/ouverts, API météo gratuite sans clé payante).
- **Équivalent cloud managé (1 VM + load balancer + stockage objet + fonction serverless)** : représenterait une charge récurrente mensuelle en devises (USD/EUR) incompatible avec un budget d'expérimentation nul et exposée aux variations de taux de change face au `XOF`.
