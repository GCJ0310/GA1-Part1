import sqlite3
import os

SCHEMA_FILE = "schema.sql"
DB_FILE = "codejudge_clean.db"

def main():
    # Remove old DB if it exists so we start fresh
    if os.path.exists(DB_FILE):
        os.remove(DB_FILE)
        print(f"Removed existing {DB_FILE}")

    # Read schema
    with open(SCHEMA_FILE, "r") as f:
        sql = f.read()

    # Connect and execute
    conn = sqlite3.connect(DB_FILE)
    conn.executescript(sql)
    conn.commit()

    # Verify tables were created
    cur = conn.cursor()
    cur.execute("SELECT name FROM sqlite_master WHERE type='table' ORDER BY name;")
    tables = [row[0] for row in cur.fetchall()]
    conn.close()

    print(f"\nCreated {DB_FILE} successfully")
    print(f"   Tables created ({len(tables)}):")
    for t in tables:
        print(f"     - {t}")

if __name__ == "__main__":
    main()
