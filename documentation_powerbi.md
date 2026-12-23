# Documentation du tableau de bord Power BI

## 1. Objectif

Le tableau de bord du projet BI Olist permet d'analyser les performances commerciales, les délais de livraison, la satisfaction des clients et les performances des vendeurs.

Il exploite les données de l'entrepôt PostgreSQL après leur nettoyage, leur transformation et leur chargement par le processus ETL.

## 2. Connexion à la base de données

- Outil : Power BI Desktop.
- SGBD : PostgreSQL.
- Serveur : localhost.
- Port : 5432.
- Base de données : `olist_bi`.
- Schéma : `dw`.
- Mode de connexion : Importation.

Le fichier du tableau de bord est disponible dans `powerbi/dashboard.pbix`.

## 3. Modèle de données

### Tables importées

| Table | Rôle |
|---|---|
| `dw.fact_ventes` | Table de faits au niveau article de commande |
| `dw.commandes` | Informations au niveau commande |
| `dw.dim_date` | Dimension temporelle |
| `dw.dim_client` | Dimension client |
| `dw.dim_produit` | Dimension produit |
| `dw.dim_vendeur` | Dimension vendeur |
| `dw.dim_geographie` | Dimension géographique |
| `dw.dim_statut_commande` | Dimension statut de commande |

### Relations actives

| Table source | Table cible | Clé |
|---|---|---|
| dim_date | commandes | date_sk / date_achat_sk |
| dim_client | commandes | client_sk |
| dim_geographie | commandes | geo_sk / geo_client_sk |
| dim_statut_commande | commandes | statut_sk |
| commandes | fact_ventes | order_id |
| dim_produit | fact_ventes | produit_sk |
| dim_vendeur | fact_ventes | vendeur_sk |

Les relations actives utilisent une cardinalité un-à-plusieurs et un filtrage à sens unique.

Les relations supplémentaires sont conservées inactives afin d'éviter les chemins de filtrage ambigus.

La séparation entre les articles et les commandes permet d'éviter les doubles comptages lors du calcul des indicateurs de satisfaction.

## 4. Indicateurs de performance

| Indicateur | Règle de calcul |
|---|---|
| Chiffre d'affaires | Somme des prix des articles, hors frais de port |
| Nombre de commandes | Nombre distinct de commandes contenant des articles |
| Panier moyen | Chiffre d'affaires / Nombre de commandes |
| Taux de retard | Commandes livrées en retard / Commandes livrées évaluables |
| Note moyenne globale | Moyenne des notes disponibles au niveau commande |
| Note moyenne par vendeur | Moyenne des notes des commandes associées au vendeur |

Les divisions sont réalisées avec la fonction DAX `DIVIDE` afin de gérer les dénominateurs nuls.

Les notes manquantes sont exclues du calcul des moyennes.

### Mesures DAX principales

```dax
CA =
SUM('dw fact_ventes'[prix_article])
```

```dax
Nombre de commandes =
DISTINCTCOUNT('dw fact_ventes'[order_id])
```

```dax
Panier moyen =
DIVIDE([CA], [Nombre de commandes])
```

```dax
Commandes livrees evaluables =
CALCULATE(
    DISTINCTCOUNT('dw fact_ventes'[order_id]),
    'dw dim_statut_commande'[order_status] = "delivered",
    NOT(ISBLANK('dw fact_ventes'[retard_jours]))
)
```

```dax
Commandes en retard =
CALCULATE(
    DISTINCTCOUNT('dw fact_ventes'[order_id]),
    'dw dim_statut_commande'[order_status] = "delivered",
    'dw fact_ventes'[retard_jours] > 0
)
```

```dax
Taux de retard =
DIVIDE(
    [Commandes en retard],
    [Commandes livrees evaluables]
)
```

```dax
Note moyenne globale =
AVERAGE('dw commandes'[note_client])
```

```dax
Note moyenne =
CALCULATE(
    AVERAGE('dw commandes'[note_client]),
    TREATAS(
        VALUES('dw fact_ventes'[order_id]),
        'dw commandes'[order_id]
    )
)
```

```dax
Note moyenne par vendeur =
[Note moyenne]
```

```dax
Vendeurs a surveiller =
IF(
    [Nombre de commandes] >= 20 &&
    NOT(ISBLANK([Note moyenne par vendeur])) &&
    [Note moyenne par vendeur] < 3,
    1,
    0
)
```

## 5. Page Direction

Cette page fournit une vision synthétique des performances globales de la marketplace.

Elle contient :

- Quatre cartes KPI avec cibles et couleurs d'alerte.
- Une courbe d'évolution mensuelle du chiffre d'affaires.
- Une carte géographique du chiffre d'affaires par État du Brésil.

### Résultats et cibles

| Indicateur | Résultat | Cible | Statut |
|---|---:|---:|---|
| Chiffre d'affaires | 13 591 643,70 BRL | 13 000 000 BRL | Atteinte |
| Panier moyen | 137,75 BRL | 140 BRL | Non atteinte |
| Taux de retard | 6,85 % | 5 % maximum | Non atteinte |
| Note moyenne | 4,09/5 | 4,20/5 minimum | Non atteinte |

Les cibles sont des objectifs pédagogiques définis pour le projet et ne constituent pas des objectifs officiels d'Olist.

Le code couleur utilisé est le suivant :

- Vert : objectif atteint.
- Rouge : objectif non atteint.

### Principales observations

- Le chiffre d'affaires dépasse la cible fixée.
- Le panier moyen reste légèrement inférieur à l'objectif.
- Le taux de retard dépasse le seuil souhaité.
- La note moyenne est inférieure à la cible de satisfaction.
- Le mois de novembre 2017 présente le chiffre d'affaires mensuel le plus élevé.
- L'État de São Paulo représente la principale contribution au chiffre d'affaires.

## 6. Page Opérations

Cette page permet une analyse détaillée des performances opérationnelles.

Elle contient :

- Un filtre par catégorie de produit.
- Un filtre par État du client.
- Un graphique représentant l'impact du retard sur la satisfaction.
- Un tableau des vendeurs à surveiller.

### Analyse du retard et de la satisfaction

Les commandes livrées disposant d'un retard calculable sont réparties en quatre tranches.

| Tranche de retard | Note moyenne |
|---|---:|
| À temps | 4,29 |
| 1 à 3 jours | 3,29 |
| 4 à 7 jours | 2,10 |
| Plus de 7 jours | 1,70 |

Les commandes livrées avant ou à la date estimée sont considérées comme livrées à temps.

Les résultats montrent une diminution de la satisfaction lorsque le retard augmente.

### Vendeurs à surveiller

Un vendeur est identifié comme vendeur à surveiller lorsqu'il satisfait simultanément les conditions suivantes :

- Au moins 20 commandes distinctes.
- Une note moyenne strictement inférieure à 3/5.

Sept vendeurs répondent à ces critères en l'absence de filtres.

Le tableau présente leur identifiant, leur nombre de commandes et leur note moyenne. Il est trié par note moyenne croissante.

## 7. Validation du tableau de bord

| Contrôle | Résultat |
|---|---|
| Cohérence du chiffre d'affaires avec SQL | Validé |
| Cohérence du panier moyen | Validé |
| Cohérence du taux de retard | Validé |
| Cohérence de la note moyenne globale | Validé |
| Absence de double comptage des notes | Validé par le grain de calcul |
| Identification des sept vendeurs à surveiller | Validé |
| Ordre des tranches de retard | Validé |
| Fonctionnement du filtre par État | Validé |
| Fonctionnement du filtre par catégorie | Validé |

Les indicateurs globaux ont été comparés aux résultats des analyses SQL.

Les filtres ont également été testés avec l'État de São Paulo et la catégorie `health_beauty`.

## 8. Ouverture et actualisation

Pour utiliser le tableau de bord :

1. Créer la base PostgreSQL `olist_bi`.
2. Exécuter les scripts de création, d'importation et d'ETL conformément au fichier `how_to_run.md`.
3. Ouvrir `powerbi/dashboard.pbix` dans Power BI Desktop.
4. Adapter les paramètres de connexion PostgreSQL si nécessaire.
5. Renseigner les identifiants PostgreSQL locaux.
6. Cliquer sur Actualiser.

Les identifiants et mots de passe de connexion ne doivent pas être publiés dans le dépôt GitHub.

## 9. Extension Machine Learning

Une troisième page sera ajoutée après la finalisation du modèle de prédiction du mécontentement client et l'alimentation de la table `dw.score_mecontentement`.

Cette extension permettra d'exploiter les résultats du modèle Machine Learning dans le tableau de bord.

## 10. Page « Clients à risque »
## Page « Clients à risque »

La troisième page du tableau de bord répond au défi final de prédiction du mécontentement des clients.

### Intégration des prédictions

La table `dw.score_mecontentement` est importée depuis PostgreSQL. Elle contient initialement 94 458 prédictions correspondant à 94 458 commandes distinctes, dont 17 545 commandes prédites à risque.

Dans Power Query, les scores sont triés par date de calcul décroissante afin de conserver uniquement la prédiction la plus récente pour chaque commande.

Une relation active de type 1:* à sens unique relie `dw commandes` à `dw score_mecontentement` par `order_id`.

### Contenu de la page

- Filtre par État du client.
- Filtre par catégorie de produit.
- Tableau contenant l'identifiant de la commande, le score de risque, la classe prédite et la date du calcul.
- Classement décroissant des scores.
- Filtrage des commandes dont la classe prédite est égale à 1.

La période affichée commence le 23 mai 2018 afin d'exclure les commandes utilisées pendant l'apprentissage et la validation du modèle.

### Mesure DAX

La mesure suivante permet de filtrer les prédictions selon la catégorie des produits présents dans chaque commande :

```dax
Commande categorie visible =
VAR CommandesFiltrees =
    VALUES('dw fact_ventes'[order_id])
RETURN
    IF(
        SELECTEDVALUE('dw score_mecontentement'[order_id])
            IN CommandesFiltrees,
        1,
        0
    )
```

Cette mesure est utilisée comme filtre du tableau avec la valeur 1.

### Tests de validation

| Test | Score maximal affiché |
|---|---:|
| Sans filtre de catégorie ou d'État | 93,82 % |
| État SP | 91,55 % |
| Catégorie health_beauty | 93,50 % |

Les tests visuels confirment la réaction du tableau aux deux filtres et la conservation du tri décroissant.

Les scores représentent des estimations du risque de mécontentement et non des certitudes. Les performances et les limites du modèle sont détaillées dans `ml_documentation.md`.