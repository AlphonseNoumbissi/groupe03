from django.urls import path

from . import views
from clients import views as clients_views
from clients import views_auth
from clients.auth import role_requis

urlpatterns = [
    # Page de test de connexion à la base (publique)
    path("", views.accueil),
    path("connexion/", views_auth.connexion),
    path("deconnexion/", views_auth.deconnexion),
    path("menu/", views_auth.menu),
    # Clients : administrateur et commercial seulement (E04)
    path("clients/", role_requis("ADMIN", "COMMERCIAL")(clients_views.liste_clients)),
    # En-tête de l'entreprise : administrateur seulement (E03)
    path("entreprise/", role_requis("ADMIN")(clients_views.en_tete)),
    # Émission : administrateur et comptable, jamais le commercial
    path("factures/emettre/", views_auth.emission_test),
]
