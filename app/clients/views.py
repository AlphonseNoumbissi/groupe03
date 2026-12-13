from django.shortcuts import render
from .models import Client


def liste_clients(request):
    clients = Client.objects.order_by("code_client")
    return render(request, "clients/liste.html", {"clients": clients})

