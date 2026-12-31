from django.urls import path

from . import views
from clients import views as clients_views
from clients import views_auth, views_clients
from clients.auth import role_requis

urlpatterns = [
    path("", views.accueil),
    path("connexion/", views_auth.connexion),
    path("deconnexion/", views_auth.deconnexion),
    path("menu/", views_auth.menu),
    path("clients/", views_clients.liste),
    path("clients/nouveau/", views_clients.nouveau),
    path("clients/<str:code>/modifier/", views_clients.modifier),
    path("clients/<str:code>/archiver/", views_clients.archiver),
    path("entreprise/", role_requis("ADMIN")(clients_views.en_tete)),
    path("factures/emettre/", views_auth.emission_test),
]
