from pathlib import Path
from dotenv import load_dotenv

# path relie une adresse à une fonction
from django.urls import path

# os sert à lire les variables d'environnement
import os

# Lit le fichier .env et met son contenu dans les variables d'environnement
from dotenv import load_dotenv

# Charge le .env de la racine du dépôt. On remonte de trois niveaux
# depuis settings.py : config/ puis app/ puis la racine.
load_dotenv(Path(__file__).resolve().parent.parent.parent / ".env")
# views.py est dans le même dossier, d'où le point
from . import views

# Liste des adresses du site
urlpatterns = [
    # "" est la page d'accueil (http://127.0.0.1:8000/).
    # Elle appelle la fonction accueil() de views.py.
    path("", views.accueil),
]
