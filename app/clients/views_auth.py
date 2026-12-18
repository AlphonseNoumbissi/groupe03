from django.http import HttpResponse
from django.shortcuts import redirect, render

from .auth import connexion_requise, role_requis, verifier_identifiants

# Nombre d'échecs avant de bloquer les tentatives (E01)
MAX_ECHECS = 5


def connexion(request):
    message = ""
    if request.method == "POST":
        echecs = request.session.get("echecs", 0)
        if echecs >= MAX_ECHECS:
            # Trop d'essais : message neutre, sans dire pourquoi
            message = "Connexion impossible pour le moment."
        else:
            utilisateur = verifier_identifiants(
                request.POST.get("login", ""),
                request.POST.get("mot_de_passe", ""))
            if utilisateur:
                # flush() vide l'ancienne session avant d'en créer une propre
                request.session.flush()
                request.session["id_utilisateur"] = utilisateur.id_utilisateur
                request.session["nom"] = utilisateur.nom_utilisateur
                request.session["role"] = utilisateur.role
                return redirect("/menu/")
            # Échec : on compte, et on ne dit pas si c'est le login ou le mot de passe
            request.session["echecs"] = echecs + 1
            message = "Identifiant ou mot de passe incorrect."
    return render(request, "clients/connexion.html", {"message": message})


def deconnexion(request):
    request.session.flush()
    return redirect("/connexion/")


@connexion_requise
def menu(request):
    # Le gabarit n'affiche que les liens permis pour le rôle
    return render(request, "clients/menu.html")


@role_requis("ADMIN", "COMPTABLE")
def emission_test(request):
    # Page de contrôle : l'émission des factures est interdite au commercial
    return HttpResponse(
        "<h1>Émission des factures</h1>"
        "<p>Zone réservée à l'administrateur et au comptable.</p>"
        "<p><a href='/menu/'>Retour au menu</a></p>")
