-- Étape 3 : Analyses SQL du Data Warehouse
-- A. ANALYSE DES VENTES
-- A.1. Chiffre d'affaires, nombre de commandes
--      et panier moyen par mois

SELECT
    d.annee,
    d.mois,

    ROUND(SUM(f.prix_article), 2) AS chiffre_affaires,

    COUNT(DISTINCT f.order_id) AS nombre_commandes,

    ROUND(
        SUM(f.prix_article)
        / NULLIF(COUNT(DISTINCT f.order_id), 0),
        2
    ) AS panier_moyen

FROM dw.fact_ventes AS f

INNER JOIN dw.dim_date AS d
    ON f.date_achat_sk = d.date_sk

GROUP BY
    d.annee,
    d.mois

ORDER BY
    d.annee,
    d.mois;


-- A.2. Évolution mensuelle du chiffre d'affaires (%)


WITH ca_mensuel AS (
    SELECT
        d.annee,
        d.mois,
        MAKE_DATE(d.annee, d.mois, 1) AS date_mois,
        SUM(f.prix_article) AS chiffre_affaires

    FROM dw.fact_ventes AS f

    INNER JOIN dw.dim_date AS d
        ON f.date_achat_sk = d.date_sk

    GROUP BY
        d.annee,
        d.mois
),

comparaison_mensuelle AS (
    SELECT
        annee,
        mois,
        date_mois,
        chiffre_affaires,

        LAG(chiffre_affaires) OVER (
            ORDER BY date_mois
        ) AS ca_precedent,

        LAG(date_mois) OVER (
            ORDER BY date_mois
        ) AS date_mois_precedent

    FROM ca_mensuel
)

SELECT
    annee,
    mois,
    ROUND(chiffre_affaires, 2) AS chiffre_affaires,

    CASE
        WHEN date_mois_precedent =
             date_mois - INTERVAL '1 month'
        THEN ROUND(ca_precedent, 2)
        ELSE NULL
    END AS ca_mois_precedent,

    CASE
        WHEN date_mois_precedent =
             date_mois - INTERVAL '1 month'
        THEN ROUND(
            100.0 * (chiffre_affaires - ca_precedent)
            / NULLIF(ca_precedent, 0),
            2
        )
        ELSE NULL
    END AS evolution_ca_pct

FROM comparaison_mensuelle

ORDER BY
    annee,
    mois;

-- A.3. Top 10 des catégories de produits
--      et contribution au chiffre d'affaires total

-- Calcul du chiffre d'affaires par catégorie
WITH ca_par_categorie AS (
    SELECT
        p.categorie_en AS categorie,
        SUM(f.prix_article) AS chiffre_affaires

    FROM dw.fact_ventes AS f

    INNER JOIN dw.dim_produit AS p
        ON f.produit_sk = p.produit_sk

    GROUP BY
        p.categorie_en
),

-- Calcul du chiffre d'affaires total
contribution_categories AS (
    SELECT
        categorie,
        chiffre_affaires,
        SUM(chiffre_affaires) OVER () AS ca_total

    FROM ca_par_categorie
)

-- Sélection des dix catégories les plus performantes
SELECT
    categorie,
    ROUND(chiffre_affaires, 2) AS chiffre_affaires,

    ROUND(
        100.0 * chiffre_affaires
        / NULLIF(ca_total, 0),
        2
    ) AS part_ca_pct

FROM contribution_categories

ORDER BY
    contribution_categories.chiffre_affaires DESC,
    categorie

LIMIT 10;

-- A.4. Chiffre d'affaires par État client et catégorie
--      avec sous-totaux et total général

SELECT
    CASE
        WHEN GROUPING(g.etat) = 1
        THEN 'TOTAL GENERAL'
        ELSE g.etat::TEXT
    END AS etat_client,

    CASE
        WHEN GROUPING(p.categorie_en) = 1
        THEN 'TOUTES CATEGORIES'
        ELSE p.categorie_en
    END AS categorie,

    ROUND(SUM(f.prix_article), 2) AS chiffre_affaires,

    CASE
        WHEN GROUPING(g.etat) = 1
        THEN 'Total général'

        WHEN GROUPING(p.categorie_en) = 1
        THEN 'Sous-total État'

        ELSE 'Détail'
    END AS niveau_agregation

FROM dw.fact_ventes AS f

INNER JOIN dw.dim_geographie AS g
    ON f.geo_client_sk = g.geo_sk

INNER JOIN dw.dim_produit AS p
    ON f.produit_sk = p.produit_sk

GROUP BY ROLLUP (
    g.etat,
    p.categorie_en
)

ORDER BY
    GROUPING(g.etat),
    g.etat,
    GROUPING(p.categorie_en),
    p.categorie_en;


-- A.5. Panier moyen par catégorie de produits
--      et région du client

SELECT
    g.region AS region_client,
    p.categorie_en AS categorie,

    ROUND(SUM(f.prix_article), 2) AS chiffre_affaires,

    COUNT(DISTINCT f.order_id) AS nombre_commandes,

    ROUND(
        SUM(f.prix_article)
        / NULLIF(COUNT(DISTINCT f.order_id), 0),
        2
    ) AS panier_moyen

FROM dw.fact_ventes AS f

INNER JOIN dw.dim_geographie AS g
    ON f.geo_client_sk = g.geo_sk

INNER JOIN dw.dim_produit AS p
    ON f.produit_sk = p.produit_sk

GROUP BY
    g.region,
    p.categorie_en

ORDER BY
    g.region,
    panier_moyen DESC NULLS LAST,
    categorie;


-- B. ANALYSE DES LIVRAISONS

-- B.1. Délai moyen de livraison et taux de retard
--      par État du client

-- Calcul des indicateurs intermédiaires par État
WITH livraison_par_etat AS (
    SELECT
        g.etat AS etat_client,

        COUNT(*) AS nombre_commandes_livrees,

        COUNT(*) FILTER (
            WHERE c.delai_jours >= 0
        ) AS nombre_delais_valides,

        SUM(c.delai_jours) FILTER (
            WHERE c.delai_jours >= 0
        ) AS somme_delais,

        COUNT(c.retard_jours) AS nombre_retards_calculables,

        COUNT(*) FILTER (
            WHERE c.retard_jours > 0
        ) AS nombre_commandes_en_retard

    FROM dw.commandes AS c

    INNER JOIN dw.dim_geographie AS g
        ON c.geo_client_sk = g.geo_sk

    INNER JOIN dw.dim_statut_commande AS s
        ON c.statut_sk = s.statut_sk

    WHERE s.order_status = 'delivered'

    GROUP BY
        g.etat
)

-- Calcul du délai moyen et du taux de retard
SELECT
    etat_client,
    nombre_commandes_livrees,
    nombre_delais_valides,

    ROUND(
        somme_delais::NUMERIC
        / NULLIF(nombre_delais_valides, 0),
        2
    ) AS delai_moyen_jours,

    nombre_retards_calculables,
    nombre_commandes_en_retard,

    ROUND(
        100.0 * nombre_commandes_en_retard
        / NULLIF(nombre_retards_calculables, 0),
        2
    ) AS taux_retard_pct

FROM livraison_par_etat

ORDER BY
    taux_retard_pct DESC NULLS LAST,
    etat_client;  


-- B.2. Les cinq États les plus touchés par les retards

-- Calcul des indicateurs de livraison par État
WITH livraison_par_etat AS (
    SELECT
        g.etat AS etat_client,

        COUNT(*) AS nombre_commandes_livrees,

        AVG(c.delai_jours) FILTER (
            WHERE c.delai_jours >= 0
        ) AS delai_moyen_jours,

        COUNT(c.retard_jours) AS nombre_retards_calculables,

        COUNT(*) FILTER (
            WHERE c.retard_jours > 0
        ) AS nombre_commandes_en_retard

    FROM dw.commandes AS c

    INNER JOIN dw.dim_geographie AS g
        ON c.geo_client_sk = g.geo_sk

    INNER JOIN dw.dim_statut_commande AS s
        ON c.statut_sk = s.statut_sk

    WHERE s.order_status = 'delivered'

    GROUP BY
        g.etat
),

-- Calcul du taux de retard par État
taux_par_etat AS (
    SELECT
        etat_client,
        nombre_commandes_livrees,
        delai_moyen_jours,
        nombre_retards_calculables,
        nombre_commandes_en_retard,

        100.0 * nombre_commandes_en_retard
        / NULLIF(nombre_retards_calculables, 0)
            AS taux_retard_pct

    FROM livraison_par_etat
)

-- Sélection des cinq États les plus touchés
SELECT
    etat_client,
    nombre_commandes_livrees,

    ROUND(delai_moyen_jours, 2) AS delai_moyen_jours,

    nombre_retards_calculables,
    nombre_commandes_en_retard,

    ROUND(taux_retard_pct, 2) AS taux_retard_pct

FROM taux_par_etat

WHERE taux_retard_pct IS NOT NULL

ORDER BY
    taux_par_etat.taux_retard_pct DESC,
    etat_client

LIMIT 5;


-- C. ANALYSE DE LA SATISFACTION CLIENT

-- C.1. Comparaison de la note moyenne des commandes
--      livrées en retard et sans retard

-- Sélection et classification des commandes notées
WITH commandes_notees AS (
    SELECT
        c.order_id,
        c.note_client,

        CASE
            WHEN c.retard_jours > 0
            THEN 'En retard'

            ELSE 'Sans retard'
        END AS situation_livraison

    FROM dw.commandes AS c

    INNER JOIN dw.dim_statut_commande AS s
        ON c.statut_sk = s.statut_sk

    WHERE s.order_status = 'delivered'
        AND c.retard_jours IS NOT NULL
        AND c.note_client BETWEEN 1 AND 5
)

-- Calcul de la note moyenne par situation de livraison
SELECT
    situation_livraison,

    COUNT(*) AS nombre_commandes_notees,

    ROUND(
        SUM(note_client)::NUMERIC
        / NULLIF(COUNT(*), 0),
        2
    ) AS note_moyenne

FROM commandes_notees

GROUP BY
    situation_livraison

ORDER BY
    situation_livraison DESC;


-- C.2. Analyse de la note moyenne par tranche de retard

-- Sélection et classification des commandes par tranche
WITH commandes_par_tranche AS (
    SELECT
        c.order_id,
        c.note_client,

        CASE
            WHEN c.retard_jours <= 0
            THEN 'Sans retard'

            WHEN c.retard_jours BETWEEN 1 AND 3
            THEN '1 à 3 jours'

            WHEN c.retard_jours BETWEEN 4 AND 7
            THEN '4 à 7 jours'

            ELSE 'Plus de 7 jours'
        END AS tranche_retard,

        CASE
            WHEN c.retard_jours <= 0 THEN 1

            WHEN c.retard_jours BETWEEN 1 AND 3 THEN 2

            WHEN c.retard_jours BETWEEN 4 AND 7 THEN 3

            ELSE 4
        END AS ordre_tranche

    FROM dw.commandes AS c

    INNER JOIN dw.dim_statut_commande AS s
        ON c.statut_sk = s.statut_sk

    WHERE s.order_status = 'delivered'
        AND c.retard_jours IS NOT NULL
        AND c.note_client BETWEEN 1 AND 5
)

-- Calcul de la note moyenne par tranche de retard
SELECT
    tranche_retard,

    COUNT(*) AS nombre_commandes_notees,

    ROUND(
        SUM(note_client)::NUMERIC
        / NULLIF(COUNT(*), 0),
        2
    ) AS note_moyenne

FROM commandes_par_tranche

GROUP BY
    tranche_retard,
    ordre_tranche

ORDER BY
    ordre_tranche;



-- D. ANALYSE DES VENDEURS

-- D.1. Classement des vendeurs par chiffre d'affaires
--      au sein de chaque État

-- Regroupement des articles par commande et vendeur
WITH ventes_par_commande_vendeur AS (
    SELECT
        f.vendeur_sk,
        f.order_id,
        g.etat AS etat_vendeur,
        SUM(f.prix_article) AS ca_commande_vendeur

    FROM dw.fact_ventes AS f

    INNER JOIN dw.dim_geographie AS g
        ON f.geo_vendeur_sk = g.geo_sk

    GROUP BY
        f.vendeur_sk,
        f.order_id,
        g.etat
),

-- Calcul des indicateurs de performance par vendeur
performance_vendeurs AS (
    SELECT
        dv.seller_id,
        v.etat_vendeur,
        SUM(v.ca_commande_vendeur) AS chiffre_affaires,

        COUNT(DISTINCT v.order_id) AS nombre_commandes,

        COUNT(c.note_client) FILTER (
            WHERE c.note_client BETWEEN 1 AND 5
        ) AS nombre_commandes_notees,

        AVG(c.note_client) FILTER (
            WHERE c.note_client BETWEEN 1 AND 5
        ) AS note_moyenne

    FROM ventes_par_commande_vendeur AS v

    INNER JOIN dw.dim_vendeur AS dv
        ON v.vendeur_sk = dv.vendeur_sk

    INNER JOIN dw.commandes AS c
        ON v.order_id = c.order_id

    GROUP BY
        dv.seller_id,
        v.etat_vendeur
),

-- Classement des vendeurs au sein de chaque État
classement_vendeurs AS (
    SELECT
        seller_id,
        etat_vendeur,
        chiffre_affaires,
        nombre_commandes,
        nombre_commandes_notees,
        note_moyenne,

        RANK() OVER (
            PARTITION BY etat_vendeur
            ORDER BY chiffre_affaires DESC
        ) AS rang_vendeur

    FROM performance_vendeurs
)

-- Affichage des résultats
SELECT
    etat_vendeur,
    rang_vendeur,
    seller_id,
    ROUND(chiffre_affaires, 2) AS chiffre_affaires,
    nombre_commandes,
    nombre_commandes_notees,
    ROUND(note_moyenne, 2) AS note_moyenne

FROM classement_vendeurs

ORDER BY
    etat_vendeur,
    rang_vendeur,
    seller_id;



-- D.2. Identification des vendeurs à surveiller
--      Au moins 20 commandes et une note moyenne inférieure à 3

-- Regroupement des articles par commande et vendeur
WITH ventes_par_commande_vendeur AS (
    SELECT
        f.vendeur_sk,
        f.order_id,
        g.etat AS etat_vendeur,
        SUM(f.prix_article) AS ca_commande_vendeur

    FROM dw.fact_ventes AS f

    INNER JOIN dw.dim_geographie AS g
        ON f.geo_vendeur_sk = g.geo_sk

    GROUP BY
        f.vendeur_sk,
        f.order_id,
        g.etat
),

-- Calcul des indicateurs de performance par vendeur
performance_vendeurs AS (
    SELECT
        dv.seller_id,
        v.etat_vendeur,
        SUM(v.ca_commande_vendeur) AS chiffre_affaires,

        COUNT(DISTINCT v.order_id) AS nombre_commandes,

        COUNT(c.note_client) FILTER (
            WHERE c.note_client BETWEEN 1 AND 5
        ) AS nombre_commandes_notees,

        AVG(c.note_client) FILTER (
            WHERE c.note_client BETWEEN 1 AND 5
        ) AS note_moyenne

    FROM ventes_par_commande_vendeur AS v

    INNER JOIN dw.dim_vendeur AS dv
        ON v.vendeur_sk = dv.vendeur_sk

    INNER JOIN dw.commandes AS c
        ON v.order_id = c.order_id

    GROUP BY
        dv.seller_id,
        v.etat_vendeur
)

-- Sélection des vendeurs à surveiller
SELECT
    seller_id,
    etat_vendeur,
    ROUND(chiffre_affaires, 2) AS chiffre_affaires,
    nombre_commandes,
    nombre_commandes_notees,
    ROUND(note_moyenne, 2) AS note_moyenne

FROM performance_vendeurs

WHERE nombre_commandes >= 20
    AND note_moyenne < 3

ORDER BY
    performance_vendeurs.note_moyenne ASC,
    nombre_commandes DESC,
    seller_id;



-- E. INDICATEURS COMPLÉMENTAIRES

-- E.1. Note moyenne globale des clients

SELECT
    COUNT(*) AS nombre_commandes_notees,

    ROUND(
        SUM(note_client)::NUMERIC
        / NULLIF(COUNT(*), 0),
        2
    ) AS note_moyenne_globale

FROM dw.commandes

WHERE note_client BETWEEN 1 AND 5;



-- E.2. Taux de mécontentement des clients

-- Sélection des commandes livrées et notées
WITH commandes_livrees_notees AS (
    SELECT
        c.order_id,
        c.note_client

    FROM dw.commandes AS c

    INNER JOIN dw.dim_statut_commande AS s
        ON c.statut_sk = s.statut_sk

    WHERE s.order_status = 'delivered'
        AND c.note_client BETWEEN 1 AND 5
)

-- Calcul du taux de mécontentement
SELECT
    COUNT(*) AS nombre_commandes_livrees_notees,

    COUNT(*) FILTER (
        WHERE note_client <= 2
    ) AS nombre_commandes_mecontentes,

    ROUND(
        100.0 * COUNT(*) FILTER (WHERE note_client <= 2)
        / NULLIF(COUNT(*), 0),
        2
    ) AS taux_mecontentement_pct

FROM commandes_livrees_notees;

