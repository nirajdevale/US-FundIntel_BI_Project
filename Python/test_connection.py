
import os
from dotenv import load_dotenv
from sqlalchemy import create_engine, text

# Load credentials from .env
load_dotenv()

# Read database settings
host = os.getenv("DB_HOST")
port = os.getenv("DB_PORT")
database = os.getenv("DB_NAME")
username = os.getenv("DB_USER")
password = os.getenv("DB_PASSWORD")

# Create PostgreSQL connection
connection_url = (
    f"postgresql+psycopg2://{username}:{password}"
    f"@{host}:{port}/{database}"
)

engine = create_engine(connection_url)

# Test connection and analytical view
try:
    with engine.connect() as connection:
        result = connection.execute(
            text("SELECT COUNT(*) FROM analysis.fund_research")
        )
        print("PostgreSQL connection successful.")
        print("Funds available:", result.scalar())

except Exception as error:
    print("Connection failed:")
    print(error)
