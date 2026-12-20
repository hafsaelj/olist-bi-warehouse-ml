-- Base de données cible : olist_bi

-- 1. Création des schémas

CREATE SCHEMA IF NOT EXISTS src;
CREATE SCHEMA IF NOT EXISTS staging;
CREATE SCHEMA IF NOT EXISTS dw;

-- 2. Création des tables sources (src)

CREATE TABLE IF NOT EXISTS src.customers (
    customer_id TEXT,
    customer_unique_id TEXT,
    customer_zip_code_prefix TEXT,
    customer_city TEXT,
    customer_state TEXT
);
CREATE TABLE IF NOT EXISTS src.geolocation (
    geolocation_zip_code_prefix TEXT,
    geolocation_lat TEXT,
    geolocation_lng TEXT,
    geolocation_city TEXT,
    geolocation_state TEXT
);
CREATE TABLE IF NOT EXISTS src.order_items (
    order_id TEXT,
    order_item_id TEXT,
    product_id TEXT,
    seller_id TEXT,
    shipping_limit_date TEXT,
    price TEXT,
    freight_value TEXT
);
CREATE TABLE IF NOT EXISTS src.order_payments (
    order_id TEXT,
    payment_sequential TEXT,
    payment_type TEXT,
    payment_installments TEXT,
    payment_value TEXT
);
CREATE TABLE IF NOT EXISTS src.order_reviews (
    review_id TEXT,
    order_id TEXT,
    review_score TEXT,
    review_comment_title TEXT,
    review_comment_message TEXT,
    review_creation_date TEXT,
    review_answer_timestamp TEXT
);
CREATE TABLE IF NOT EXISTS src.orders (
    order_id TEXT,
    customer_id TEXT,
    order_status TEXT,
    order_purchase_timestamp TEXT,
    order_approved_at TEXT,
    order_delivered_carrier_date TEXT,
    order_delivered_customer_date TEXT,
    order_estimated_delivery_date TEXT
);
CREATE TABLE IF NOT EXISTS src.products (
    product_id TEXT,
    product_category_name TEXT,
    product_name_lenght TEXT,
    product_description_lenght TEXT,
    product_photos_qty TEXT,
    product_weight_g TEXT,
    product_length_cm TEXT,
    product_height_cm TEXT,
    product_width_cm TEXT
);
CREATE TABLE IF NOT EXISTS src.sellers (
    seller_id TEXT,
    seller_zip_code_prefix TEXT,
    seller_city TEXT,
    seller_state TEXT
);
CREATE TABLE IF NOT EXISTS src.category_translation (
    product_category_name TEXT,
    product_category_name_english TEXT
);

-- 3. Création des tables de dimensions (dw)

CREATE TABLE IF NOT EXISTS dw.dim_date (
    date_sk INTEGER PRIMARY KEY,
    date_complete DATE NOT NULL UNIQUE,
    jour SMALLINT NOT NULL,
    mois SMALLINT NOT NULL,
    trimestre SMALLINT NOT NULL,
    annee SMALLINT NOT NULL,

    CHECK (jour BETWEEN 1 AND 31),
    CHECK (mois BETWEEN 1 AND 12),
    CHECK (trimestre BETWEEN 1 AND 4)
);
CREATE TABLE IF NOT EXISTS dw.dim_client (
    client_sk INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_id VARCHAR(32) NOT NULL UNIQUE,
    customer_unique_id VARCHAR(32) NOT NULL
);
CREATE TABLE IF NOT EXISTS dw.dim_produit (
    produit_sk INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_id VARCHAR(32) NOT NULL UNIQUE,
    categorie_pt VARCHAR(100),
    categorie_en VARCHAR(100)
);
CREATE TABLE IF NOT EXISTS dw.dim_vendeur (
    vendeur_sk INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    seller_id VARCHAR(32) NOT NULL UNIQUE
);
CREATE TABLE IF NOT EXISTS dw.dim_geographie (
    geo_sk INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ville VARCHAR(100) NOT NULL,
    etat CHAR(2) NOT NULL,
    region VARCHAR(30) NOT NULL,

    UNIQUE (ville, etat)
);
CREATE TABLE IF NOT EXISTS dw.dim_statut_commande (
    statut_sk INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    order_status VARCHAR(30) NOT NULL UNIQUE
);

-- 4. Création de la table complémentaire commandes

CREATE TABLE IF NOT EXISTS dw.commandes (
    order_id VARCHAR(32) PRIMARY KEY,

    date_achat_sk INTEGER NOT NULL,
    date_livraison_sk INTEGER,
    date_estimee_sk INTEGER,

    client_sk INTEGER NOT NULL,
    geo_client_sk INTEGER NOT NULL,
    statut_sk INTEGER NOT NULL,

    delai_jours INTEGER,
    retard_jours INTEGER,
    note_client SMALLINT,

    FOREIGN KEY (date_achat_sk)
        REFERENCES dw.dim_date(date_sk),

    FOREIGN KEY (date_livraison_sk)
        REFERENCES dw.dim_date(date_sk),

    FOREIGN KEY (date_estimee_sk)
        REFERENCES dw.dim_date(date_sk),

    FOREIGN KEY (client_sk)
        REFERENCES dw.dim_client(client_sk),

    FOREIGN KEY (geo_client_sk)
        REFERENCES dw.dim_geographie(geo_sk),

    FOREIGN KEY (statut_sk)
        REFERENCES dw.dim_statut_commande(statut_sk),

    CHECK (note_client BETWEEN 1 AND 5)
);

-- 5. Création de la table de faits principale fact_ventes

CREATE TABLE IF NOT EXISTS dw.fact_ventes (
    fact_vente_sk BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    order_id VARCHAR(32) NOT NULL,
    order_item_id INTEGER NOT NULL,

    date_achat_sk INTEGER NOT NULL,
    date_livraison_sk INTEGER,
    date_estimee_sk INTEGER,

    client_sk INTEGER NOT NULL,
    vendeur_sk INTEGER NOT NULL,
    produit_sk INTEGER NOT NULL,

    geo_client_sk INTEGER NOT NULL,
    geo_vendeur_sk INTEGER NOT NULL,
    statut_sk INTEGER NOT NULL,

    prix_article NUMERIC(12,2) NOT NULL,
    frais_port NUMERIC(12,2) NOT NULL,
    delai_jours INTEGER,
    retard_jours INTEGER,
    note_client SMALLINT,

    UNIQUE (order_id, order_item_id),

    FOREIGN KEY (order_id)
        REFERENCES dw.commandes(order_id),

    FOREIGN KEY (date_achat_sk)
        REFERENCES dw.dim_date(date_sk),

    FOREIGN KEY (date_livraison_sk)
        REFERENCES dw.dim_date(date_sk),

    FOREIGN KEY (date_estimee_sk)
        REFERENCES dw.dim_date(date_sk),

    FOREIGN KEY (client_sk)
        REFERENCES dw.dim_client(client_sk),

    FOREIGN KEY (vendeur_sk)
        REFERENCES dw.dim_vendeur(vendeur_sk),

    FOREIGN KEY (produit_sk)
        REFERENCES dw.dim_produit(produit_sk),

    FOREIGN KEY (geo_client_sk)
        REFERENCES dw.dim_geographie(geo_sk),

    FOREIGN KEY (geo_vendeur_sk)
        REFERENCES dw.dim_geographie(geo_sk),

    FOREIGN KEY (statut_sk)
        REFERENCES dw.dim_statut_commande(statut_sk),

    CHECK (order_item_id > 0),
    CHECK (prix_article >= 0),
    CHECK (frais_port >= 0),
    CHECK (note_client BETWEEN 1 AND 5)
);

-- 6. Création de la table complémentaire paiements_commande

CREATE TABLE IF NOT EXISTS dw.paiements_commande (
    order_id VARCHAR(32) NOT NULL,
    payment_sequential INTEGER NOT NULL,
    payment_type VARCHAR(30) NOT NULL,
    payment_installments INTEGER NOT NULL,
    payment_value NUMERIC(12,2) NOT NULL,

    PRIMARY KEY (order_id, payment_sequential),

    FOREIGN KEY (order_id)
        REFERENCES dw.commandes(order_id),

    CHECK (payment_sequential > 0),
    CHECK (payment_installments >= 0),
    CHECK (payment_value >= 0)
);

-- 7. Création de la table des scores prédictifs

CREATE TABLE IF NOT EXISTS dw.score_mecontentement (
    order_id VARCHAR(32) NOT NULL,
    date_calcul TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    probabilite NUMERIC(5,4) NOT NULL,
    classe_predite SMALLINT NOT NULL,

    PRIMARY KEY (order_id, date_calcul),

    FOREIGN KEY (order_id)
        REFERENCES dw.commandes(order_id),

    CHECK (probabilite BETWEEN 0 AND 1),
    CHECK (classe_predite IN (0, 1))
);