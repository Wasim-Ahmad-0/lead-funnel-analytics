import os
from pathlib import Path
import psycopg2
from dotenv import load_dotenv

load_dotenv()

CSV_PATH = Path("data/raw/leads_synthetic.csv")

CREATE_RAW_TABLE_SQL = """
CREATE TABLE IF NOT EXISTS raw_leads (
    lead_id        VARCHAR(20),
    company_name   TEXT,
    created_at     TIMESTAMP,
    contacted_at   TIMESTAMP,
    qualified_at   TIMESTAMP,
    proposal_at    TIMESTAMP,
    closed_at      TIMESTAMP,
    lead_source    VARCHAR(50),
    region         VARCHAR(50),
    assigned_rep   VARCHAR(100),
    deal_value     NUMERIC(12, 2),
    marketing_cost NUMERIC(10, 2),
    status         VARCHAR(30),
    lost_reason    VARCHAR(100)
);
"""


def main():
    if not CSV_PATH.exists():
        raise FileNotFoundError(f"CSV not found at {CSV_PATH}. Run scripts/generate_leads.py first.")

    conn = psycopg2.connect(
        host=os.getenv("DB_HOST", "localhost"),
        port=os.getenv("DB_PORT", "5432"),
        dbname=os.getenv("DB_NAME", "lead_funnel_db"),
        user=os.getenv("DB_USER", "postgres"),
        password=os.getenv("DB_PASSWORD"),
    )
    conn.autocommit = False

    try:
        with conn.cursor() as cur:
            print("Ensuring raw_leads table exists...")
            cur.execute(CREATE_RAW_TABLE_SQL)

            print("Truncating raw_leads for a clean reload...")
            cur.execute("TRUNCATE TABLE raw_leads;")

            print(f"Loading {CSV_PATH} -> raw_leads ...")
            with open(CSV_PATH, "r", encoding="utf-8-sig") as f:
                cur.copy_expert(
                    "COPY raw_leads FROM STDIN WITH (FORMAT CSV, HEADER TRUE)",
                    f,
                )

            cur.execute("SELECT COUNT(*) FROM raw_leads;")
            row_count = cur.fetchone()[0]
            print(f"✓ Loaded {row_count:,} rows into raw_leads successfully!")

        conn.commit()
    except Exception as e:
        conn.rollback()
        print(f"Error occurred, rolled back changes: {e}")
    finally:
        conn.close()


if __name__ == "__main__":
    main()