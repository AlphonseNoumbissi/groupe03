from django.db import transaction
from django.db.models import Q

from .models import Adresse, Client


def rechercher_clients(texte=""):
    # Liste triée par code ; si "texte" est rempli, filtre sur nom, code ou téléphone
    clients = Client.objects.order_by("code_client")
    texte = (texte or "").strip()
    if texte:
        clients = clients.filter(
            Q(nom_client__icontains=texte)
            | Q(code_client__icontains=texte)
            | Q(telephone__icontains=texte))
    return clients


def prochain_code_client():
    # Dernier code existant (ex. CLI-0025), puis +1 -> CLI-0026
    dernier = (Client.objects.order_by("-code_client")
               .values_list("code_client", flat=True).first())
    numero = int(dernier.split("-")[1]) + 1 if dernier else 1
    return f"CLI-{numero:04d}"


def creer_client(donnees):
    # Crée le client et son adresse de facturation dans UNE transaction :
    # si l'une des deux écritures échoue, aucune n'est enregistrée
    with transaction.atomic():
        client = Client.objects.create(
            code_client=prochain_code_client(),
            type_client=donnees["type_client"],
            nom_client=donnees["nom_client"],
            niu_client=donnees.get("niu_client") or None,
            telephone=donnees.get("telephone") or None,
            email=donnees.get("email") or None,
            archive=False)
        Adresse.objects.create(
            nature_adresse="FACTURATION",
            rue=donnees["rue"],
            quartier=donnees.get("quartier") or None,
            ville=donnees["ville"],
            code_client=client)
    return client


def modifier_client(client, donnees):
    # Met à jour les champs du client (le code ne change jamais)
    client.type_client = donnees["type_client"]
    client.nom_client = donnees["nom_client"]
    client.niu_client = donnees.get("niu_client") or None
    client.telephone = donnees.get("telephone") or None
    client.email = donnees.get("email") or None
    client.save()
    return client


def archiver_client(code_client):
    # On n'efface jamais un client qui a des documents : on l'archive
    Client.objects.filter(pk=code_client).update(archive=True)
