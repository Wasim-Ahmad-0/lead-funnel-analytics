import os
from pathlib import Path
import pandas as pd
import psycopg2
from dotenv import load_dotenv

load_dotenv()

OUTPUT_DIR = Path("outputs")
OUTPUT_DIR.mkdir(parents=True, exist_ok=True)

EXPORTS = {
    "funnel_overall.csv": "SELECT * FROM vw_funnel_overall",
    "funnel_monthly.csv": "SELECT * FROM vw_funnel_monthly",
    "source_performance.csv": "SELECT * FROM vw_source_performance",
    "response_time_analysis.csv": "SELECT * FROM vw_response_time_analysis",
    "stage_velocity.csv": "SELECT * FROM vw_stage_velocity",
}


def main():
    conn = psycopg2.connect(
        host=os.getenv("DB_HOST", "localhost"),
        port=os.getenv("DB_PORT", "5432"),
        dbname=os.getenv("DB_NAME", "lead_funnel_db"),
        user=os.getenv("DB_USER", "postgres"),
        password=os.getenv("DB_PASSWORD"),
    )

    try:
        with conn.cursor() as cur:
            for filename, query in EXPORTS.items():
                out_path = OUTPUT_DIR / filename
                with open(out_path, "w", encoding="utf-8", newline="") as f:
                    cur.copy_expert(
                        f"COPY ({query}) TO STDOUT WITH (FORMAT CSV, HEADER TRUE)",
                        f,
                    )
                print(f"✓ Exported {out_path}")
    finally:
        conn.close()

    print("\n=== VERIFIED SQL OUTPUTS ===")
    for name in ["funnel_overall.csv", "source_performance.csv", "response_time_analysis.csv", "stage_velocity.csv"]:
        print(f"\n--- {name} ---")
        print(pd.read_csv(OUTPUT_DIR / name).to_string(index=False))


if __name__ == "__main__":
    main()