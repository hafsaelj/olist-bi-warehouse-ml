-- ==========================================
-- ETL : Projet BI Olist
-- ==========================================
BEGIN;
-- 1. Creation des tables de staging

-- 1.1. Clients

CREATE TABLE IF NOT EXISTS staging.customers (
    customer_id VARCHAR(32) PRIMARY KEY,
    customer_unique_id VARCHAR(32) NOT NULL,
    customer_city VARCHAR(100) NOT NULL,
    customer_state CHAR(2) NOT NULL
);
-- 1.2. Vendeurs

CREATE TABLE IF NOT EXISTS staging.sellers (
    seller_id VARCHAR(32) PRIMARY KEY,
    seller_city VARCHAR(100) NOT NULL,
    seller_state CHAR(2) NOT NULL
);
-- 1.3. Produits

CREATE TABLE IF NOT EXISTS staging.products (
    product_id VARCHAR(32) PRIMARY KEY,
    categorie_pt VARCHAR(100) NOT NULL,
    categorie_en VARCHAR(100) NOT NULL
);
-- 1.4. Commandes

CREATE TABLE IF NOT EXISTS staging.orders (
    order_id VARCHAR(32) PRIMARY KEY,
    customer_id VARCHAR(32) NOT NULL,
    order_status VARCHAR(30) NOT NULL,
    order_purchase_timestamp TIMESTAMP NOT NULL,
    order_approved_at TIMESTAMP,
    order_delivered_carrier_date TIMESTAMP,
    order_delivered_customer_date TIMESTAMP,
    order_estimated_delivery_date TIMESTAMP,
    delai_jours INTEGER,
    retard_jours INTEGER
);
-- 1.5. Articles commandes

CREATE TABLE IF NOT EXISTS staging.order_items (
    order_id VARCHAR(32) NOT NULL,
    order_item_id INTEGER NOT NULL,
    product_id VARCHAR(32) NOT NULL,
    seller_id VARCHAR(32) NOT NULL,
    price NUMERIC(12,2) NOT NULL,
    freight_value NUMERIC(12,2) NOT NULL,

    PRIMARY KEY (order_id, order_item_id),

    CHECK (order_item_id > 0),
    CHECK (price >= 0),
    CHECK (freight_value >= 0)
);
-- 1.6. Paiements

CREATE TABLE IF NOT EXISTS staging.order_payments (
    order_id VARCHAR(32) NOT NULL,
    payment_sequential INTEGER NOT NULL,
    payment_type VARCHAR(30) NOT NULL,
    payment_installments INTEGER NOT NULL,
    payment_value NUMERIC(12,2) NOT NULL,

    PRIMARY KEY (order_id, payment_sequential),

    CHECK (payment_sequential > 0),
    CHECK (payment_installments >= 0),
    CHECK (payment_value >= 0)
);
-- 1.7. Avis clients

CREATE TABLE IF NOT EXISTS staging.order_reviews (
    order_id VARCHAR(32) PRIMARY KEY,
    review_id VARCHAR(32) NOT NULL,
    review_score SMALLINT NOT NULL,
    review_answer_timestamp TIMESTAMP,

    CHECK (review_score BETWEEN 1 AND 5)
);
-- 1.8. Table des rejets

CREATE TABLE IF NOT EXISTS staging.rejets (
    rejet_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    table_source VARCHAR(100) NOT NULL,
    identifiant_ligne TEXT,
    motif_rejet TEXT NOT NULL,
    donnees_brutes JSONB NOT NULL,
    date_rejet TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);
-- ==========================================
-- 2. Nettoyage et chargement du staging
-- ==========================================

-- Vider les tables de staging avant chargement

TRUNCATE TABLE
    staging.customers,
    staging.sellers,
    staging.products,
    staging.orders,
    staging.order_items,
    staging.order_payments,
    staging.order_reviews,
    staging.rejets
RESTART IDENTITY;
-- 2.1. Nettoyage et chargement des clients

-- Enregistrement des clients invalides

INSERT INTO staging.rejets (
    table_source,
    identifiant_ligne,
    motif_rejet,
    donnees_brutes
)
SELECT
    'src.customers',
    c.customer_id,
    'Identifiant ou information geographique invalide',
    TO_JSONB(c)
FROM src.customers c
WHERE NULLIF(TRIM(customer_id), '') IS NULL
   OR NULLIF(TRIM(customer_unique_id), '') IS NULL
   OR NULLIF(TRIM(customer_city), '') IS NULL
   OR NULLIF(TRIM(customer_state), '') IS NULL
   OR LENGTH(TRIM(customer_id)) > 32
   OR LENGTH(TRIM(customer_unique_id)) > 32
   OR LENGTH(TRIM(customer_city)) > 100
   OR LENGTH(TRIM(customer_state)) <> 2
OR UPPER(TRIM(customer_state)) NOT IN (
    'AC', 'AL', 'AP', 'AM', 'BA', 'CE', 'DF',
    'ES', 'GO', 'MA', 'MT', 'MS', 'MG', 'PA',
    'PB', 'PR', 'PE', 'PI', 'RJ', 'RN', 'RS',
    'RO', 'RR', 'SC', 'SP', 'SE', 'TO'
);
-- Chargement des clients valides

INSERT INTO staging.customers (
    customer_id,
    customer_unique_id,
    customer_city,
    customer_state
)
SELECT
    TRIM(customer_id),
    TRIM(customer_unique_id),
    LOWER(TRIM(customer_city)),
    UPPER(TRIM(customer_state))
FROM src.customers
WHERE NULLIF(TRIM(customer_id), '') IS NOT NULL
  AND NULLIF(TRIM(customer_unique_id), '') IS NOT NULL
  AND NULLIF(TRIM(customer_city), '') IS NOT NULL
  AND NULLIF(TRIM(customer_state), '') IS NOT NULL
  AND LENGTH(TRIM(customer_id)) <= 32
  AND LENGTH(TRIM(customer_unique_id)) <= 32
  AND LENGTH(TRIM(customer_city)) <= 100
  AND LENGTH(TRIM(customer_state)) = 2
  AND UPPER(TRIM(customer_state)) IN (
      'AC', 'AL', 'AP', 'AM', 'BA', 'CE', 'DF',
      'ES', 'GO', 'MA', 'MT', 'MS', 'MG', 'PA',
      'PB', 'PR', 'PE', 'PI', 'RJ', 'RN', 'RS',
      'RO', 'RR', 'SC', 'SP', 'SE', 'TO'
  );
  -- 2.2. Nettoyage et chargement des vendeurs

-- Enregistrement des vendeurs invalides

INSERT INTO staging.rejets (
    table_source,
    identifiant_ligne,
    motif_rejet,
    donnees_brutes
)
SELECT
    'src.sellers',
    s.seller_id,
    'Identifiant ou information geographique invalide',
    TO_JSONB(s)
FROM src.sellers s
WHERE NULLIF(TRIM(seller_id), '') IS NULL
   OR NULLIF(TRIM(seller_city), '') IS NULL
   OR NULLIF(TRIM(seller_state), '') IS NULL
   OR LENGTH(TRIM(seller_id)) > 32
   OR LENGTH(TRIM(seller_city)) > 100
   OR LENGTH(TRIM(seller_state)) <> 2
   OR UPPER(TRIM(seller_state)) NOT IN (
       'AC', 'AL', 'AP', 'AM', 'BA', 'CE', 'DF',
       'ES', 'GO', 'MA', 'MT', 'MS', 'MG', 'PA',
       'PB', 'PR', 'PE', 'PI', 'RJ', 'RN', 'RS',
       'RO', 'RR', 'SC', 'SP', 'SE', 'TO'
   );
  -- Chargement des vendeurs valides

INSERT INTO staging.sellers (
    seller_id,
    seller_city,
    seller_state
)
SELECT
    TRIM(seller_id),
    LOWER(TRIM(seller_city)),
    UPPER(TRIM(seller_state))
FROM src.sellers
WHERE NULLIF(TRIM(seller_id), '') IS NOT NULL
  AND NULLIF(TRIM(seller_city), '') IS NOT NULL
  AND NULLIF(TRIM(seller_state), '') IS NOT NULL
  AND LENGTH(TRIM(seller_id)) <= 32
  AND LENGTH(TRIM(seller_city)) <= 100
  AND LENGTH(TRIM(seller_state)) = 2
  AND UPPER(TRIM(seller_state)) IN (
      'AC', 'AL', 'AP', 'AM', 'BA', 'CE', 'DF',
      'ES', 'GO', 'MA', 'MT', 'MS', 'MG', 'PA',
      'PB', 'PR', 'PE', 'PI', 'RJ', 'RN', 'RS',
      'RO', 'RR', 'SC', 'SP', 'SE', 'TO'
  ); 
  -- 2.3. Nettoyage et chargement des produits

-- Enregistrement des produits invalides

INSERT INTO staging.rejets (
    table_source,
    identifiant_ligne,
    motif_rejet,
    donnees_brutes
)
SELECT
    'src.products',
    p.product_id,
    'Identifiant produit invalide',
    TO_JSONB(p)
FROM src.products p
WHERE NULLIF(TRIM(product_id), '') IS NULL
   OR LENGTH(TRIM(product_id)) > 32;

-- Chargement des produits valides

INSERT INTO staging.products (
    product_id,
    categorie_pt,
    categorie_en
)
SELECT
    TRIM(p.product_id),

    COALESCE(
        NULLIF(TRIM(p.product_category_name), ''),
        'Unknown'
    ),

    COALESCE(
        NULLIF(TRIM(t.product_category_name_english), ''),

        CASE TRIM(p.product_category_name)
            WHEN 'pc_gamer'
                THEN 'gaming_pc'

            WHEN 'portateis_cozinha_e_preparadores_de_alimentos'
                THEN 'portable_kitchen_appliances_and_food_preparation'

            ELSE NULL
        END,

        NULLIF(TRIM(p.product_category_name), ''),
        'Unknown'
    )

FROM src.products p

LEFT JOIN src.category_translation t
    ON TRIM(p.product_category_name) =
       TRIM(t.product_category_name)

WHERE NULLIF(TRIM(p.product_id), '') IS NOT NULL
  AND LENGTH(TRIM(p.product_id)) <= 32;
  -- 2.4. Nettoyage et chargement des commandes

-- Enregistrement des commandes invalides

INSERT INTO staging.rejets (
    table_source,
    identifiant_ligne,
    motif_rejet,
    donnees_brutes
)
SELECT
    'src.orders',
    o.order_id,
    'Information obligatoire ou reference client invalide',
    TO_JSONB(o)
FROM src.orders o
LEFT JOIN staging.customers c
    ON TRIM(o.customer_id) = c.customer_id
WHERE NULLIF(TRIM(o.order_id), '') IS NULL
   OR NULLIF(TRIM(o.customer_id), '') IS NULL
   OR NULLIF(TRIM(o.order_status), '') IS NULL
   OR NULLIF(TRIM(o.order_purchase_timestamp), '') IS NULL
   OR LENGTH(TRIM(o.order_id)) > 32
   OR LENGTH(TRIM(o.customer_id)) > 32
   OR LENGTH(TRIM(o.order_status)) > 30
   OR NOT pg_input_is_valid(
       NULLIF(TRIM(o.order_purchase_timestamp), ''),
       'timestamp'
   )
   OR c.customer_id IS NULL;
   -- Preparation des commandes valides et conversion des dates

WITH commandes_converties AS (
    SELECT
        TRIM(o.order_id) AS order_id,
        TRIM(o.customer_id) AS customer_id,
        LOWER(TRIM(o.order_status)) AS order_status,

        NULLIF(TRIM(o.order_purchase_timestamp), '')::TIMESTAMP
            AS order_purchase_timestamp,

        NULLIF(TRIM(o.order_approved_at), '')::TIMESTAMP
            AS order_approved_at,

        NULLIF(TRIM(o.order_delivered_carrier_date), '')::TIMESTAMP
            AS order_delivered_carrier_date,

        NULLIF(TRIM(o.order_delivered_customer_date), '')::TIMESTAMP
            AS order_delivered_customer_date,

        NULLIF(TRIM(o.order_estimated_delivery_date), '')::TIMESTAMP
            AS order_estimated_delivery_date

    FROM src.orders o

    INNER JOIN staging.customers c
        ON TRIM(o.customer_id) = c.customer_id

    WHERE NULLIF(TRIM(o.order_id), '') IS NOT NULL
      AND NULLIF(TRIM(o.order_status), '') IS NOT NULL
      AND NULLIF(TRIM(o.order_purchase_timestamp), '') IS NOT NULL
      AND LENGTH(TRIM(o.order_id)) <= 32
      AND LENGTH(TRIM(o.customer_id)) <= 32
      AND LENGTH(TRIM(o.order_status)) <= 30
      AND pg_input_is_valid(
          NULLIF(TRIM(o.order_purchase_timestamp), ''),
          'timestamp'
      )
)
,
commandes_controlees AS (
    SELECT
        *,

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

    FROM commandes_converties
)
-- Calcul des mesures et chargement des commandes valides

INSERT INTO staging.orders (
    order_id,
    customer_id,
    order_status,
    order_purchase_timestamp,
    order_approved_at,
    order_delivered_carrier_date,
    order_delivered_customer_date,
    order_estimated_delivery_date,
    delai_jours,
    retard_jours
)
SELECT
    order_id,
    customer_id,
    order_status,
    order_purchase_timestamp,
    order_approved_at,
    order_delivered_carrier_date,
    order_delivered_customer_date,
    order_estimated_delivery_date,

    livraison_valide::DATE
        - order_purchase_timestamp::DATE AS delai_jours,

    livraison_valide::DATE
        - estimation_valide::DATE AS retard_jours

FROM commandes_controlees;
-- 2.5. Nettoyage et chargement des articles commandes

-- Enregistrement des articles invalides

INSERT INTO staging.rejets (
    table_source,
    identifiant_ligne,
    motif_rejet,
    donnees_brutes
)
SELECT
    'src.order_items',
    CONCAT(i.order_id, '-', i.order_item_id),
    'Information obligatoire, reference ou valeur numerique invalide',
    TO_JSONB(i)

FROM src.order_items i

LEFT JOIN staging.orders o
    ON TRIM(i.order_id) = o.order_id

LEFT JOIN staging.products p
    ON TRIM(i.product_id) = p.product_id

LEFT JOIN staging.sellers s
    ON TRIM(i.seller_id) = s.seller_id

WHERE NULLIF(TRIM(i.order_id), '') IS NULL
   OR NULLIF(TRIM(i.order_item_id), '') IS NULL
   OR NULLIF(TRIM(i.product_id), '') IS NULL
   OR NULLIF(TRIM(i.seller_id), '') IS NULL
   OR NULLIF(TRIM(i.price), '') IS NULL
   OR NULLIF(TRIM(i.freight_value), '') IS NULL

   OR o.order_id IS NULL
   OR p.product_id IS NULL
   OR s.seller_id IS NULL

   OR CASE
       WHEN pg_input_is_valid(TRIM(i.order_item_id), 'integer')
       THEN TRIM(i.order_item_id)::INTEGER <= 0
       ELSE TRUE
   END

   OR CASE
       WHEN pg_input_is_valid(TRIM(i.price), 'numeric(12,2)')
       THEN TRIM(i.price)::NUMERIC < 0
            OR TRIM(i.price)::NUMERIC = 'NaN'::NUMERIC
       ELSE TRUE
   END

   OR CASE
       WHEN pg_input_is_valid(TRIM(i.freight_value), 'numeric(12,2)')
       THEN TRIM(i.freight_value)::NUMERIC < 0
            OR TRIM(i.freight_value)::NUMERIC = 'NaN'::NUMERIC
       ELSE TRUE
   END;
-- Chargement des articles commandes valides


INSERT INTO staging.order_items (
    order_id,
    order_item_id,
    product_id,
    seller_id,
    price,
    freight_value
)
SELECT
    TRIM(i.order_id),
    TRIM(i.order_item_id)::INTEGER,
    TRIM(i.product_id),
    TRIM(i.seller_id),
    TRIM(i.price)::NUMERIC(12,2),
    TRIM(i.freight_value)::NUMERIC(12,2)

FROM src.order_items i

INNER JOIN staging.orders o
    ON TRIM(i.order_id) = o.order_id

INNER JOIN staging.products p
    ON TRIM(i.product_id) = p.product_id

INNER JOIN staging.sellers s
    ON TRIM(i.seller_id) = s.seller_id

WHERE NOT EXISTS (
    SELECT 1
    FROM staging.rejets r
    WHERE r.table_source = 'src.order_items'
      AND r.donnees_brutes = TO_JSONB(i)
);
-- 2.6. Nettoyage et chargement des paiements

-- Enregistrement des paiements invalides

INSERT INTO staging.rejets (
    table_source,
    identifiant_ligne,
    motif_rejet,
    donnees_brutes
)
SELECT
    'src.order_payments',
    CONCAT(p.order_id, '-', p.payment_sequential),
    'Information obligatoire, reference ou valeur numerique invalide',
    TO_JSONB(p)

FROM src.order_payments p

LEFT JOIN staging.orders o
    ON TRIM(p.order_id) = o.order_id

WHERE NULLIF(TRIM(p.order_id), '') IS NULL
   OR NULLIF(TRIM(p.payment_sequential), '') IS NULL
   OR NULLIF(TRIM(p.payment_type), '') IS NULL
   OR NULLIF(TRIM(p.payment_installments), '') IS NULL
   OR NULLIF(TRIM(p.payment_value), '') IS NULL

   OR LENGTH(TRIM(p.order_id)) > 32
   OR LENGTH(TRIM(p.payment_type)) > 30

   OR o.order_id IS NULL

   OR CASE
       WHEN pg_input_is_valid(TRIM(p.payment_value), 'numeric(12,2)')
       THEN TRIM(p.payment_value)::NUMERIC < 0
            OR TRIM(p.payment_value)::NUMERIC = 'NaN'::NUMERIC
       ELSE TRUE
   END

   OR CASE
       WHEN pg_input_is_valid(TRIM(p.payment_installments), 'integer')
       THEN TRIM(p.payment_installments)::INTEGER < 0
       ELSE TRUE
   END

   OR CASE
       WHEN pg_input_is_valid(TRIM(p.payment_sequential), 'integer')
       THEN TRIM(p.payment_sequential)::INTEGER <= 0
       ELSE TRUE
   END;
   -- Chargement des paiements valides

INSERT INTO staging.order_payments (
    order_id,
    payment_sequential,
    payment_type,
    payment_installments,
    payment_value
)
SELECT
    TRIM(p.order_id),
    TRIM(p.payment_sequential)::INTEGER,
    LOWER(TRIM(p.payment_type)),
    TRIM(p.payment_installments)::INTEGER,
    TRIM(p.payment_value)::NUMERIC(12,2)

FROM src.order_payments p

INNER JOIN staging.orders o
    ON TRIM(p.order_id) = o.order_id

WHERE NOT EXISTS (
    SELECT 1
    FROM staging.rejets r
    WHERE r.table_source = 'src.order_payments'
      AND r.donnees_brutes = TO_JSONB(p)
);
-- 2.7. Nettoyage et chargement des avis clients

-- Enregistrement des avis invalides
INSERT INTO staging.rejets (
    table_source,
    identifiant_ligne,
    motif_rejet,
    donnees_brutes
)
SELECT
    'src.order_reviews',
    CONCAT(r.order_id, '-', r.review_id),
    'Identifiant, reference, note ou date de reponse invalide',
    TO_JSONB(r)
FROM src.order_reviews r
LEFT JOIN staging.orders o
    ON TRIM(r.order_id) = o.order_id
WHERE NULLIF(TRIM(r.review_id), '') IS NULL
   OR NULLIF(TRIM(r.order_id), '') IS NULL
   OR NULLIF(TRIM(r.review_score), '') IS NULL
   OR LENGTH(TRIM(r.review_id)) > 32
   OR LENGTH(TRIM(r.order_id)) > 32
   OR o.order_id IS NULL
   OR CASE
        WHEN pg_input_is_valid(TRIM(r.review_score), 'integer')
        THEN TRIM(r.review_score)::INTEGER NOT BETWEEN 1 AND 5
        ELSE TRUE
      END
   OR (
        NULLIF(TRIM(r.review_answer_timestamp), '') IS NOT NULL
        AND NOT pg_input_is_valid(
            TRIM(r.review_answer_timestamp),
            'timestamp'
        )
      );
      -- Selection et chargement du dernier avis valide par commande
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
)
INSERT INTO staging.order_reviews (
    order_id,
    review_id,
    review_score,
    review_answer_timestamp
)
SELECT
    order_id,
    review_id,
    review_score,
    review_answer_timestamp
FROM avis_classes
WHERE rang = 1;
-- ==========================================
-- 3. Chargement du Data Warehouse
-- ==========================================

-- 3.1. Chargement de la dimension date

WITH dates_commandes AS (
    SELECT order_purchase_timestamp::DATE AS date_complete
    FROM staging.orders

    UNION ALL

    SELECT order_delivered_customer_date::DATE
    FROM staging.orders

    UNION ALL

    SELECT order_estimated_delivery_date::DATE
    FROM staging.orders
),
bornes AS (
    SELECT
        MIN(date_complete) AS date_minimale,
        MAX(date_complete) AS date_maximale
    FROM dates_commandes
),
calendrier AS (
    SELECT generate_series(
        date_minimale,
        date_maximale,
        INTERVAL '1 day'
    )::DATE AS date_complete
    FROM bornes
)
INSERT INTO dw.dim_date (
    date_sk,
    date_complete,
    jour,
    mois,
    trimestre,
    annee
)
SELECT
    TO_CHAR(date_complete, 'YYYYMMDD')::INTEGER,
    date_complete,
    EXTRACT(DAY FROM date_complete)::SMALLINT,
    EXTRACT(MONTH FROM date_complete)::SMALLINT,
    EXTRACT(QUARTER FROM date_complete)::SMALLINT,
    EXTRACT(YEAR FROM date_complete)::SMALLINT
FROM calendrier
ORDER BY date_complete
ON CONFLICT (date_sk) DO NOTHING;

-- 3.2. Chargement de la dimension client

INSERT INTO dw.dim_client (
    customer_id,
    customer_unique_id
)
SELECT
    customer_id,
    customer_unique_id
FROM staging.customers
ORDER BY customer_id
ON CONFLICT (customer_id) DO NOTHING;
-- 3.3. Chargement de la dimension produit

INSERT INTO dw.dim_produit (
    product_id,
    categorie_pt,
    categorie_en
)
SELECT
    product_id,
    categorie_pt,
    categorie_en
FROM staging.products
ORDER BY product_id
ON CONFLICT (product_id) DO UPDATE
SET categorie_en = EXCLUDED.categorie_en
WHERE dw.dim_produit.categorie_en
      IS DISTINCT FROM EXCLUDED.categorie_en;
-- 3.4. Chargement de la dimension vendeur

INSERT INTO dw.dim_vendeur (
    seller_id
)
SELECT
    seller_id
FROM staging.sellers
ORDER BY seller_id
ON CONFLICT (seller_id) DO NOTHING;
-- 3.5. Chargement de la dimension geographie

WITH localisations AS (
    SELECT
        customer_city AS ville,
        customer_state AS etat
    FROM staging.customers

    UNION

    SELECT
        seller_city AS ville,
        seller_state AS etat
    FROM staging.sellers
)
INSERT INTO dw.dim_geographie (
    ville,
    etat,
    region
)
SELECT
    ville,
    etat,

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

        ELSE 'Unknown'
    END AS region

FROM localisations
ORDER BY ville, etat
ON CONFLICT (ville, etat) DO NOTHING;
-- 3.6. Chargement de la dimension statut de commande

INSERT INTO dw.dim_statut_commande (
    order_status
)
SELECT DISTINCT
    order_status
FROM staging.orders
ORDER BY order_status
ON CONFLICT (order_status) DO NOTHING;
-- 4. Chargement de la table commandes

INSERT INTO dw.commandes (
    order_id,
    date_achat_sk,
    date_livraison_sk,
    date_estimee_sk,
    client_sk,
    geo_client_sk,
    statut_sk,
    delai_jours,
    retard_jours,
    note_client
)
SELECT
    o.order_id,
    da.date_sk,
    dl.date_sk,
    de.date_sk,
    dc.client_sk,
    dg.geo_sk,
    ds.statut_sk,
    o.delai_jours,
    o.retard_jours,
    r.review_score

FROM staging.orders o

INNER JOIN dw.dim_date da
    ON o.order_purchase_timestamp::DATE = da.date_complete

LEFT JOIN dw.dim_date dl
    ON o.order_delivered_customer_date::DATE = dl.date_complete

LEFT JOIN dw.dim_date de
    ON o.order_estimated_delivery_date::DATE = de.date_complete

INNER JOIN staging.customers c
    ON o.customer_id = c.customer_id

INNER JOIN dw.dim_client dc
    ON o.customer_id = dc.customer_id

INNER JOIN dw.dim_geographie dg
    ON c.customer_city = dg.ville
   AND c.customer_state = dg.etat

INNER JOIN dw.dim_statut_commande ds
    ON o.order_status = ds.order_status

LEFT JOIN staging.order_reviews r
    ON o.order_id = r.order_id

ON CONFLICT (order_id) DO NOTHING;
-- 5. Chargement de la table de faits des ventes

INSERT INTO dw.fact_ventes (
    order_id,
    order_item_id,
    date_achat_sk,
    date_livraison_sk,
    date_estimee_sk,
    client_sk,
    vendeur_sk,
    produit_sk,
    geo_client_sk,
    geo_vendeur_sk,
    statut_sk,
    prix_article,
    frais_port,
    delai_jours,
    retard_jours,
    note_client
)
SELECT
    i.order_id,
    i.order_item_id,
    c.date_achat_sk,
    c.date_livraison_sk,
    c.date_estimee_sk,
    c.client_sk,
    v.vendeur_sk,
    p.produit_sk,
    c.geo_client_sk,
    g.geo_sk,
    c.statut_sk,
    i.price,
    i.freight_value,
    c.delai_jours,
    c.retard_jours,
    c.note_client

FROM staging.order_items i

INNER JOIN dw.commandes c
    ON i.order_id = c.order_id

INNER JOIN dw.dim_produit p
    ON i.product_id = p.product_id

INNER JOIN dw.dim_vendeur v
    ON i.seller_id = v.seller_id

INNER JOIN staging.sellers s
    ON i.seller_id = s.seller_id

INNER JOIN dw.dim_geographie g
    ON s.seller_city = g.ville
   AND s.seller_state = g.etat

ON CONFLICT (order_id, order_item_id) DO NOTHING;
-- 6. Chargement de la table des paiements

INSERT INTO dw.paiements_commande (
    order_id,
    payment_sequential,
    payment_type,
    payment_installments,
    payment_value
)
SELECT
    p.order_id,
    p.payment_sequential,
    p.payment_type,
    p.payment_installments,
    p.payment_value

FROM staging.order_payments p

INNER JOIN dw.commandes c
    ON p.order_id = c.order_id

ON CONFLICT (order_id, payment_sequential) DO NOTHING;
COMMIT;