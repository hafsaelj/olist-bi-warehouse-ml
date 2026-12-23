# Guide d'exécution du projet BI Olist

## Prérequis

- PostgreSQL 16
- pgAdmin 4
- Visual Studio Code
- Git
- Les 9 fichiers CSV dans le dossier `data/`
- Power BI Desktop
- Python avec Jupyter (extension Jupyter dans VS Code)

## Ordre d'exécution

### 1. Création de la base de données

Depuis pgAdmin, se connecter à la base `postgres` et exécuter :

```sql
CREATE DATABASE olist_bi;
```

### 2. Création des schémas et des tables

Se connecter à la base `olist_bi` dans pgAdmin et exécuter le fichier `sql/creation.sql`.

Ce script crée les trois schémas `src`, `staging` et `dw`, ainsi que les 19 tables initiales.

### 3. Importation des données

Depuis le terminal de VS Code, à la racine du projet, exécuter :

```powershell
& "C:\Program Files\PostgreSQL\16\bin\psql.exe" -U postgres -d olist_bi -f sql/importation.sql
```

Adapter le chemin de PostgreSQL si nécessaire.

Attention : exécuter l'importation une seule fois sur des tables sources vides pour éviter les doublons.

### 4. Vérification de l'importation

Dans pgAdmin, exécuter le fichier `sql/verification_import.sql` sur la base `olist_bi`.

### 5. Contrôles de qualité

Dans pgAdmin, exécuter le fichier `sql/qualite.sql` sur la base `olist_bi`.

Ce script contient les 12 contrôles principaux et les 4 contrôles numériques complémentaires.

Les contrôles ne modifient pas les données sources. Les règles de nettoyage seront appliquées pendant l'ETL.
### 6. Exécution du processus ETL

Dans pgAdmin, ouvrir et exécuter le fichier `sql/etl.sql` sur la base `olist_bi`.

Ce script réalise les opérations suivantes :

- Création des tables du schéma `staging`.
- Nettoyage, validation et transformation des données sources.
- Enregistrement des lignes invalides dans `staging.rejets`.
- Traduction des catégories de produits en anglais.
- Calcul des délais et des retards de livraison.
- Sélection d'un seul avis valide par commande.
- Chargement des six dimensions.
- Chargement des commandes, des ventes et des paiements dans le schéma `dw`.

Le processus ETL est exécuté dans une transaction (`BEGIN` et `COMMIT`) afin de garantir l'atomicité du chargement.

Les données brutes du schéma `src` ne sont pas modifiées.

### 7. Vérification du processus ETL

Dans pgAdmin, exécuter le fichier `sql/verification_etl.sql` sur la base `olist_bi`.

Ce script permet de vérifier :

- Le nombre de lignes chargées.
- L'unicité des clés métier.
- L'intégrité référentielle.
- La conformité des transformations.
- La gestion et la traçabilité des rejets.
- La conservation des montants financiers.
- Le bilan des lignes lues, chargées, rejetées et non retenues.

#### Volumes attendus après le premier chargement

| Table | Nombre de lignes attendu |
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
| `dw.score_mecontentement` | 0 |
| `staging.rejets` | 0 |

La table `dw.score_mecontentement` sera alimentée ultérieurement par le module de Machine Learning.

#### Montants financiers attendus

| Indicateur | Montant (BRL) |
|---|---:|
| Chiffre d'affaires | 13 591 643,70 |
| Total des frais de port | 2 251 909,54 |
| Total des paiements | 16 008 872,12 |

#### Bilan du chargement dans le staging

| Indicateur | Nombre |
|---|---:|
| Lignes lues | 550 688 |
| Lignes chargées | 550 137 |
| Lignes invalides rejetées | 0 |
| Avis valides supplémentaires non retenus | 551 |

Le bilan respecte l'égalité suivante :

Lignes lues = Lignes chargées + Lignes rejetées + Lignes non retenues.

Les 551 avis supplémentaires ne constituent pas des rejets pour invalidité. Ils sont écartés conformément à la règle de conservation d'un seul avis valide par commande.

Ce bilan concerne les sept tables sources directement chargées dans le staging. La table `category_translation` est utilisée pour l'enrichissement des produits, tandis que `geolocation` n'est pas utilisée dans ce chargement.

Les 20 contrôles du bilan final de `verification_etl.sql` doivent afficher le statut `OK`.

### 8. Réexécution du processus ETL

Le fichier `sql/etl.sql` peut être réexécuté sur le même jeu de données sans créer de doublons dans l'entrepôt.

Lors de chaque réexécution :

- Les tables du schéma `staging` sont vidées puis rechargées.
- Les données existantes du schéma `dw` sont conservées.
- Les contraintes d'unicité et les clauses `ON CONFLICT` empêchent la création de doublons.
- Les traductions anglaises des catégories peuvent être actualisées.
- Les prédictions enregistrées dans `dw.score_mecontentement` sont préservées.

Après chaque réexécution, lancer `sql/verification_etl.sql` pour contrôler les résultats.

Cette stratégie est adaptée au jeu de données Olist fixe utilisé dans le projet. Elle ne constitue pas un mécanisme complet de synchronisation des modifications et des suppressions des données sources.


### 9. Exécution des analyses SQL

Après le chargement et la validation du Data Warehouse, ouvrir le fichier `sql/analyse.sql` dans pgAdmin en étant connecté à la base `olist_bi`.

Exécuter les requêtes une par une afin de consulter les résultats de chaque analyse.

Ce script contient 13 analyses réparties en cinq parties :

- A. Analyse des ventes (5 analyses).
- B. Analyse des livraisons (2 analyses).
- C. Analyse de la satisfaction client (2 analyses).
- D. Analyse des vendeurs (2 analyses).
- E. Indicateurs complémentaires (2 analyses).

Les requêtes utilisent les données du schéma `dw` et ne modifient pas les données de l'entrepôt.

Les montants financiers sont exprimés en BRL et les délais de livraison en jours.

Les interprétations sont documentées dans le fichier `interpretation_analyses.md`, situé à la racine du projet.


### 10. Machine Learning : prédiction des clients mécontents

À faire après l'ETL (étapes 6 et 7).

**a. Installer les bibliothèques** (une seule fois), depuis la racine du projet :

```powershell
pip install pandas numpy matplotlib "scikit-learn>=1.5" sqlalchemy psycopg2-binary joblib jupyter ipykernel
```

**b. Exécuter le notebook** : ouvrir `ml/prediction_mecontentement.ipynb` dans VS Code, choisir le noyau Python, puis cliquer sur **Run All**. Saisir le mot de passe PostgreSQL quand il est demandé. La recherche des réglages peut prendre plusieurs minutes.

Vérifier que la dernière cellule n'est pas entourée de `"""`, sinon rien n'est sauvegardé. Les fichiers `modele_mecontentement.joblib` et `extraction_ml.sql` doivent apparaître dans `ml/`.

**c. Insérer les scores** :

```powershell
python ml/insertion_scores.py
```

Le mot de passe ne s'affiche pas pendant la saisie. Avec nos données, le script affiche `94458 scores insérés dans dw.score_mecontentement`.

Exécuter ce script **une seule fois** : chaque exécution ajoute de nouvelles lignes.

**d. Vérifier** dans pgAdmin, sur la base `olist_bi` :

```sql
SELECT order_id, probabilite, classe_predite, date_calcul
FROM dw.score_mecontentement
ORDER BY probabilite DESC
LIMIT 10;
```

La documentation détaillée et l'interprétation des graphiques sont dans `ml_documentation.md`.


### 11. Visualisation des données avec Power BI

Après le chargement et la validation du Data Warehouse, ouvrir le fichier `powerbi/dashboard.pbix` dans Power BI Desktop.

Le tableau de bord utilise les données du schéma `dw` de la base PostgreSQL `olist_bi`.

#### Configuration de la connexion

- Serveur : `localhost:5432`.
- Base de données : `olist_bi`.
- Mode de connexion : Importation.

Si nécessaire, modifier les paramètres de connexion dans Transformer les données > Paramètres des sources de données.

Renseigner les identifiants PostgreSQL locaux, puis cliquer sur Actualiser.

#### Pages du tableau de bord

- **Direction** : cartes KPI avec cibles et couleurs d'alerte, évolution mensuelle du chiffre d'affaires et répartition géographique du chiffre d'affaires par État.
- **Opérations** : filtres par catégorie et par État, analyse de l'impact du retard sur la satisfaction client et identification des vendeurs à surveiller.
- **Clients à risque** : liste des commandes à risque classées par score décroissant, filtrable par État du client et par catégorie de produit.

Les indicateurs du tableau de bord ont été comparés aux résultats des analyses SQL.

Les détails du modèle de données, des mesures DAX, des cibles et des tests de validation sont disponibles dans le fichier `documentation_powerbi.md`.

La page « Clients à risque » nécessite l'exécution préalable de l'étape 10 pour alimenter la table `dw.score_mecontentement`. Après l'insertion des prédictions, actualiser le tableau de bord.