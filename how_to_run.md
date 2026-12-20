# Guide d'exécution du projet BI Olist

## Prérequis

- PostgreSQL 16
- pgAdmin 4
- Visual Studio Code
- Git
- Les 9 fichiers CSV dans le dossier `data/`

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