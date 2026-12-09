# Outil de connexion à la base, déjà réglé par settings.py (donc par le .env)
from django.db import connection

# Objet qui représente la page renvoyée au navigateur
from django.http import HttpResponse


# Une vue est une fonction appelée quand quelqu'un visite une adresse.
# "request" contient les infos de la visite, on ne s'en sert pas ici.
def accueil(request):
    try:
        # Le curseur envoie les requêtes SQL à MySQL
        with connection.cursor() as cur:
            # On demande à MySQL sa version et le compte connecté
            cur.execute("SELECT VERSION(), CURRENT_USER()")
            # On récupère la réponse : une ligne, deux valeurs
            version, utilisateur = cur.fetchone()

        # Tout a marché : on renvoie la page avec ces deux valeurs
        return HttpResponse(
            f"<h1>Connexion à la base : OK</h1>"
            f"<p>Utilisateur SQL : {utilisateur}</p>"
            f"<p>MySQL {version}</p>")

    except Exception:
        # Base arrêtée, mauvais mot de passe, etc.
        # Message simple, sans trace technique. 500 = erreur du serveur.
        return HttpResponse("<h1>Connexion à la base : ÉCHEC</h1>", status=500)
