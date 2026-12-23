import os
from getpass import getpass
from pathlib import Path

import joblib
import pandas as pd
from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL

DOSSIER = Path(__file__).resolve().parent

VARIABLES = [
    "delai_jours", "retard_jours", "delai_estime_jours", "frais_port_total",
    "prix_total", "nb_articles", "nb_vendeurs", "nb_echeances", "vendeur_autre_etat",
    "categorie", "type_paiement_principal", "etat_client",
]

url = URL.create(
    drivername="postgresql+psycopg2",
    username=os.getenv("PGUSER", "postgres"),
    password=os.getenv("PGPASSWORD") or getpass("PostgreSQL password: "),
    host=os.getenv("PGHOST", "localhost"),
    port=int(os.getenv("PGPORT", "5432")),
    database=os.getenv("PGDATABASE", "olist_bi"),
)
engine = create_engine(url)

modele = joblib.load(DOSSIER / "modele_mecontentement.joblib")
requete = (DOSSIER / "extraction_ml.sql").read_text(encoding="utf-8")

df = pd.read_sql(text(requete), engine)
if df.empty:
    raise SystemExit("Aucune commande à scorer : le DW est vide.")

scores = pd.DataFrame({
    "order_id": df["order_id"],
    "probabilite": modele.predict_proba(df[VARIABLES])[:, 1].round(4),
    "classe_predite": modele.predict(df[VARIABLES]).astype(int),
})

scores.to_sql("score_mecontentement", engine, schema="dw",
              if_exists="append", index=False, method="multi", chunksize=5000)

print(f"{len(scores)} scores insérés dans dw.score_mecontentement")