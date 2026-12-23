# Tableau de synthèse des contrôles de qualité des données Olist

## 1. Contrôles principaux

| N° | Défaut constaté | Nombre | Règle de traitement |
|---|---|---|---|
| 1 | Dates de livraison manquantes | 2 965 commandes (2,98 %) | Conserver les commandes avec une date de livraison à NULL. Les exclure du calcul des délais et des retards de livraison. |
| 2 | Catégories de produits manquantes | 610 produits (1,85 %) | Remplacer les catégories manquantes par « Unknown » afin de préserver les produits et leurs données de vente. |
| 3 | Traductions de catégories manquantes | 2 catégories concernant 13 produits | Traduire manuellement en anglais les deux catégories dont la traduction est absente du fichier source. |
| 4 | Plusieurs avis pour une même commande | 547 commandes, 1 098 avis concernés, dont 551 supplémentaires | Conserver un seul avis valide par commande, en sélectionnant le plus récent selon `review_answer_timestamp`, avec un critère de départage en cas d'égalité. |
| 5 | Écarts entre les paiements et les montants attendus | 303 commandes sur 98 665 (0,31 %). Somme des écarts absolus : 3 271,95 BRL. | Conserver les montants originaux et signaler les écarts supérieurs à 0,01 BRL, sans correction automatique. Calculer le chiffre d'affaires à partir des prix des articles. |
| 6 | Doublons complets | 261 831 doublons dans `geolocation` (26,18 %). Aucun dans les 8 autres tables. | Supprimer les doublons complets de `geolocation` dans le staging si cette table est utilisée, sans modifier les données sources. |
| 6 | Unicité des clés métier | 0 doublon | Aucune correction nécessaire. Garantir l'unicité des clés métier lors du chargement. |
| 7 | Identifiants manquants | 0 | Aucune correction nécessaire. Rejeter et tracer toute ligne présentant un identifiant obligatoire manquant lors de l'ETL. |
| 8 | Références inexistantes entre les tables | 0 | Aucune correction nécessaire. Rejeter et tracer les lignes présentant une référence obligatoire inexistante. |
| 9 | Prix et frais de port négatifs | 0 | Aucune correction nécessaire. Rejeter les lignes présentant des prix ou des frais de port négatifs. |
| 10 | Notes clients manquantes ou invalides | 0 parmi les 99 224 avis | Accepter uniquement les notes entières comprises entre 1 et 5. Rejeter les avis invalides sans supprimer les commandes associées. Affecter NULL aux commandes sans avis valide. |
| 11 | Incohérences chronologiques | 1 382 commandes présentant 1 609 occurrences | Conserver les commandes et leurs données de vente. Signaler les incohérences et exclure les dates non fiables des calculs concernés, sans inventer de nouvelles dates. |
| 11 | Incohérences entre le statut et la livraison | 8 commandes `delivered` sans date et 6 commandes `canceled` avec une date | Conserver les statuts originaux et signaler les anomalies. Exclure les commandes concernées des indicateurs de livraison lorsque leurs données ne sont pas fiables. |
| 12 | Commandes sans articles | 775 commandes (0,78 %) | Conserver les commandes valides dans `dw.commandes`, sans créer de lignes artificielles dans `dw.fact_ventes`. Signaler la commande au statut `shipped` sans articles comme anomalie à vérifier. |

## 2. Contrôles numériques complémentaires

| N° | Défaut constaté | Nombre | Règle de traitement |
|---|---|---|---|
| A | Montants des paiements manquants, non numériques ou négatifs | 0 | Accepter uniquement les montants numériques, non NULL et supérieurs ou égaux à zéro. Rejeter et tracer les valeurs non conformes. |
| B | Nombre d'échéances manquant, invalide ou négatif | 0 | Accepter uniquement les nombres entiers, non NULL et supérieurs ou égaux à zéro. Rejeter les valeurs non conformes. |
| C | Numéros séquentiels des paiements invalides | 0 | Accepter uniquement les nombres entiers strictement positifs et non NULL. Rejeter les lignes non conformes. |
| D | Numéros d'articles invalides | 0 | Accepter uniquement les nombres entiers strictement positifs et non NULL. Rejeter les lignes non conformes. |

## 3. Remarques

- Les 8 commandes livrées sans date de livraison sont déjà comprises dans les 2 965 commandes sans date de livraison.
- Les 1 609 occurrences correspondent à 1 382 commandes distinctes.
- Le montant de 3 271,95 BRL comprend tous les écarts absolus, y compris ceux inférieurs ou égaux à 0,01 BRL.

## 4. Conclusion

Les contrôles de qualité réalisés sur les neuf tables sources ont permis d'identifier les principales anomalies susceptibles d'affecter la fiabilité de l'entrepôt de données.

Les règles de traitement définies visent à garantir la cohérence, l'intégrité et la qualité des données tout en préservant les informations commerciales originales.

Les corrections et transformations seront appliquées lors du processus ETL, sans modification des données brutes du schéma `src`. Les anomalies bloquantes seront enregistrées dans une table des rejets afin d'assurer leur traçabilité.