
import pandas as pd

# Load extracted dataset
df = pd.read_csv("data/fund_research.csv")

# Convert date columns
df["inception_date"] = pd.to_datetime(
    df["inception_date"], errors="coerce"
)

df["return_date"] = pd.to_datetime(
    df["return_date"], errors="coerce"
)

# Preserve missing values in Boolean column
df["fee_outlier"] = df["fee_outlier"].astype("boolean")

# Ensure numeric columns are numeric
numeric_columns = [
    "net_assets",
    "annual_report_net_expense_ratio_pct",
    "standardized_net_expense_pct",
    "ret_3y_ann_pct"
]

for column in numeric_columns:
    df[column] = pd.to_numeric(
        df[column], errors="coerce"
    )

# Save prepared dataset
df.to_csv(
    "data/fund_research_prepared.csv",
    index=False
)

print("Preparation successful")
print("Rows:", len(df))
print("Columns:", len(df.columns))
print("\nData types:")
print(df.dtypes)
