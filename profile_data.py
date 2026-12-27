
import pandas as pd

df = pd.read_csv("data/fund_research.csv")

print("\nDATASET OVERVIEW")
print("----------------")
print("Rows:", df.shape[0])
print("Columns:", df.shape[1])

print("\nPRODUCT DISTRIBUTION")
print("--------------------")
print(df["product_type"].value_counts())

print("\nMISSING VALUES")
print("--------------")
print(df.isnull().sum().sort_values(ascending=False))

print("\nDATA TYPES")
print("----------")
print(df.dtypes)

print("\nDUPLICATE SECIDS")
print("----------------")
print(df["secid"].duplicated().sum())

print("\nSAMPLE RECORDS")
print("--------------")
print(df.head(3).to_string(index=False))
