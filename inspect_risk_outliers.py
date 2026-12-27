
import pandas as pd

df = pd.read_csv("data/extreme_risk_scores.csv")

df["portfolio_risk_score"] = pd.to_numeric(
    df["portfolio_risk_score"], errors="coerce"
)

top_30 = df.sort_values(
    "portfolio_risk_score", ascending=False
).head(30)

print("\nTOP 30 RISK SCORES")
print(
    top_30[
        [
            "product_type",
            "name",
            "ticker",
            "morningstar_category",
            "portfolio_risk_score",
            "portfolio_risk_score_date"
        ]
    ].to_string(index=False)
)

print("\nEXTREME RISK SCORES BY PRODUCT AND CATEGORY")

category_summary = (
    df.groupby(
        ["product_type", "morningstar_category"],
        dropna=False
    )
    .agg(
        fund_count=("portfolio_risk_score", "count"),
        median_score=("portfolio_risk_score", "median"),
        max_score=("portfolio_risk_score", "max")
    )
    .sort_values(
        ["product_type", "fund_count"],
        ascending=[True, False]
    )
)

print(category_summary.to_string())



print("\nRISK SCORE THRESHOLD DISTRIBUTION")

thresholds = [100, 150, 200, 300]

for product_type, group in risk_df.groupby("product_type"):
    total = group["portfolio_risk_score"].notna().sum()

    print(f"\n{product_type} | Total scores: {total}")

    for threshold in thresholds:
        count = group["portfolio_risk_score"].ge(threshold).sum()
        percentage = count / total * 100

        print(f">= {threshold}: {count:,} ({percentage:.2f}%)")


