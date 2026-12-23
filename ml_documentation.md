# Documentation ML : prédiction des clients mécontents

## 1. Objectif

Repérer, dès la livraison, les commandes qui risquent de recevoir une note inférieure ou égale à 2, pour que le service client contacte le client avant qu'il ne laisse son avis.

## 2. Fichiers du dossier `ml/`

| Fichier | Rôle |
|---|---|
| `prediction_mecontentement.ipynb` | Préparation, exploration, entraînement, évaluation, sauvegarde du modèle |
| `insertion_scores.py` | Calcule les scores et les écrit dans `dw.score_mecontentement` |
| `modele_mecontentement.joblib` | Modèle sauvegardé avec son seuil (créé par le notebook) |
| `extraction_ml.sql` | Requête d'extraction des données (créée par le notebook) |
| `reglage_hyperparametres.csv` | Résultats de tous les réglages essayés (créé par le notebook) |

## 3. Le notebook, étape par étape

1. **Connexion** à la base PostgreSQL `olist_bi` et lecture de la structure du schéma `dw`.
2. **Extraction** : une ligne par commande livrée et notée, soit 94 458 commandes. La cible est `mecontent = 1` si la note est inférieure ou égale à 2.
3. **Variables** : délai, retard, délai estimé, frais de port, prix total, nombre d'articles, nombre de vendeurs, nombre d'échéances, vendeur dans un autre État, catégorie (article le plus cher), type de paiement principal, État du client. Aucune information issue de l'avis (commentaire) n'est utilisée.
4. **Préparation** : valeurs numériques manquantes remplacées par la médiane, valeurs texte manquantes par `Unknown`, puis encodage one-hot.
5. **Découpage par date** :

| Partie | Commandes | Période | Mécontents |
|---|---:|---|---:|
| Entraînement | 56 674 | 2016-09-15 au 2018-02-28 | 13,13 % |
| Validation | 18 892 | 2018-02-28 au 2018-05-22 | 15,14 % |
| Test | 18 892 | 2018-05-22 au 2018-08-29 | 9,68 % |

Ce découpage est plus honnête qu'un découpage au hasard : le modèle apprend sur le passé et prédit des commandes plus récentes, comme en pratique.

6. **Réglage** : un arbre de décision et une forêt aléatoire, avec `class_weight="balanced"`. Pour chaque réglage, on prend le seuil le plus élevé qui atteint un rappel de 65 % sur la validation, puis on garde la meilleure précision.
7. **Modèle final** : forêt aléatoire (300 arbres, profondeur 12, 5 commandes minimum par feuille), seuil 0,46, réentraînée sur entraînement + validation.
8. **Sauvegarde** : `FixedThresholdClassifier` intègre le seuil au modèle, donc `predict()` l'applique directement.

## 4. Interprétation des graphiques

### Matrice de corrélation
Les variables les plus liées au mécontentement sont `delai_jours` (0,31) et `retard_jours` (0,26), puis le nombre d'articles et de vendeurs (0,12 chacun). Ces corrélations restent faibles : aucune variable n'explique seule le mécontentement.

### Mécontentement selon le retard
9,3 % de mécontents pour les commandes à temps, 32,2 % pour 1 à 3 jours de retard, 67,7 % pour 4 à 7 jours et 79,3 % au-delà de 7 jours. Le risque augmente fortement avec le retard.

### Top 10 des catégories
Parmi les catégories d'au moins 100 commandes, `fashion_male_clothing`, `office_furniture` et `audio` sont les plus touchées (plus de 20 %, contre 12,84 % en moyenne).

### Réglage des modèles (validation)
- Arbre : la meilleure précision est obtenue à la profondeur 5 (0,375).
- Forêt : la meilleure précision est 0,412 (profondeur 12).
- La forêt est légèrement meilleure que l'arbre (F1 0,504 contre 0,482 ; ROC AUC 0,794 contre 0,785).

### Matrice de confusion (test)

| | Prédit satisfait | Prédit mécontent |
|---|---:|---:|
| Réel satisfait | 15 294 | 1 769 |
| Réel mécontent | 1 102 | 727 |

Précision 0,291, rappel 0,397, F1 0,336. Le modèle repère environ 4 mécontents sur 10, et environ 7 alertes sur 10 sont fausses.

L'exactitude (0,848) est trompeuse : répondre toujours « satisfait » donne 0,903, sans repérer aucun mécontent. Pour le service client, le **rappel** compte le plus, en surveillant la précision (coût des appels inutiles).

### Validation contre test
Le rappel passe de 0,650 à 0,397. La part de mécontents baisse de 15,14 % à 9,68 % entre les deux périodes : les données ont changé. Une baisse des retards pourrait l'expliquer, mais cela reste à vérifier.

### Importance des variables
`retard_jours` (environ 0,44) et `delai_jours` (environ 0,26) dominent, puis le nombre d'articles et les frais de port. La première règle de l'arbre porte sur un retard de plus de 1,5 jour.

**Le retard est-il la cause principale ?** C'est le signal le plus fort du modèle, et 62,5 % des clients livrés en retard sont mécontents. Mais seuls 32,7 % des mécontents ont eu un retard. La majorité a donc été livrée à temps : d'autres causes, absentes de nos données, interviennent. L'importance d'une variable ne prouve pas une cause.

## 5. Le script `insertion_scores.py`

1. Se connecte à PostgreSQL (mot de passe demandé, ou variable `PGPASSWORD`).
2. Charge le modèle et la requête créés par le notebook.
3. Calcule pour chaque commande la probabilité et la classe prédite.
4. Ajoute les lignes dans `dw.score_mecontentement` (`order_id`, `probabilite`, `classe_predite`, `date_calcul` rempli par la base).

Première exécution : 94 458 scores insérés.

## 6. Limites

- Les scores des commandes d'avant le 22 mai 2018 sont optimistes, car le modèle les a vues à l'apprentissage. Pour la page « Clients à risque », utiliser les commandes à partir de cette date.
- Le seuil a été choisi avec un modèle entraîné sans la validation, puis appliqué au modèle réentraîné.
- Les résultats de test ont été consultés avant d'ajuster la méthode du seuil : le score de test peut être un peu optimiste.
- Chaque exécution du script ajoute de nouvelles lignes. Le tableau de bord doit garder le `date_calcul` le plus récent.
