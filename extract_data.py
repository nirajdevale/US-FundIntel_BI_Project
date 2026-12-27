
import os
import pandas as pd
from dotenv import load_dotenv
from sqlalchemy import create_engine, URL

load_dotenv()

connection_url = URL.create(
    drivername="postgresql+psycopg2",
    username=os.getenv("DB_USER"),
    password=os.getenv("DB_PASSWORD"),
    host=os.getenv("DB_HOST"),
    port=int(os.getenv("DB_PORT")),
    database=os.getenv("DB_NAME"),
)

engine = create_engine(connection_url)

query = """
SELECT *
FROM analysis.fund_research
WHERE is_current = TRUE;
"""

df = pd.read_sql(query, engine)

os.makedirs("data", exist_ok=True)
df.to_csv("data/fund_research.csv", index=False)

print("Extraction successful")
print("Rows:", len(df))
print("Columns:", len(df.columns))
print(df.head())

engine.dispose()