
# Analyse et interprétation des résultats SQL

## A. Analyse des ventes

### A.1. Chiffre d'affaires, nombre de commandes et panier moyen par mois

Le chiffre d'affaires présente une tendance globale à la hausse en 2017 et atteint son maximum en novembre 2017 avec 1 010 271,37 BRL pour 7 451 commandes. Le panier moyen de ce mois s'élève à 135,59 BRL, ce qui montre que le pic des ventes s'accompagne principalement d'un volume élevé de commandes.

### A.2. Évolution mensuelle du chiffre d'affaires (%)

Le chiffre d'affaires augmente de 52,10 % en novembre 2017 par rapport à octobre, avant de diminuer de 26,36 % en décembre. Les variations extrêmes observées au début et à la fin de la période doivent être interprétées avec prudence en raison du faible volume de ventes enregistré sur certains mois.

### A.3. Top 10 des catégories de produits et contribution au chiffre d'affaires total

La catégorie health_beauty arrive en tête avec un chiffre d'affaires de 1 258 681,34 BRL, représentant 9,26 % du chiffre d'affaires total, suivie de la catégorie watches_gifts (8,87 %). Les dix premières catégories concentrent environ 62,4 % du chiffre d'affaires, ce qui montre leur importance dans les performances commerciales d'Olist.

### A.4. Chiffre d'affaires par État client et catégorie avec sous-totaux et total général

L'État de São Paulo représente 38,28 % du chiffre d'affaires total, avec un montant de 5 202 955,05 BRL. Dans cet État, la catégorie bed_bath_table génère le chiffre d'affaires le plus élevé, avec 478 284,52 BRL.

### A.5. Panier moyen par catégorie de produits et région du client

La catégorie computers présente le panier moyen le plus élevé dans quatre des cinq régions du Brésil. Dans la région Norte, la catégorie small_appliances_home_oven_and_coffee atteint un panier moyen de 1 999 BRL, mais ce résultat doit être nuancé puisqu'il repose sur seulement deux commandes.

## B. Analyse des livraisons

### B.1. Délai moyen de livraison et taux de retard par État du client

Les performances logistiques varient selon les États, avec un délai moyen de 29,80 jours à Roraima contre seulement 8,74 jours à São Paulo. Alagoas présente le taux de retard le plus élevé avec 21,12 %, contre 4,55 % à São Paulo, ce qui révèle des disparités géographiques importantes.

### B.2. Les cinq États les plus touchés par les retards

L’État d’Alagoas présente le taux de retard le plus élevé (21,12 %), suivi du Maranhão (17,73 %) et de Sergipe (15,32 %). Les cinq États identifiés se situent dans la région Nord-Est du Brésil, ce qui suggère de concentrer les efforts d’amélioration logistique sur cette région.

## C. Analyse de la satisfaction client

### C.1. Comparaison de la note moyenne des commandes livrées en retard et sans retard

Les commandes livrées sans retard obtiennent une note moyenne de 4,29/5, contre 2,27/5 pour les commandes livrées en retard. Malgré la différence de taille entre les deux groupes (88 101 contre 6 357 commandes), cet écart de 2,02 points montre une forte association entre les retards de livraison et la diminution de la satisfaction client.

### C.2. Analyse de la note moyenne par tranche de retard

La note moyenne diminue progressivement avec la durée du retard, passant de 4,29/5 pour les commandes sans retard à 1,70/5 pour celles présentant un retard supérieur à sept jours. Cette baisse de 2,59 points met en évidence une forte association entre la durée du retard et le mécontentement des clients.

## D. Analyse des vendeurs

### D.1. Classement des vendeurs par chiffre d'affaires au sein de chaque État

Le vendeur classé premier dans l’État de São Paulo réalise un chiffre d’affaires de 229 472,63 BRL pour 1 132 commandes, tandis que le premier vendeur de Bahia réalise 222 776,05 BRL pour 358 commandes. Le classement par État permet d’identifier les vendeurs les plus performants commercialement et de comparer leurs performances.

### D.2. Identification des vendeurs à surveiller

Sept vendeurs ayant réalisé au moins 20 commandes présentent une note moyenne inférieure à 3/5, dont cinq situés dans l’État de São Paulo. Une attention particulière doit être accordée au vendeur de Rio de Janeiro ayant la note la plus faible (1,26/5) et au vendeur de São Paulo ayant réalisé 202 commandes malgré une note moyenne de 2,70/5.

## E. Indicateurs complémentaires

### E.1. Note moyenne globale des clients

La note moyenne globale des clients est de 4,09/5, calculée sur 98 673 commandes disposant d’une note valide. Ce résultat traduit un niveau de satisfaction globalement favorable, malgré les problèmes de livraison et les faibles évaluations observées chez certains vendeurs.

### E.2. Taux de mécontentement des clients

Parmi les 95 832 commandes livrées et notées, 12 273 présentent une note inférieure ou égale à 2, soit un taux de mécontentement de 12,81 %. Cette proportion minoritaire met en évidence un déséquilibre des classes à prendre en compte lors de la construction et de l’évaluation du modèle de Machine Learning.