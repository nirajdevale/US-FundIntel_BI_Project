
import pandas as pd
import numpy as np
from sqlalchemy import create_engine, URL
from dotenv import load_dotenv
import os

# --------------------------------------------------
# 1. CONNECT TO POSTGRESQL
# --------------------------------------------------

load_dotenv()

connection_url = URL.create(
    "postgresql+psycopg2",
    username=os.getenv("DB_USER"),
    password=os.getenv("DB_PASSWORD"),
    host=os.getenv("DB_HOST"),
    port=os.getenv("DB_PORT"),
    database=os.getenv("DB_NAME")
)

engine = create_engine(connection_url)

# --------------------------------------------------
# 2. EXTRACT ETF AND MUTUAL FUND RISK SCORES
# --------------------------------------------------

queries = {
    "ETF": """
        SELECT name, ticker, portfolio_risk_score,
               portfolio_risk_score_date, morningstar_category
        FROM clean.etf
        WHERE portfolio_risk_score IS NOT NULL
    """,
    "Mutual Fund": """
        SELECT name, ticker, portfolio_risk_score,
               portfolio_risk_score_date, morningstar_category
        FROM clean.us_mf
        WHERE portfolio_risk_score IS NOT NULL
    """
}

frames = []

for product_type, query in queries.items():
    df = pd.read_sql(query, engine)
    df["product_type"] = product_type
    frames.append(df)

risk_df = pd.concat(frames, ignore_index=True)

# --------------------------------------------------
# 3. PREPARE DATA TYPES
# --------------------------------------------------

risk_df["portfolio_risk_score"] = pd.to_numeric(
    risk_df["portfolio_risk_score"], errors="coerce"
)

risk_df["portfolio_risk_score_date"] = pd.to_datetime(
    risk_df["portfolio_risk_score_date"], errors="coerce"
)

# --------------------------------------------------
# 4. CLASSIFY RISK SCORES
# --------------------------------------------------


def classify_risk(score, score_date):

    if pd.isna(score):
        return "Missing"

    if (
        pd.isna(score_date)
        or score_date < pd.Timestamp("2023-03-31")
    ):
        return "Legacy Methodology"

    rounded_score = int(np.floor(score + 0.5))

    if rounded_score < 24:
        return "Conservative"
    elif rounded_score < 48:
        return "Moderate"
    elif rounded_score < 79:
        return "Aggressive"
    elif rounded_score < 100:
        return "Very Aggressive"
    elif rounded_score <= 200:
        return "Extreme Risk"
    else:
        return "Extrapolated Extreme Risk"


risk_df["risk_category"] = risk_df.apply(
    lambda row: classify_risk(
        row["portfolio_risk_score"],
        row["portfolio_risk_score_date"]
    ),
    axis=1
)

print("\nMORNINGSTAR RISK CATEGORY DISTRIBUTION")

print(
    risk_df.groupby(
        ["product_type", "risk_category"]
    ).size().unstack(fill_value=0)
)


# --------------------------------------------------
# 5. RISK SCORE THRESHOLD DISTRIBUTION
# --------------------------------------------------

print("\nRISK SCORE THRESHOLD DISTRIBUTION")

thresholds = [100, 150, 200, 300]

for product_type, group in risk_df.groupby("product_type"):

    total = group["portfolio_risk_score"].notna().sum()

    print(f"\n{product_type} | Total scores: {total}")

    for threshold in thresholds:

        count = group["portfolio_risk_score"].ge(
            threshold
        ).sum()

        percentage = count / total * 100

        print(
            f">= {threshold}: {count:,} "
            f"({percentage:.2f}%)"
        )

# --------------------------------------------------
# 6. RISK SCORE SUMMARY
# --------------------------------------------------

print("\nRISK SCORE SUMMARY")

print(
    risk_df.groupby("product_type")[
        "portfolio_risk_score"
    ].describe().round(2)
)

# --------------------------------------------------
# 7. EXTREME RISK RECORDS
# --------------------------------------------------

extreme_df = (
    risk_df[
        risk_df["portfolio_risk_score"] >= 100
    ]
    .sort_values(
        "portfolio_risk_score",
        ascending=False
    )
)

print("\nEXTREME RISK RECORDS")
print("Total extreme records:", len(extreme_df))

extreme_df.to_csv(
    "data/extreme_risk_scores.csv",
    index=False
)

# --------------------------------------------------
# 8. RISK SCORE DATE COVERAGE
# --------------------------------------------------

print("\nRISK SCORE DATE COVERAGE")

print(
    risk_df.groupby("product_type")[
        "portfolio_risk_score_date"
    ].agg(["count", "min", "max"])
)

print("\nTotal risk-score records:", len(risk_df))
print("Extreme records:", len(extreme_df))
print("Saved: data/extreme_risk_scores.csv")


# --------------------------------------------------
# 9. EXPORT ENRICHED RISK ANALYSIS DATASET
# --------------------------------------------------

risk_export = risk_df[
    [
        "product_type",
        "name",
        "ticker",
        "morningstar_category",
        "portfolio_risk_score",
        "portfolio_risk_score_date",
        "risk_category"
    ]
].copy()

# Sort for easier analysis
risk_export = risk_export.sort_values(
    ["product_type", "risk_category", "portfolio_risk_score"],
    ascending=[True, True, False]
)

# Export
os.makedirs("data", exist_ok=True)

output_path = "data/fund_risk_analysis.csv"

risk_export.to_csv(
    output_path,
    index=False
)

print("\nRISK ANALYSIS DATASET EXPORT")
print("Total records:", len(risk_export))
print("Columns:", len(risk_export.columns))
print("Saved:", output_path)

print("\nPRODUCT TYPE DISTRIBUTION")
print(risk_export["product_type"].value_counts())


engine.dispose()
