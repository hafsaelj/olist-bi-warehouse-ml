# Contrôles de qualité des données — Projet BI Olist

## 1. Objectif

Les contrôles de qualité permettent d'identifier les anomalies présentes dans les données sources avant leur intégration dans l'entrepôt de données.

## 2. Résultats et règles de traitement

| Défaut | Nombre de cas | Règle de traitement |
|---|---|---|
| Dates de livraison manquantes | 2 965 commandes (2,98 %) | Conserver les commandes et laisser les délais et retards à NULL en l'absence de date de livraison. |
| Catégories de produits manquantes | 610 produits (1,85 %) | Affecter la catégorie « Unknown ». |
| Traductions de catégories manquantes | 2 catégories concernant 13 produits | Compléter les traductions par une correspondance manuelle validée. |
| Plusieurs avis pour une même commande | 547 commandes, 551 avis supplémentaires | Sélectionner le dernier avis valide selon la date de réponse, avec un départage déterministe. |
| Écarts entre paiements et prix + frais de port | 303 commandes (0,31 %) | Signaler les écarts supérieurs à 0,01 BRL et conserver les montants originaux. |
| Doublons complets | 261 831 lignes dans geolocation | Dédoublonner dans staging uniquement si cette source est utilisée. |
| Duplication des clés métier contrôlées | 0 | Garantir l'unicité avant le chargement dans dw. |
| Identifiants obligatoires manquants | 0 | Rejeter et tracer les lignes non conformes. |
| Références inexistantes | 0 | Contrôler l'intégrité référentielle et tracer les rejets. |
| Prix ou frais de port négatifs | 0 | Accepter uniquement les montants positifs ou nuls. |
| Notes clients manquantes ou invalides dans les avis | 0 | Accepter les notes entières de 1 à 5. Affecter NULL aux commandes sans avis valide. |
| Incohérences chronologiques | 1 382 commandes, 1 609 occurrences | Signaler les anomalies, conserver les dates sources et exclure les dates incohérentes des indicateurs concernés. |
| Commandes livrées sans date de livraison | 8 commandes | Conserver les commandes avec délai et retard à NULL. |
| Commandes annulées avec date de livraison | 6 commandes | Conserver le statut original et exclure ces commandes des indicateurs de livraison. |
| Commandes sans articles | 775 commandes (0,78 %) | Conserver les commandes valides sans créer de lignes fictives dans fact_ventes. |
| Montants de paiement manquants, non numériques ou négatifs | 0 | Rejeter les montants non conformes. |
| Nombre d'échéances manquant, non entier ou négatif | 0 | Accepter uniquement les entiers positifs ou nuls. |
| Numéros séquentiels de paiement invalides | 0 | Accepter uniquement les entiers strictement positifs. |
| Numéros d'articles invalides | 0 | Accepter uniquement les entiers strictement positifs. |

## 3. Conclusion

Les 12 contrôles principaux et les 4 contrôles complémentaires ont permis d'identifier les anomalies et de définir les règles de nettoyage nécessaires à l'intégration des données.

Les données originales du schéma src seront conservées sans modification. Les transformations et corrections seront réalisées pendant le processus ETL, dans le schéma staging, avant le chargement dans le schéma dw.

Les anomalies bloquantes seront rejetées et tracées afin de garantir la qualité et l'intégrité des données intégrées.

Les nombres d'anomalies ne doivent pas être additionnés, car une même commande peut être concernée par plusieurs contrôles.