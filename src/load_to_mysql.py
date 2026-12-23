"""Create the MySQL database and load the processed CSV files into it.

Usage (from the project folder):
    python src/load_to_mysql.py

Steps:
  1. sql/01_schema.sql  - creates the database and the star-schema tables
  2. loads data/processed/*.csv into the tables (dimensions first, then facts)
  3. sql/03_views.sql   - creates the analysis views used by the notebooks and Power BI
"""
import sys
from pathlib import Path

import pandas as pd

sys.path.insert(0, str(Path(__file__).resolve().parent))
from db import ROOT, PROCESSED, get_engine, run_sql_file  # noqa: E402

TABLES = ["dim_commodity", "dim_country", "dim_date", "fact_imports"]


def main():
    n = run_sql_file(ROOT / "sql" / "01_schema.sql", database=False)
    print(f"Schema created ({n} statements)")

    eng = get_engine()
    for t in TABLES:
        df = pd.read_csv(PROCESSED / f"{t}.csv")
        df.to_sql(t, eng, if_exists="append", index=False, chunksize=5000)
        print(f"Loaded {t:<15} {len(df):>7,} rows")

    for t in ["fact_forecast", "model_metrics"]:   # created by notebooks/03_forecasting.ipynb
        f = PROCESSED / f"{t}.csv"
        if f.exists():
            df = pd.read_csv(f)
            df.to_sql(t, eng, if_exists="append", index=False, chunksize=5000)
            print(f"Loaded {t:<15} {len(df):>7,} rows")

    n = run_sql_file(ROOT / "sql" / "03_views.sql")
    print(f"Views created ({n} statements)")


if __name__ == "__main__":
    main()
