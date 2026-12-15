from django.shortcuts import render

from .services import get_clients, get_entreprise


def liste_clients(request):
    # Page de la liste des clients
    return render(request, "clients/liste.html", {"clients": get_clients()})


def en_tete(request):
    # Page de contrôle : affiche l'en-tête lu en base
    return render(request, "clients/en_tete.html", {"e": get_entreprise()})
