from django.db import DatabaseError
from django.http import Http404, HttpResponseForbidden
from django.shortcuts import render

from .auth import role_requis
from .erreurs import traduire_erreur
from .services_documents import emettre_document, lister_documents

ROLES = ("ADMIN", "COMMERCIAL", "COMPTABLE")


@role_requis(*ROLES)
def liste(request):
    return render(request, "clients/documents.html",
                  {"documents": lister_documents(request.session["role"])})


@role_requis(*ROLES)
def emettre(request, id_document):
    # La liste ne contient que les types permis au rôle
    documents = lister_documents(request.session["role"])
    document = next((d for d in documents if d["id_document"] == id_document), None)
    if document is None:
        if request.session["role"] == "ADMIN":
            raise Http404("Document introuvable.")
        return HttpResponseForbidden("Accès refusé : votre rôle ne permet pas cette émission.")

    erreur = numero = ""
    # GET : demande de confirmation ; POST : émission
    if request.method == "POST":
        try:
            numero = emettre_document(id_document, request.session["id_utilisateur"])
        except DatabaseError as exc:
            erreur = traduire_erreur(exc)
    return render(request, "clients/emettre.html",
                  {"d": document, "numero": numero, "erreur": erreur,
                   "peut_emettre": document["statut"] == "BROUILLON"})