import os
import pymysql
from dotenv import load_dotenv
from flask import Flask

load_dotenv()
app = Flask(__name__)

def get_conn():
    return pymysql.connect(
        host=os.environ["DB_HOST"],
        port=int(os.environ["DB_PORT"]),
        database=os.environ["DB_NAME"],
        user=os.environ["DB_USER"],
        password=os.environ["DB_PASSWORD"],
        charset="utf8mb4",
    )

@app.route("/")
def accueil():
    try:
        conn = get_conn()
        try:
            with conn.cursor() as cur:
                cur.execute("SELECT VERSION(), CURRENT_USER()")
                version, utilisateur = cur.fetchone()
        finally:
            conn.close()
        return (f"<h1>Connexion à la base : OK</h1>"
                f"<p>Utilisateur SQL : {utilisateur}</p>"
                f"<p>MySQL {version}</p>")
    except Exception:
        return "<h1>Connexion à la base : ÉCHEC</h1>", 500

if __name__ == "__main__":
    app.run(debug=True)
