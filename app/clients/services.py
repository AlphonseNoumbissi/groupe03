from .models import Client, Entreprise


def get_entreprise():
    # Renvoie la ligne unique de la table entreprise, ou None si elle est vide.
    # Rien n'est écrit en dur : tout l'en-tête vient de la base (RG-1, EF-01).
    return Entreprise.objects.first()


def get_clients(actifs_seulement=False):
    # Renvoie les clients triés par code.
    # Par défaut tous les clients ; avec actifs_seulement=True, les archivés sont cachés.
    clients = Client.objects.order_by("code_client")
    if actifs_seulement:
        clients = clients.filter(archive=False)
    return clients
