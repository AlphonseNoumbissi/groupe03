from django.db import DatabaseError
from django.shortcuts import get_object_or_404, redirect, render
from django.views.decorators.http import require_POST

from .auth import role_requis
from .erreurs import traduire_erreur
from .forms import ClientCreationForm, ClientForm
from .models import Client
from .services_clients import (archiver_client, creer_client, modifier_client,
                               rechercher_clients)

# Administrateur et commercial gèrent les clients (écran E04)
ROLES = ("ADMIN", "COMMERCIAL")


@role_requis(*ROLES)
def liste(request):
    q = request.GET.get("q", "")
    return render(request, "clients/liste.html",
                  {"clients": rechercher_clients(q), "q": q})


@role_requis(*ROLES)
def nouveau(request):
    erreur = ""
    form = ClientCreationForm(request.POST or None)
    if request.method == "POST" and form.is_valid():
        try:
            creer_client(form.cleaned_data)
            return redirect("/clients/")
        except DatabaseError as exc:
            # Refus de la base : on l'affiche en français, sans trace technique
            erreur = traduire_erreur(exc)
    return render(request, "clients/formulaire.html",
                  {"form": form, "titre": "Nouveau client", "erreur": erreur})


@role_requis(*ROLES)
def modifier(request, code):
    client = get_object_or_404(Client, pk=code)
    initial = {c: getattr(client, c) for c in
               ("type_client", "nom_client", "niu_client", "telephone", "email")}
    form = ClientForm(request.POST or None, initial=initial)
    erreur = ""
    if request.method == "POST" and form.is_valid():
        try:
            modifier_client(client, form.cleaned_data)
            return redirect("/clients/")
        except DatabaseError as exc:
            erreur = traduire_erreur(exc)
    return render(request, "clients/formulaire.html",
                  {"form": form, "titre": f"Modifier {code}", "erreur": erreur})


@role_requis(*ROLES)
@require_POST
def archiver(request, code):
    archiver_client(code)
    return redirect("/clients/")
