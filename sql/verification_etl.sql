
-- ============================================================
-- VERIFICATION ETL : Projet BI Olist
-- ============================================================
-- Objectif : verifier la qualite, l'exhaustivite et
-- l'integrite des donnees apres execution de etl.sql.
-- ============================================================


-- ============================================================
-- 1. Verification des volumes du Data Warehouse
-- ============================================================

WITH volumes AS (
    SELECT 'dim_date' AS table_dw,
           COUNT(*) AS nombre_lignes,
           800 AS attendu
    FROM dw.dim_date

    UNION ALL

    SELECT 'dim_client', COUNT(*), 99441
    FROM dw.dim_client

    UNION ALL

    SELECT 'dim_produit', COUNT(*), 32951
    FROM dw.dim_produit

    UNION ALL

    SELECT 'dim_vendeur', COUNT(*), 3095
    FROM dw.dim_vendeur

    UNION ALL

    SELECT 'dim_geographie', COUNT(*), 4415
    FROM dw.dim_geographie

    UNION ALL

    SELECT 'dim_statut_commande', COUNT(*), 8
    FROM dw.dim_statut_commande

    UNION ALL

    SELECT 'commandes', COUNT(*), 99441
    FROM dw.commandes

    UNION ALL

    SELECT 'fact_ventes', COUNT(*), 112650
    FROM dw.fact_ventes

    UNION ALL

    SELECT 'paiements_commande', COUNT(*), 103886
    FROM dw.paiements_commande
)
SELECT
    table_dw,
    nombre_lignes,
    attendu,
    nombre_lignes - attendu AS ecart,
    CASE
        WHEN nombre_lignes = attendu THEN 'OK'
        ELSE 'A VERIFIER'
    END AS resultat
FROM volumes;


-- Nombre de scores ML (information uniquement)
-- Cette table est alimentee par la personne 4.

SELECT COUNT(*) AS nombre_scores
FROM dw.score_mecontentement;


-- ============================================================
-- 2. Verification du bilan de chargement du staging
-- ============================================================

WITH volumes AS (
    SELECT
        'src.customers' AS table_source,
        (SELECT COUNT(*) FROM src.customers) AS lignes_lues,
        (SELECT COUNT(*) FROM staging.customers) AS lignes_chargees

    UNION ALL

    SELECT 'src.sellers',
        (SELECT COUNT(*) FROM src.sellers),
        (SELECT COUNT(*) FROM staging.sellers)

    UNION ALL

    SELECT 'src.products',
        (SELECT COUNT(*) FROM src.products),
        (SELECT COUNT(*) FROM staging.products)

    UNION ALL

    SELECT 'src.orders',
        (SELECT COUNT(*) FROM src.orders),
        (SELECT COUNT(*) FROM staging.orders)

    UNION ALL

    SELECT 'src.order_items',
        (SELECT COUNT(*) FROM src.order_items),
        (SELECT COUNT(*) FROM staging.order_items)

    UNION ALL

    SELECT 'src.order_payments',
        (SELECT COUNT(*) FROM src.order_payments),
        (SELECT COUNT(*) FROM staging.order_payments)

    UNION ALL

    SELECT 'src.order_reviews',
        (SELECT COUNT(*) FROM src.order_reviews),
        (SELECT COUNT(*) FROM staging.order_reviews)
),
rejets AS (
    SELECT
        table_source,
        COUNT(*) AS lignes_rejetees
    FROM staging.rejets
    GROUP BY table_source
),
avis_valides AS (
    SELECT TRIM(r.order_id) AS order_id
    FROM src.order_reviews r
    WHERE NOT EXISTS (
        SELECT 1
        FROM staging.rejets rej
        WHERE rej.table_source = 'src.order_reviews'
          AND rej.donnees_brutes = TO_JSONB(r)
    )
),
avis_non_retenus AS (
    SELECT
        COUNT(*) - COUNT(DISTINCT order_id)
            AS nombre_non_retenus
    FROM avis_valides
),
bilan AS (
    SELECT
        v.table_source,
        v.lignes_lues,
        v.lignes_chargees,
        COALESCE(r.lignes_rejetees, 0)
            AS lignes_rejetees,
        CASE
            WHEN v.table_source = 'src.order_reviews'
            THEN a.nombre_non_retenus
            ELSE 0
        END AS lignes_non_retenues
    FROM volumes v
    LEFT JOIN rejets r
        ON v.table_source = r.table_source
    CROSS JOIN avis_non_retenus a
)
SELECT
    *,
    lignes_lues
        - lignes_chargees
        - lignes_rejetees
        - lignes_non_retenues AS ecart,
    CASE
        WHEN lignes_lues =
             lignes_chargees
             + lignes_rejetees
             + lignes_non_retenues
        THEN 'OK'
        ELSE 'A VERIFIER'
    END AS resultat
FROM bilan
ORDER BY table_source;


-- ============================================================
-- 3. Verification et tracabilite des rejets
-- ============================================================

-- Nombre total de rejets

SELECT COUNT(*) AS nombre_total_rejets
FROM staging.rejets;


-- Repartition des rejets par table et motif

SELECT
    table_source,
    motif_rejet,
    COUNT(*) AS nombre_rejets
FROM staging.rejets
GROUP BY table_source, motif_rejet
ORDER BY table_source, motif_rejet;


-- Verification de la structure de la table des rejets

SELECT
    column_name,
    data_type,
    is_nullable,
    is_identity,
    column_default
FROM information_schema.columns
WHERE table_schema = 'staging'
  AND table_name = 'rejets'
ORDER BY ordinal_position;


-- Verification de la cle primaire des rejets

SELECT
    conname AS nom_contrainte,
    pg_get_constraintdef(oid) AS definition
FROM pg_constraint
WHERE conrelid = 'staging.rejets'::regclass
  AND contype = 'p';


-- Verification des informations de tracabilite

SELECT COUNT(*) AS rejets_incomplets
FROM staging.rejets
WHERE NULLIF(TRIM(table_source), '') IS NULL
   OR NULLIF(TRIM(motif_rejet), '') IS NULL
   OR donnees_brutes IS NULL
   OR date_rejet IS NULL;


-- ============================================================
-- 4. Verification de l'unicite des cles metier
-- ============================================================

SELECT 'dim_date' AS table_dw,
       COUNT(*) - COUNT(DISTINCT date_complete) AS doublons
FROM dw.dim_date

UNION ALL

SELECT 'dim_client',
       COUNT(*) - COUNT(DISTINCT customer_id)
FROM dw.dim_client

UNION ALL

SELECT 'dim_produit',
       COUNT(*) - COUNT(DISTINCT product_id)
FROM dw.dim_produit

UNION ALL

SELECT 'dim_vendeur',
       COUNT(*) - COUNT(DISTINCT seller_id)
FROM dw.dim_vendeur

UNION ALL

SELECT 'dim_geographie',
       COUNT(*) - COUNT(DISTINCT (ville, etat))
FROM dw.dim_geographie

UNION ALL

SELECT 'dim_statut_commande',
       COUNT(*) - COUNT(DISTINCT order_status)
FROM dw.dim_statut_commande

UNION ALL

SELECT 'commandes',
       COUNT(*) - COUNT(DISTINCT order_id)
FROM dw.commandes

UNION ALL

SELECT 'fact_ventes',
       COUNT(*) - COUNT(DISTINCT (order_id, order_item_id))
FROM dw.fact_ventes

UNION ALL

SELECT 'paiements_commande',
       COUNT(*) - COUNT(DISTINCT (order_id, payment_sequential))
FROM dw.paiements_commande;


-- ============================================================
-- 5. Verification de l'integrite referentielle
-- ============================================================

-- Nombre de cles etrangeres et contraintes validees

SELECT
    COUNT(*) AS nombre_cles_etrangeres,
    COUNT(*) FILTER (
        WHERE convalidated = TRUE
    ) AS contraintes_validees,
    COUNT(*) FILTER (
        WHERE convalidated = FALSE
    ) AS contraintes_non_validees
FROM pg_constraint
WHERE contype = 'f'
  AND connamespace = 'dw'::regnamespace;


-- Detail des relations du Data Warehouse

SELECT
    conrelid::regclass AS table_source,
    confrelid::regclass AS table_referencee,
    pg_get_constraintdef(oid) AS definition_relation
FROM pg_constraint
WHERE contype = 'f'
  AND connamespace = 'dw'::regnamespace
ORDER BY conrelid::regclass::TEXT, conname;


-- ============================================================
-- 6. Verification des categories de produits
-- ============================================================

-- Categories manquantes remplacees par Unknown

SELECT
    COUNT(*) FILTER (
        WHERE categorie_pt = 'Unknown'
    ) AS categories_pt_unknown,
    COUNT(*) FILTER (
        WHERE categorie_en = 'Unknown'
    ) AS categories_en_unknown,
    COUNT(*) FILTER (
        WHERE categorie_pt IS NULL
           OR categorie_en IS NULL
           OR TRIM(categorie_pt) = ''
           OR TRIM(categorie_en) = ''
    ) AS categories_invalides
FROM dw.dim_produit;


-- Categories sans traduction anglaise dans le fichier source
-- Verification des traductions anglaises ajoutees manuellement

SELECT
    p.categorie_pt,
    p.categorie_en,
    COUNT(*) AS nombre_produits
FROM dw.dim_produit p
LEFT JOIN src.category_translation t
    ON p.categorie_pt = TRIM(t.product_category_name)
WHERE p.categorie_pt <> 'Unknown'
  AND NULLIF(TRIM(t.product_category_name_english), '') IS NULL
GROUP BY p.categorie_pt, p.categorie_en
ORDER BY p.categorie_pt;


-- ============================================================
-- 7. Verification de la dimension geographique
-- ============================================================

-- Repartition des Etats par region

SELECT
    region,
    COUNT(DISTINCT etat) AS nombre_etats,
    COUNT(*) AS nombre_localisations
FROM dw.dim_geographie
GROUP BY region
ORDER BY region;


-- Verification de la correspondance Etat / region

SELECT COUNT(*) AS regions_non_conformes
FROM dw.dim_geographie
WHERE region IS DISTINCT FROM
    CASE
        WHEN etat IN ('AC', 'AP', 'AM', 'PA', 'RO', 'RR', 'TO')
            THEN 'Norte'
        WHEN etat IN ('AL', 'BA', 'CE', 'MA', 'PB', 'PE', 'PI', 'RN', 'SE')
            THEN 'Nordeste'
        WHEN etat IN ('DF', 'GO', 'MT', 'MS')
            THEN 'Centro-Oeste'
        WHEN etat IN ('ES', 'MG', 'RJ', 'SP')
            THEN 'Sudeste'
        WHEN etat IN ('PR', 'RS', 'SC')
            THEN 'Sul'
        ELSE NULL
    END;


-- ============================================================
-- 8. Verification des avis clients
-- ============================================================

-- Un seul avis par commande et validite des notes

SELECT
    COUNT(*) AS nombre_avis_retenus,
    COUNT(*) - COUNT(DISTINCT order_id) AS doublons,
    COUNT(*) FILTER (
        WHERE review_score IS NULL
           OR review_score NOT BETWEEN 1 AND 5
    ) AS notes_invalides
FROM staging.order_reviews;


-- Verification de la selection du dernier avis valide

WITH avis_classes AS (
    SELECT
        TRIM(r.order_id) AS order_id,
        TRIM(r.review_id) AS review_id,
        TRIM(r.review_score)::SMALLINT AS review_score,
        NULLIF(TRIM(r.review_answer_timestamp), '')::TIMESTAMP
            AS review_answer_timestamp,
        ROW_NUMBER() OVER (
            PARTITION BY TRIM(r.order_id)
            ORDER BY
                NULLIF(TRIM(r.review_answer_timestamp), '')::TIMESTAMP
                    DESC NULLS LAST,
                TRIM(r.review_id) ASC
        ) AS rang
    FROM src.order_reviews r
    INNER JOIN staging.orders o
        ON TRIM(r.order_id) = o.order_id
    WHERE NOT EXISTS (
        SELECT 1
        FROM staging.rejets rej
        WHERE rej.table_source = 'src.order_reviews'
          AND rej.donnees_brutes = TO_JSONB(r)
    )
),
avis_attendus AS (
    SELECT *
    FROM avis_classes
    WHERE rang = 1
)
SELECT COUNT(*) AS avis_non_conformes
FROM avis_attendus a
FULL OUTER JOIN staging.order_reviews r
    ON a.order_id = r.order_id
WHERE a.order_id IS NULL
   OR r.order_id IS NULL
   OR a.review_id IS DISTINCT FROM r.review_id
   OR a.review_score IS DISTINCT FROM r.review_score
   OR a.review_answer_timestamp
      IS DISTINCT FROM r.review_answer_timestamp;


-- Verification des notes dans la table commandes

SELECT
    COUNT(*) FILTER (
        WHERE c.note_client IS NOT NULL
    ) AS commandes_avec_note,
    COUNT(*) FILTER (
        WHERE c.note_client IS NULL
    ) AS commandes_sans_note,
    COUNT(*) FILTER (
        WHERE c.note_client NOT BETWEEN 1 AND 5
    ) AS notes_invalides,
    COUNT(*) FILTER (
        WHERE c.note_client IS DISTINCT FROM r.review_score
    ) AS notes_non_conformes
FROM dw.commandes c
LEFT JOIN staging.order_reviews r
    ON c.order_id = r.order_id;


-- ============================================================
-- 9. Verification des delais et des retards
-- ============================================================

-- Disponibilite et validite des mesures

SELECT
    COUNT(*) AS nombre_commandes,
    COUNT(delai_jours) AS delais_disponibles,
    COUNT(*) FILTER (
        WHERE delai_jours IS NULL
    ) AS delais_indisponibles,
    COUNT(retard_jours) AS retards_disponibles,
    COUNT(*) FILTER (
        WHERE retard_jours IS NULL
    ) AS retards_indisponibles,
    COUNT(*) FILTER (
        WHERE delai_jours < 0
    ) AS delais_negatifs
FROM dw.commandes;


-- Repartition des commandes selon le retard

SELECT
    COUNT(*) FILTER (
        WHERE retard_jours < 0
    ) AS commandes_en_avance,
    COUNT(*) FILTER (
        WHERE retard_jours = 0
    ) AS commandes_a_la_date_prevue,
    COUNT(*) FILTER (
        WHERE retard_jours > 0
    ) AS commandes_en_retard,
    COUNT(retard_jours) AS commandes_evaluables,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE retard_jours > 0
        ) / NULLIF(COUNT(retard_jours), 0),
        2
    ) AS taux_retard_pct
FROM dw.commandes;


-- Verification des regles de calcul des mesures

WITH dates_controlees AS (
    SELECT
        order_id,
        delai_jours,
        retard_jours,
        order_purchase_timestamp,
        CASE
            WHEN order_delivered_customer_date IS NULL
              OR order_status <> 'delivered'
              OR order_delivered_customer_date < order_purchase_timestamp
              OR order_delivered_customer_date < order_approved_at
              OR order_delivered_customer_date < order_delivered_carrier_date
              OR order_approved_at < order_purchase_timestamp
              OR order_delivered_carrier_date < order_purchase_timestamp
              OR order_delivered_carrier_date < order_approved_at
            THEN NULL
            ELSE order_delivered_customer_date
        END AS livraison_valide,
        CASE
            WHEN order_estimated_delivery_date IS NULL
              OR order_estimated_delivery_date::DATE
                 < order_purchase_timestamp::DATE
            THEN NULL
            ELSE order_estimated_delivery_date
        END AS estimation_valide
    FROM staging.orders
)
SELECT
    COUNT(*) FILTER (
        WHERE delai_jours IS DISTINCT FROM
            (livraison_valide::DATE - order_purchase_timestamp::DATE)
    ) AS delais_non_conformes,
    COUNT(*) FILTER (
        WHERE retard_jours IS DISTINCT FROM
            (livraison_valide::DATE - estimation_valide::DATE)
    ) AS retards_non_conformes
FROM dates_controlees;


-- ============================================================
-- 10. Verification des commandes
-- ============================================================

-- Comparaison des commandes staging et DW

SELECT
    COUNT(*) FILTER (
        WHERE s.order_id IS NOT NULL
          AND c.order_id IS NULL
    ) AS commandes_absentes_dw,
    COUNT(*) FILTER (
        WHERE s.order_id IS NULL
          AND c.order_id IS NOT NULL
    ) AS commandes_supplementaires_dw
FROM staging.orders s
FULL OUTER JOIN dw.commandes c
    ON s.order_id = c.order_id;


-- Conservation des commandes sans articles

SELECT
    ds.order_status,
    COUNT(*) AS nombre_commandes_sans_articles
FROM dw.commandes c
INNER JOIN dw.dim_statut_commande ds
    ON c.statut_sk = ds.statut_sk
WHERE NOT EXISTS (
    SELECT 1
    FROM dw.fact_ventes f
    WHERE f.order_id = c.order_id
)
GROUP BY ds.order_status
ORDER BY nombre_commandes_sans_articles DESC;


-- Verification des mesures des commandes

SELECT
    COUNT(*) FILTER (
        WHERE c.delai_jours IS DISTINCT FROM s.delai_jours
    ) AS delais_non_conformes,
    COUNT(*) FILTER (
        WHERE c.retard_jours IS DISTINCT FROM s.retard_jours
    ) AS retards_non_conformes
FROM dw.commandes c
INNER JOIN staging.orders s
    ON c.order_id = s.order_id;


-- Verification des dimensions associees aux commandes

SELECT
    COUNT(*) FILTER (
        WHERE da.date_complete IS DISTINCT FROM
              o.order_purchase_timestamp::DATE
    ) AS dates_achat_non_conformes,

    COUNT(*) FILTER (
        WHERE dl.date_complete IS DISTINCT FROM
              o.order_delivered_customer_date::DATE
    ) AS dates_livraison_non_conformes,

    COUNT(*) FILTER (
        WHERE de.date_complete IS DISTINCT FROM
              o.order_estimated_delivery_date::DATE
    ) AS dates_estimees_non_conformes,

    COUNT(*) FILTER (
        WHERE dc.customer_id IS DISTINCT FROM o.customer_id
    ) AS clients_non_conformes,

    COUNT(*) FILTER (
        WHERE dg.ville IS DISTINCT FROM s.customer_city
           OR dg.etat IS DISTINCT FROM s.customer_state
    ) AS geographies_non_conformes,

    COUNT(*) FILTER (
        WHERE ds.order_status IS DISTINCT FROM o.order_status
    ) AS statuts_non_conformes

FROM dw.commandes c
INNER JOIN staging.orders o
    ON c.order_id = o.order_id
INNER JOIN staging.customers s
    ON o.customer_id = s.customer_id
LEFT JOIN dw.dim_date da
    ON c.date_achat_sk = da.date_sk
LEFT JOIN dw.dim_date dl
    ON c.date_livraison_sk = dl.date_sk
LEFT JOIN dw.dim_date de
    ON c.date_estimee_sk = de.date_sk
LEFT JOIN dw.dim_client dc
    ON c.client_sk = dc.client_sk
LEFT JOIN dw.dim_geographie dg
    ON c.geo_client_sk = dg.geo_sk
LEFT JOIN dw.dim_statut_commande ds
    ON c.statut_sk = ds.statut_sk;


-- ============================================================
-- 11. Verification de la table de faits des ventes
-- ============================================================

-- Comparaison des articles staging et DW

SELECT
    COUNT(*) FILTER (
        WHERE s.order_id IS NOT NULL
          AND f.order_id IS NULL
    ) AS articles_absents_dw,

    COUNT(*) FILTER (
        WHERE s.order_id IS NULL
          AND f.order_id IS NOT NULL
    ) AS articles_supplementaires_dw,

    COUNT(*) FILTER (
        WHERE s.order_id IS NOT NULL
          AND f.order_id IS NOT NULL
          AND s.price IS DISTINCT FROM f.prix_article
    ) AS prix_non_conformes,

    COUNT(*) FILTER (
        WHERE s.order_id IS NOT NULL
          AND f.order_id IS NOT NULL
          AND s.freight_value IS DISTINCT FROM f.frais_port
    ) AS frais_port_non_conformes

FROM staging.order_items s
FULL OUTER JOIN dw.fact_ventes f
    ON s.order_id = f.order_id
   AND s.order_item_id = f.order_item_id;


-- Verification des valeurs financieres et des notes

SELECT
    COUNT(*) FILTER (
        WHERE prix_article IS NULL
           OR prix_article < 0
           OR prix_article = 'NaN'::NUMERIC
    ) AS prix_invalides,

    COUNT(*) FILTER (
        WHERE frais_port IS NULL
           OR frais_port < 0
           OR frais_port = 'NaN'::NUMERIC
    ) AS frais_port_invalides,

    COUNT(*) FILTER (
        WHERE order_item_id IS NULL
           OR order_item_id <= 0
    ) AS numeros_articles_invalides,

    COUNT(*) FILTER (
        WHERE note_client NOT BETWEEN 1 AND 5
    ) AS notes_invalides

FROM dw.fact_ventes;


-- Coherence des informations entre commandes et ventes

SELECT
    COUNT(*) FILTER (
        WHERE f.date_achat_sk IS DISTINCT FROM c.date_achat_sk
           OR f.date_livraison_sk IS DISTINCT FROM c.date_livraison_sk
           OR f.date_estimee_sk IS DISTINCT FROM c.date_estimee_sk
    ) AS dates_non_conformes,

    COUNT(*) FILTER (
        WHERE f.client_sk IS DISTINCT FROM c.client_sk
    ) AS clients_non_conformes,

    COUNT(*) FILTER (
        WHERE f.geo_client_sk IS DISTINCT FROM c.geo_client_sk
    ) AS geographies_clients_non_conformes,

    COUNT(*) FILTER (
        WHERE f.statut_sk IS DISTINCT FROM c.statut_sk
    ) AS statuts_non_conformes,

    COUNT(*) FILTER (
        WHERE f.delai_jours IS DISTINCT FROM c.delai_jours
    ) AS delais_non_conformes,

    COUNT(*) FILTER (
        WHERE f.retard_jours IS DISTINCT FROM c.retard_jours
    ) AS retards_non_conformes,

    COUNT(*) FILTER (
        WHERE f.note_client IS DISTINCT FROM c.note_client
    ) AS notes_non_conformes

FROM dw.fact_ventes f
INNER JOIN dw.commandes c
    ON f.order_id = c.order_id;


-- Verification des produits, vendeurs et localisations

SELECT
    COUNT(*) FILTER (
        WHERE p.product_id IS DISTINCT FROM i.product_id
    ) AS produits_non_conformes,

    COUNT(*) FILTER (
        WHERE v.seller_id IS DISTINCT FROM i.seller_id
    ) AS vendeurs_non_conformes,

    COUNT(*) FILTER (
        WHERE g.ville IS DISTINCT FROM s.seller_city
           OR g.etat IS DISTINCT FROM s.seller_state
    ) AS geographies_vendeurs_non_conformes

FROM dw.fact_ventes f
INNER JOIN staging.order_items i
    ON f.order_id = i.order_id
   AND f.order_item_id = i.order_item_id
INNER JOIN staging.sellers s
    ON i.seller_id = s.seller_id
LEFT JOIN dw.dim_produit p
    ON f.produit_sk = p.produit_sk
LEFT JOIN dw.dim_vendeur v
    ON f.vendeur_sk = v.vendeur_sk
LEFT JOIN dw.dim_geographie g
    ON f.geo_vendeur_sk = g.geo_sk;


-- ============================================================
-- 12. Verification des paiements
-- ============================================================

-- Verification des valeurs des paiements

SELECT
    COUNT(*) FILTER (
        WHERE payment_value IS NULL
           OR payment_value < 0
           OR payment_value = 'NaN'::NUMERIC
    ) AS montants_invalides,

    COUNT(*) FILTER (
        WHERE payment_installments IS NULL
           OR payment_installments < 0
    ) AS echeances_invalides,

    COUNT(*) FILTER (
        WHERE payment_sequential IS NULL
           OR payment_sequential <= 0
    ) AS numeros_paiements_invalides,

    COUNT(*) FILTER (
        WHERE NULLIF(TRIM(payment_type), '') IS NULL
    ) AS types_paiements_invalides

FROM dw.paiements_commande;


-- Comparaison des paiements staging et DW

SELECT
    COUNT(*) FILTER (
        WHERE s.order_id IS NOT NULL
          AND p.order_id IS NULL
    ) AS paiements_absents_dw,

    COUNT(*) FILTER (
        WHERE s.order_id IS NULL
          AND p.order_id IS NOT NULL
    ) AS paiements_supplementaires_dw,

    COUNT(*) FILTER (
        WHERE s.order_id IS NOT NULL
          AND p.order_id IS NOT NULL
          AND s.payment_type IS DISTINCT FROM p.payment_type
    ) AS types_non_conformes,

    COUNT(*) FILTER (
        WHERE s.order_id IS NOT NULL
          AND p.order_id IS NOT NULL
          AND s.payment_installments
              IS DISTINCT FROM p.payment_installments
    ) AS echeances_non_conformes,

    COUNT(*) FILTER (
        WHERE s.order_id IS NOT NULL
          AND p.order_id IS NOT NULL
          AND s.payment_value IS DISTINCT FROM p.payment_value
    ) AS montants_non_conformes

FROM staging.order_payments s
FULL OUTER JOIN dw.paiements_commande p
    ON s.order_id = p.order_id
   AND s.payment_sequential = p.payment_sequential;


-- ============================================================
-- 13. Verification globale des montants financiers
-- ============================================================

-- Comparaison SRC / STAGING / DW
-- Les valeurs sources sont converties en NUMERIC(12,2).

WITH montants AS (
    SELECT
        'Chiffre affaires' AS indicateur,
        (SELECT SUM(TRIM(price)::NUMERIC(12,2))
         FROM src.order_items) AS montant_source,
        (SELECT SUM(price)
         FROM staging.order_items) AS montant_staging,
        (SELECT SUM(prix_article)
         FROM dw.fact_ventes) AS montant_dw

    UNION ALL

    SELECT
        'Frais de port',
        (SELECT SUM(TRIM(freight_value)::NUMERIC(12,2))
         FROM src.order_items),
        (SELECT SUM(freight_value)
         FROM staging.order_items),
        (SELECT SUM(frais_port)
         FROM dw.fact_ventes)

    UNION ALL

    SELECT
        'Paiements',
        (SELECT SUM(TRIM(payment_value)::NUMERIC(12,2))
         FROM src.order_payments),
        (SELECT SUM(payment_value)
         FROM staging.order_payments),
        (SELECT SUM(payment_value)
         FROM dw.paiements_commande)
)
SELECT
    indicateur,
    montant_source,
    montant_staging,
    montant_dw,
    montant_source - montant_staging AS ecart_src_staging,
    montant_staging - montant_dw AS ecart_staging_dw,
    montant_source - montant_dw AS ecart_src_dw,
    CASE
        WHEN montant_source = montant_staging
         AND montant_staging = montant_dw
        THEN 'OK'
        ELSE 'A VERIFIER'
    END AS resultat
FROM montants;


-- ============================================================
-- 14. Verification des ecarts entre ventes et paiements
-- ============================================================

-- Agregation separee des articles et des paiements
-- afin d'eviter les doubles comptages.

WITH total_articles AS (
    SELECT
        order_id,
        SUM(prix_article + frais_port) AS montant_attendu
    FROM dw.fact_ventes
    GROUP BY order_id
),
total_paiements AS (
    SELECT
        order_id,
        SUM(payment_value) AS montant_paye
    FROM dw.paiements_commande
    GROUP BY order_id
)
SELECT
    COUNT(*) AS commandes_comparees,

    COUNT(*) FILTER (
        WHERE ABS(p.montant_paye - a.montant_attendu) > 0.01
    ) AS commandes_avec_ecart,

    SUM(
        ABS(p.montant_paye - a.montant_attendu)
    ) AS somme_tous_ecarts,

    SUM(
        ABS(p.montant_paye - a.montant_attendu)
    ) FILTER (
        WHERE ABS(p.montant_paye - a.montant_attendu) > 0.01
    ) AS somme_ecarts_significatifs

FROM total_articles a
INNER JOIN total_paiements p
    ON a.order_id = p.order_id;


-- ============================================================
-- 15. Bilan final de verification de l'ETL
-- ============================================================

WITH bilan AS (
    SELECT 'Nombre de dates' AS controle,
           COUNT(*)::NUMERIC AS obtenu,
           800::NUMERIC AS attendu
    FROM dw.dim_date

    UNION ALL

    SELECT 'Nombre de clients', COUNT(*), 99441
    FROM dw.dim_client

    UNION ALL

    SELECT 'Nombre de produits', COUNT(*), 32951
    FROM dw.dim_produit

    UNION ALL

    SELECT 'Nombre de vendeurs', COUNT(*), 3095
    FROM dw.dim_vendeur

    UNION ALL

    SELECT 'Nombre de localisations', COUNT(*), 4415
    FROM dw.dim_geographie

    UNION ALL

    SELECT 'Nombre de statuts', COUNT(*), 8
    FROM dw.dim_statut_commande

    UNION ALL

    SELECT 'Nombre de commandes', COUNT(*), 99441
    FROM dw.commandes

    UNION ALL

    SELECT 'Nombre articles', COUNT(*), 112650
    FROM dw.fact_ventes

    UNION ALL

    SELECT 'Nombre de paiements', COUNT(*), 103886
    FROM dw.paiements_commande

    UNION ALL

    SELECT 'Nombre de rejets', COUNT(*), 0
    FROM staging.rejets

    UNION ALL

    SELECT 'Nombre avis retenus', COUNT(*), 98673
    FROM staging.order_reviews

    UNION ALL

    SELECT 'Nombre de cles etrangeres', COUNT(*), 18
    FROM pg_constraint
    WHERE contype = 'f'
      AND connamespace = 'dw'::regnamespace

    UNION ALL

    SELECT 'Contraintes FK non validees', COUNT(*), 0
    FROM pg_constraint
    WHERE contype = 'f'
      AND connamespace = 'dw'::regnamespace
      AND convalidated = FALSE

    UNION ALL

    SELECT 'Chiffre affaires', SUM(prix_article), 13591643.70
    FROM dw.fact_ventes

    UNION ALL

    SELECT 'Total frais de port', SUM(frais_port), 2251909.54
    FROM dw.fact_ventes

    UNION ALL

    SELECT 'Total paiements', SUM(payment_value), 16008872.12
    FROM dw.paiements_commande

    UNION ALL

    SELECT 'Commandes sans articles', COUNT(*), 775
    FROM dw.commandes c
    WHERE NOT EXISTS (
        SELECT 1
        FROM dw.fact_ventes f
        WHERE f.order_id = c.order_id
    )

    UNION ALL

    SELECT 'Delais disponibles', COUNT(delai_jours), 95097
    FROM dw.commandes

    UNION ALL

    SELECT 'Commandes en retard', COUNT(*), 6510
    FROM dw.commandes
    WHERE retard_jours > 0

    UNION ALL

    SELECT 'Commandes avec note', COUNT(note_client), 98673
    FROM dw.commandes
)
SELECT
    controle,
    obtenu,
    attendu,
    obtenu - attendu AS ecart,
    CASE
        WHEN obtenu = attendu THEN 'OK'
        ELSE 'A VERIFIER'
    END AS resultat
FROM bilan;


-- ============================================================
-- FIN DU SCRIPT DE VERIFICATION ETL
-- ============================================================
