from django.db import models


class Client(models.Model):
    code_client = models.CharField(primary_key=True, max_length=12)
    type_client = models.CharField(max_length=10)
    nom_client = models.CharField(max_length=120)
    niu_client = models.CharField(max_length=40, blank=True, null=True)
    telephone = models.CharField(max_length=20, blank=True, null=True)
    email = models.CharField(max_length=120, blank=True, null=True)
    archive = models.BooleanField()

    class Meta:
        managed = False      # Django lit la table, ne la crée pas
        db_table = "client"  # nom de la table dans MySQL
