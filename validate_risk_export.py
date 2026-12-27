
import pandas as pd
import os

path = "data/fund_risk_analysis.csv"

df = pd.read_csv(path)

print("\nRISK EXPORT VALIDATION")
print("File exists:", os.path.exists(path))
print("Rows:", len(df))
print("Columns:", len(df.columns))

print("\nMISSING VALUES")
print(df.isnull().sum())

print("\nDUPLICATE RECORDS")
print(df.duplicated().sum())

print("\nRISK CATEGORY COUNTS")
print(df.groupby(
    ["product_type", "risk_category"]
).size().unstack(fill_value=0))

print("\nSAMPLE RECORDS")
print(df.head(5).to_string(index=False))
