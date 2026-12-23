"""Database connection and data-access helpers shared by the notebooks and scripts.

Connection settings come from environment variables (or the defaults below):
    MYSQL_HOST, MYSQL_PORT, MYSQL_USER, MYSQL_PASSWORD, MYSQL_DB
"""
import os
from pathlib import Path

import pandas as pd

ROOT = Path(__file__).resolve().parents[1]
RAW = ROOT / "data" / "raw"
PROCESSED = ROOT / "data" / "processed"
FIGURES = ROOT / "reports" / "figures"

DB = {
    "host": os.getenv("MYSQL_HOST", "localhost"),
    "port": int(os.getenv("MYSQL_PORT", "3306")),
    "user": os.getenv("MYSQL_USER", "root"),
    "password": os.getenv("MYSQL_PASSWORD", ""),
    "database": os.getenv("MYSQL_DB", "india_china_trade"),
}


def get_engine(database=True):
    """SQLAlchemy engine for MySQL (uses the PyMySQL driver)."""
    from sqlalchemy import create_engine
    from urllib.parse import quote_plus

    db = f"/{DB['database']}" if database else "/"
    url = (f"mysql+pymysql://{DB['user']}:{quote_plus(DB['password'])}"
           f"@{DB['host']}:{DB['port']}{db}?charset=utf8mb4&local_infile=1")
    return create_engine(url)


def run_sql_file(path, database=True):
    """Run a .sql file statement by statement (statements end with ';')."""
    from sqlalchemy import text

    sql = Path(path).read_text(encoding="utf-8")
    # drop comment lines, then split on ';' at line ends
    lines = [l for l in sql.splitlines() if not l.strip().startswith("--")]
    statements = [s.strip() for s in "\n".join(lines).split(";\n") if s.strip()]
    eng = get_engine(database)
    with eng.begin() as con:
        for s in statements:
            con.execute(text(s.rstrip(";")))
    return len(statements)


def read_sql(query, **params):
    from sqlalchemy import text

    with get_engine().connect() as con:
        return pd.read_sql(text(query), con, params=params)


def load_monthly(source="auto"):
    """Monthly imports joined with all dimensions.

    source='mysql' reads the vw_monthly_imports view, source='csv' rebuilds the
    same table from data/processed, and 'auto' tries MySQL first.
    """
    if source in ("auto", "mysql"):
        try:
            df = read_sql("SELECT * FROM vw_monthly_imports")
            df["month_start"] = pd.to_datetime(df["month_start"])
            df.attrs["source"] = "mysql"
            return df
        except Exception as e:  # MySQL not running / not loaded yet
            if source == "mysql":
                raise
            print(f"MySQL not available ({type(e).__name__}); reading CSV files instead.")

    fact = pd.read_csv(PROCESSED / "fact_imports.csv")
    com = pd.read_csv(PROCESSED / "dim_commodity.csv")
    cty = pd.read_csv(PROCESSED / "dim_country.csv")
    dt = pd.read_csv(PROCESSED / "dim_date.csv", parse_dates=["month_start"])
    df = (fact.merge(dt, on="date_key").merge(com, on="commodity_id").merge(cty, on="country_id"))
    df.attrs["source"] = "csv"
    return df
