from django.urls import path

from . import views
from clients import views as clients_views

urlpatterns = [
    path("", views.accueil),
    path("clients/", clients_views.liste_clients),
    path("entreprise/", clients_views.en_tete),
]
