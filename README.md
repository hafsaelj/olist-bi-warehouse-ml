# olist-decision-warehouse

Projet d'informatique décisionnelle sur le jeu de données e-commerce brésilien Olist : entrepôt de données en étoile sous PostgreSQL, ETL (Extract, Transform, Load), analyse SQL, tableau de bord Power BI et modèle d'apprentissage automatique pour prédire les clients mécontents.

Module : Sciences des Données, Big Data et IA, ENSA Tétouan, A.U. 2026-2027.

## Description

Ce projet construit un système d'aide à la décision pour Olist, une place de marché en ligne brésilienne, à partir d'environ 100 000 commandes réelles passées entre 2016 et 2018. Il couvre la conception d'un entrepôt de données en schéma en étoile, un pipeline ETL sous PostgreSQL (schémas src, staging et dw, avec un rapport de qualité et une table de rejets), l'analyse SQL des ventes, de la livraison, de la satisfaction des clients et des vendeurs, ainsi qu'un tableau de bord Power BI de deux pages pour la direction. Un défi final utilise scikit-learn (arbre de décision et forêt aléatoire) pour prédire quelles commandes livrées recevront une mauvaise note, puis écrit les scores dans l'entrepôt.

## Données

Jeu de données : Brazilian E-Commerce Public Dataset by Olist, disponible sur Kaggle :
https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce

Les fichiers CSV ne sont pas inclus dans le dépôt : téléchargez-les depuis le lien ci-dessus et placez-les dans un dossier `data/` (ignoré par Git).
