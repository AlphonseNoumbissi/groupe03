from functools import wraps

from django.contrib.auth.hashers import check_password
from django.http import HttpResponseForbidden
from django.shortcuts import redirect

from .models import Utilisateur


def verifier_identifiants(login, mot_de_passe):
    # Cherche un utilisateur actif avec ce login
    utilisateur = Utilisateur.objects.filter(login=login, actif=True).first()
    # check_password compare le mot de passe saisi avec le hash de la base
    if utilisateur and check_password(mot_de_passe, utilisateur.hash_mot_de_passe):
        return utilisateur
    return None


def connexion_requise(vue):
    # Décorateur : la page exige d'être connecté
    @wraps(vue)
    def enveloppe(request, *args, **kwargs):
        if "id_utilisateur" not in request.session:
            return redirect("/connexion/")
        return vue(request, *args, **kwargs)
    return enveloppe


def role_requis(*roles):
    # Décorateur : la page exige d'être connecté avec l'un des rôles donnés
    def decorateur(vue):
        @wraps(vue)
        def enveloppe(request, *args, **kwargs):
            if "id_utilisateur" not in request.session:
                return redirect("/connexion/")
            if request.session.get("role") not in roles:
                # Refus : le rôle de l'utilisateur ne permet pas cette page
                return HttpResponseForbidden(
                    "<h1>Accès refusé</h1>"
                    "<p>Votre rôle ne permet pas d'accéder à cette page.</p>"
                    "<p><a href='/menu/'>Retour au menu</a></p>")
            return vue(request, *args, **kwargs)
        return enveloppe
    return decorateur
