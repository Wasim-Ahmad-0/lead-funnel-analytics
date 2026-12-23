import os
from datetime import datetime, timedelta
import numpy as np
import pandas as pd
from faker import Faker

# Reproducible random seeds
SEED = 42
rng = np.random.default_rng(SEED)
fake = Faker()
Faker.seed(SEED)

NUM_LEADS = 12000
START_DATE = datetime(2025, 1, 1, 0, 0, 0)
END_DATE = datetime(2025, 12, 31, 23, 59, 59)

# Channel configuration: (volume_weight, avg_cpl, p_contact, p_qual_base, p_prop, p_win, avg_deal)
CHANNELS = {
    "Meta Ads":       (0.33, 18.0, 0.74, 0.22, 0.52, 0.30, 3800),
    "Google Ads":     (0.22, 48.0, 0.84, 0.48, 0.65, 0.42, 6500),
    "LinkedIn":       (0.15, 65.0, 0.86, 0.52, 0.68, 0.45, 9200),
    "Cold Email":     (0.12, 12.0, 0.68, 0.28, 0.55, 0.32, 4200),
    "Organic Search": (0.11, 15.0, 0.90, 0.62, 0.72, 0.52, 7200),
    "Referral":       (0.07, 10.0, 0.94, 0.70, 0.78, 0.58, 9800),
}

REGIONS = ["North America", "Europe", "APAC", "LATAM"]
REGION_WEIGHTS = [0.42, 0.26, 0.22, 0.10]

SALES_REPS = [
    "Aarav Mehta",
    "Sarah Jenkins",
    "Liam O'Connor",
    "Priya Sharma",
    "Marcus Chen",
    "Elena Rodriguez",
    "David Kim",
    "Sophia Patel",
]

# Monthly seasonality weights (gentle growth + Q4 uptick)
MONTH_WEIGHTS = np.array([0.070, 0.072, 0.078, 0.080, 0.082, 0.084,
                          0.080, 0.082, 0.088, 0.094, 0.098, 0.092])
MONTH_WEIGHTS = MONTH_WEIGHTS / MONTH_WEIGHTS.sum()


def sample_created_at() -> datetime:
    month = int(rng.choice(np.arange(1, 13), p=MONTH_WEIGHTS))
    days_in_month = (datetime(2025, month % 12 + 1, 1) - timedelta(days=1)).day if month < 12 else 31
    day = int(rng.integers(1, days_in_month + 1))
    hour = int(rng.integers(8, 20))
    minute = int(rng.integers(0, 60))
    second = int(rng.integers(0, 60))
    return datetime(2025, month, day, hour, minute, second)


def pick_lost_reason(stage_reached: str) -> str:
    if stage_reached == "Proposal Sent":
        reasons = ["Pricing / Budget", "Delayed Follow-up", "Chose Competitor", "Timing / Not Ready"]
        weights = [0.42, 0.33, 0.17, 0.08]
    elif stage_reached == "Qualified":
        reasons = ["Pricing / Budget", "Timing / Not Ready", "Chose Competitor", "Delayed Follow-up"]
        weights = [0.35, 0.28, 0.22, 0.15]
    else:
        reasons = ["Unqualified / Poor Fit", "No Response / Ghosted", "Timing / Not Ready"]
        weights = [0.52, 0.36, 0.12]
    return str(rng.choice(reasons, p=weights))


def generate_dataset() -> pd.DataFrame:
    channel_names = list(CHANNELS.keys())
    channel_weights = [CHANNELS[c][0] for c in channel_names]

    rows = []

    for i in range(1, NUM_LEADS + 1):
        lead_id = f"LD-{i:05d}"
        company_name = fake.company()
        source = str(rng.choice(channel_names, p=channel_weights))
        _, avg_cpl, p_contact, p_qual_base, p_prop, p_win, avg_deal = CHANNELS[source]

        region = str(rng.choice(REGIONS, p=REGION_WEIGHTS))
        assigned_rep = str(rng.choice(SALES_REPS))

        # Marketing cost per lead (strictly positive on clean rows)
        marketing_cost = round(float(max(3.0, rng.normal(avg_cpl, avg_cpl * 0.25))), 2)

        # Estimated / actual deal value
        deal_value = round(float(max(1000.0, rng.normal(avg_deal, avg_deal * 0.28))), 2)

        created_at = sample_created_at()
        contacted_at = None
        qualified_at = None
        proposal_at = None
        closed_at = None
        status = "Closed Lost"
        lost_reason = None

        # Stage 2: Contacted
        if rng.random() < p_contact:
            # Response time buckets: <2 hrs (30%), 2-24 hrs (42%), >24 hrs (28%)
            bucket = rng.choice(["fast", "medium", "slow"], p=[0.30, 0.42, 0.28])
            if bucket == "fast":
                resp_hours = float(rng.uniform(0.15, 1.95))
                resp_mult = 1.35
            elif bucket == "medium":
                resp_hours = float(rng.uniform(2.05, 23.9))
                resp_mult = 0.95
            else:
                resp_hours = float(rng.uniform(24.1, 96.0))
                resp_mult = 0.46

            cand_contacted = created_at + timedelta(hours=resp_hours)
            if cand_contacted > END_DATE:
                status = "Open"
            else:
                contacted_at = cand_contacted

                # Stage 3: Qualified (affected heavily by source + speed-to-lead)
                p_qual = min(0.95, p_qual_base * resp_mult)
                if rng.random() < p_qual:
                    qual_days = float(rng.uniform(1.0, 5.5))
                    cand_qualified = contacted_at + timedelta(days=qual_days)
                    if cand_qualified > END_DATE:
                        status = "Open"
                    else:
                        qualified_at = cand_qualified

                        # Stage 4: Proposal Sent
                        if rng.random() < p_prop:
                            prop_days = float(rng.uniform(2.0, 7.0))
                            cand_proposal = qualified_at + timedelta(days=prop_days)
                            if cand_proposal > END_DATE:
                                status = "Open"
                            else:
                                proposal_at = cand_proposal

                                # Stage 5: Proposal -> Closed (intentional longest stall: 14-38 days)
                                close_days = float(rng.uniform(14.0, 38.0))
                                cand_closed = proposal_at + timedelta(days=close_days)
                                if cand_closed > END_DATE:
                                    status = "Open"
                                else:
                                    closed_at = cand_closed
                                    if rng.random() < p_win:
                                        status = "Closed Won"
                                        lost_reason = None
                                    else:
                                        status = "Closed Lost"
                                        lost_reason = pick_lost_reason("Proposal Sent")
                        else:
                            cand_closed = qualified_at + timedelta(days=float(rng.uniform(3.0, 12.0)))
                            if cand_closed > END_DATE:
                                status = "Open"
                            else:
                                closed_at = cand_closed
                                status = "Closed Lost"
                                lost_reason = pick_lost_reason("Qualified")
                else:
                    cand_closed = contacted_at + timedelta(days=float(rng.uniform(2.0, 10.0)))
                    if cand_closed > END_DATE:
                        status = "Open"
                    else:
                        closed_at = cand_closed
                        status = "Closed Lost"
                        lost_reason = pick_lost_reason("Contacted")
        else:
            cand_closed = created_at + timedelta(days=float(rng.uniform(5.0, 14.0)))
            if cand_closed > END_DATE:
                status = "Open"
            else:
                closed_at = cand_closed
                status = "Closed Lost"
                lost_reason = pick_lost_reason("Lead Created")

        rows.append({
            "lead_id": lead_id,
            "company_name": company_name,
            "created_at": created_at,
            "contacted_at": contacted_at,
            "qualified_at": qualified_at,
            "proposal_at": proposal_at,
            "closed_at": closed_at,
            "lead_source": source,
            "region": region,
            "assigned_rep": assigned_rep,
            "deal_value": deal_value,
            "marketing_cost": marketing_cost,
            "status": status,
            "lost_reason": lost_reason,
        })

    df = pd.DataFrame(rows)

    # ------------------------------------------------------------------
    # Inject small set of realistic CRM data-quality issues for SQL audit
    # ------------------------------------------------------------------
    # 1. 20 rows where contacted_at occurs before created_at (timezone/entry bug)
    contacted_idx = df[df["contacted_at"].notna()].index
    bad_ts_idx = rng.choice(contacted_idx, size=20, replace=False)
    for idx in bad_ts_idx:
        df.loc[idx, "contacted_at"] = df.loc[idx, "created_at"] - timedelta(hours=float(rng.uniform(1.0, 12.0)))

    # 2. 15 rows with negative marketing_cost (ad-platform refund/export glitch)
    bad_cost_idx = rng.choice(df.index, size=15, replace=False)
    df.loc[bad_cost_idx, "marketing_cost"] = -df.loc[bad_cost_idx, "marketing_cost"]

    # 3. 10 exact duplicate lead rows (double webhook submission)
    dup_rows = df.sample(n=10, random_state=SEED)
    df = pd.concat([df, dup_rows], ignore_index=True)

    return df


def print_summary(df: pd.DataFrame) -> None:
    clean = df.drop_duplicates(subset=["lead_id"]).copy()
    valid_contact = clean["contacted_at"].isna() | (clean["contacted_at"] >= clean["created_at"])
    clean = clean[valid_contact & (clean["marketing_cost"] >= 0)].copy()

    total = len(clean)
    won = clean[clean["status"] == "Closed Won"]
    total_rev = won["deal_value"].sum()

    print("\n=== DATASET GENERATION SUMMARY ===")
    print(f"Raw CSV rows (including 10 duplicates): {len(df):,}")
    print(f"Clean unique leads:                     {total:,}")
    print(f"Contacted:                              {clean['contacted_at'].notna().sum():,}")
    print(f"Qualified:                              {clean['qualified_at'].notna().sum():,}")
    print(f"Proposal Sent:                          {clean['proposal_at'].notna().sum():,}")
    print(f"Closed Won:                             {len(won):,} ({len(won)/total*100:.2f}% win rate)")
    print(f"Open Pipeline:                          {(clean['status'] == 'Open').sum():,}")
    print(f"Total Won Revenue:                      ${total_rev:,.2f}")

    print("\n--- Story 1: Channel Volume vs. Win Rate & Revenue Share ---")
    ch = clean.groupby("lead_source").agg(
        leads=("lead_id", "count"),
        wins=("status", lambda s: (s == "Closed Won").sum()),
        rev=("deal_value", lambda s: s[clean.loc[s.index, "status"] == "Closed Won"].sum()),
    )
    ch["vol_share_%"] = (ch["leads"] / total * 100).round(1)
    ch["win_rate_%"] = (ch["wins"] / ch["leads"] * 100).round(2)
    ch["rev_share_%"] = (ch["rev"] / total_rev * 100).round(1)
    print(ch.sort_values("leads", ascending=False).to_string())

    print("\n--- Story 2: Speed-to-Lead Win Rate ---")
    contacted = clean[clean["contacted_at"].notna()].copy()
    contacted["resp_hrs"] = (contacted["contacted_at"] - contacted["created_at"]).dt.total_seconds() / 3600
    contacted["resp_bucket"] = pd.cut(
        contacted["resp_hrs"],
        bins=[-0.01, 2, 24, 1000],
        labels=["<2 hrs", "2-24 hrs", ">24 hrs"],
    )
    rt = contacted.groupby("resp_bucket", observed=False).agg(
        leads=("lead_id", "count"),
        wins=("status", lambda s: (s == "Closed Won").sum()),
    )
    rt["win_rate_%"] = (rt["wins"] / rt["leads"] * 100).round(2)
    print(rt.to_string())

    print("\n--- Story 3: Avg Days Spent Between Stages (Closed Won) ---")
    c_to_con = (won["contacted_at"] - won["created_at"]).dt.total_seconds().mean() / 86400
    con_to_q = (won["qualified_at"] - won["contacted_at"]).dt.total_seconds().mean() / 86400
    q_to_p = (won["proposal_at"] - won["qualified_at"]).dt.total_seconds().mean() / 86400
    p_to_w = (won["closed_at"] - won["proposal_at"]).dt.total_seconds().mean() / 86400
    print(f"Created -> Contacted:   {c_to_con:.2f} days")
    print(f"Contacted -> Qualified: {con_to_q:.2f} days")
    print(f"Qualified -> Proposal:  {q_to_p:.2f} days")
    print(f"Proposal -> Closed Won: {p_to_w:.2f} days  <-- Proposal Bottleneck")


if __name__ == "__main__":
    os.makedirs("data/raw", exist_ok=True)
    output_path = os.path.join("data", "raw", "leads_synthetic.csv")

    df = generate_dataset()
    df.to_csv(output_path, index=False, date_format="%Y-%m-%d %H:%M:%S")
    print(f"Saved synthetic dataset to {output_path}")
    print_summary(df)