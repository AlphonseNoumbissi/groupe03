# path associe une adresse à une fonction
from django.urls import path

# Les vues de la page de test de connexion (config/views.py)
from . import views

# Les vues de l'application clients
from clients import views as clients_views

urlpatterns = [
    # Page d'accueil : test de connexion à la base
    path("", views.accueil),
    # http://127.0.0.1:8000/clients/ : liste des clients
    path("clients/", clients_views.liste_clients),
]
