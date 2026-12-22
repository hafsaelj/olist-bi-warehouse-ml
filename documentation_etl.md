# Documentation technique du processus ETL — Olist

## 1. Objectif

Le processus ETL (Extract, Transform, Load) permet de nettoyer, valider, transformer et charger les données sources Olist dans un entrepôt de données PostgreSQL destiné aux analyses décisionnelles, à la visualisation et au Machine Learning.

## 2. Architecture du processus ETL

Le processus repose sur trois schémas PostgreSQL :

| Schéma | Rôle |
|---|---|
| `src` | Conservation des données brutes importées depuis les fichiers CSV. |
| `staging` | Nettoyage, validation, transformation et traçabilité des rejets. |
| `dw` | Stockage des données structurées pour les analyses décisionnelles. |

Le flux de traitement est le suivant :

src → staging → dw

Les données sources ne sont jamais modifiées par le processus ETL.

## 3. Nettoyage et transformation des données

Les règles de traitement sont définies dans le fichier `controle_qualite.md`.

Les principales transformations réalisées sont :

- Suppression des espaces inutiles.
- Conversion des données vers les types appropriés.
- Normalisation des villes et des États.
- Vérification des identifiants obligatoires.
- Vérification des références entre les tables.
- Remplacement des catégories manquantes par `Unknown`.
- Traduction des catégories de produits en anglais.
- Validation des prix, des frais de port et des paiements.
- Validation des notes clients.
- Traitement des incohérences chronologiques.
- Calcul des délais et des retards de livraison.
- Sélection d'un seul avis valide par commande.

### 3.1. Traduction des catégories

Les traductions anglaises sont récupérées depuis la table `src.category_translation`.

Deux catégories absentes du fichier de traduction ont été traduites manuellement :

| Catégorie portugaise | Traduction anglaise | Produits concernés |
|---|---|---:|
| `pc_gamer` | `gaming_pc` | 3 |
| `portateis_cozinha_e_preparadores_de_alimentos` | `portable_kitchen_appliances_and_food_preparation` | 10 |

Les 610 produits sans catégorie sont conservés avec la valeur `Unknown`.

### 3.2. Calcul des indicateurs de livraison

Le délai de livraison correspond à la différence en jours calendaires entre la date de livraison réelle et la date d'achat.

Le retard de livraison correspond à la différence en jours calendaires entre la date de livraison réelle et la date estimée.

- Retard positif : livraison en retard.
- Retard nul : livraison à la date prévue.
- Retard négatif : livraison en avance.

Les données de livraison manquantes ou non fiables sont exclues des calculs concernés.

### 3.3. Traitement des avis clients

Lorsqu'une commande possède plusieurs avis, seul l'avis valide le plus récent selon `review_answer_timestamp` est conservé, avec un critère de départage en cas d'égalité.

Sur les 99 224 avis sources, 98 673 sont retenus et 551 avis valides supplémentaires sont écartés.

Cette règle permet d'éviter la multiplication des lignes lors des jointures.

## 4. Gestion des rejets

Les lignes invalides sont enregistrées dans la table `staging.rejets`.

| Colonne | Description |
|---|---|
| `rejet_id` | Identifiant unique du rejet. |
| `table_source` | Table d'origine de la ligne rejetée. |
| `identifiant_ligne` | Identifiant de la ligne concernée. |
| `motif_rejet` | Motif du rejet. |
| `donnees_brutes` | Données originales au format JSONB. |
| `date_rejet` | Date et heure du rejet. |

Cette table assure la traçabilité des anomalies bloquantes sans modifier les données sources.

Les anomalies non bloquantes sont traitées selon les règles définies dans `controle_qualite.md`.

## 5. Chargement du Data Warehouse

Le chargement respecte les dépendances entre les tables et les contraintes d'intégrité référentielle.

### 5.1. Chargement des dimensions

Les six dimensions sont chargées en premier :

- `dw.dim_date`
- `dw.dim_client`
- `dw.dim_produit`
- `dw.dim_vendeur`
- `dw.dim_geographie`
- `dw.dim_statut_commande`

Les dimensions utilisent des clés de substitution pour établir les relations avec les tables de faits.

La dimension date est utilisée pour les trois rôles : date d'achat, date de livraison et date estimée.

### 5.2. Chargement des commandes et des faits

Les tables sont ensuite chargées dans l'ordre suivant :

| Table | Granularité |
|---|---|
| `dw.commandes` | Une ligne par commande. |
| `dw.fact_ventes` | Une ligne par article commandé. |
| `dw.paiements_commande` | Une ligne par paiement d'une commande. |

Les 775 commandes sans articles sont conservées dans `dw.commandes`, sans création de lignes artificielles dans `dw.fact_ventes`.

La table `dw.score_mecontentement` est réservée aux résultats du module de Machine Learning.

## 6. Résultats du processus ETL

### 6.1. Bilan du chargement dans le staging

| Indicateur | Nombre |
|---|---:|
| Lignes lues | 550 688 |
| Lignes chargées | 550 137 |
| Lignes invalides rejetées | 0 |
| Avis valides non retenus | 551 |
| Écart non expliqué | 0 |

L'égalité suivante est vérifiée :

550 688 = 550 137 + 0 + 551

Les 551 avis non retenus correspondent à une exclusion fonctionnelle et non à des rejets pour invalidité.

Ce bilan concerne les sept tables sources directement chargées dans le staging. La table `category_translation` est utilisée pour l'enrichissement des produits. La table `geolocation` n'est pas utilisée dans ce chargement.

### 6.2. Volumes chargés dans le Data Warehouse

| Table | Nombre de lignes |
|---|---:|
| `dw.dim_date` | 800 |
| `dw.dim_client` | 99 441 |
| `dw.dim_produit` | 32 951 |
| `dw.dim_vendeur` | 3 095 |
| `dw.dim_geographie` | 4 415 |
| `dw.dim_statut_commande` | 8 |
| `dw.commandes` | 99 441 |
| `dw.fact_ventes` | 112 650 |
| `dw.paiements_commande` | 103 886 |
| `dw.score_mecontentement` | 0 avant le chargement des prédictions ML |

### 6.3. Conservation des montants financiers

| Indicateur | Source (BRL) | Data Warehouse (BRL) | Écart |
|---|---:|---:|---:|
| Chiffre d'affaires | 13 591 643,70 | 13 591 643,70 | 0 |
| Frais de port | 2 251 909,54 | 2 251 909,54 | 0 |
| Paiements | 16 008 872,12 | 16 008 872,12 | 0 |

Le chiffre d'affaires calculé dans le Data Warehouse correspond exactement à la somme des prix des articles dans les données sources.

### 6.4. Intégrité et conformité

- 18 contraintes de clés étrangères validées.
- Aucun doublon sur les clés métier contrôlées.
- Aucun écart inexpliqué dans le bilan de chargement.
- Conservation des montants financiers.
- 20 contrôles finaux sur 20 validés.

## 7. Tests et validation

Les tests ont été réalisés sur la base principale `olist_bi` et sur une base indépendante `olist_bi_test`.

| Test | Résultat |
|---|---|
| Chargement initial sur une base vide | Réussi |
| Réexécution de l'ETL | Réussi, sans création de doublons |
| Conservation des volumes et des montants | Réussi |
| Injection de quatre lignes invalides | Quatre rejets correctement enregistrés |
| Vérification des données rejetées | Aucune ligne invalide injectée dans le DW |
| Suppression des données de test | Réussi |
| Test d'annulation d'une transaction | Réussi |
| Conservation des prédictions ML lors d'une réexécution | Réussi |
| Vérification des traductions anglaises | Réussi |
| Contrôles finaux | 20/20 OK |

Les données invalides ont été injectées uniquement dans la base de test, puis supprimées après validation.

## 8. Transactions et réexécution

Le processus ETL est encadré par les instructions `BEGIN` et `COMMIT`.

Cette transaction garantit l'atomicité du traitement : en cas d'échec, les modifications non validées peuvent être annulées.

Lors d'une réexécution :

- Les tables du staging sont vidées puis rechargées.
- Les données existantes du Data Warehouse sont conservées.
- Les contraintes d'unicité et les clauses `ON CONFLICT` empêchent la création de doublons.
- Les traductions anglaises peuvent être actualisées.
- Les prédictions du module ML sont préservées.

Cette stratégie est adaptée au dataset Olist fixe utilisé dans le projet. Elle ne prend pas en charge la synchronisation complète des modifications et des suppressions dans les données sources.

## 9. Scripts et documentation

| Fichier | Rôle |
|---|---|
| `sql/creation.sql` | Création des schémas et des tables initiales. |
| `sql/importation.sql` | Importation des fichiers CSV. |
| `sql/verification_import.sql` | Vérification de l'importation. |
| `sql/qualite.sql` | Contrôles de qualité des données sources. |
| `sql/etl.sql` | Nettoyage, transformation et chargement des données. |
| `sql/verification_etl.sql` | Vérification des résultats de l'ETL. |
| `controle_qualite.md` | Synthèse des anomalies et des règles de traitement. |
| `how_to_run.md` | Guide d'exécution des scripts. |

## 10. Conclusion

Le processus ETL permet d'alimenter un entrepôt de données structuré, cohérent et contrôlé, tout en préservant les données sources.

Les tests réalisés confirment la conformité du chargement sur le dataset étudié, la traçabilité des rejets, l'intégrité référentielle et la conservation des montants financiers.

Le Data Warehouse est ainsi prêt pour les analyses SQL, les tableaux de bord et le module de Machine Learning.