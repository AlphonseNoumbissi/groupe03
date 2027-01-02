from django.db import models


class Client(models.Model):
    # Clé primaire : le code client (ex. CLI-0001), du texte
    code_client = models.CharField(primary_key=True, max_length=12)
    type_client = models.CharField(max_length=10)
    nom_client = models.CharField(max_length=120)
    niu_client = models.CharField(max_length=40, blank=True, null=True)
    telephone = models.CharField(max_length=20, blank=True, null=True)
    email = models.CharField(max_length=120, blank=True, null=True)
    archive = models.BooleanField()

    class Meta:
        managed = False      # Django lit la table, il ne la crée pas
        db_table = "client"


class Entreprise(models.Model):
    # Une seule ligne dans cette table (id_entreprise = 1)
    id_entreprise = models.PositiveSmallIntegerField(primary_key=True)
    raison_sociale = models.CharField(max_length=120)
    sigle = models.CharField(max_length=20)
    forme_juridique = models.CharField(max_length=40)
    capital = models.DecimalField(max_digits=14, decimal_places=0)
    slogan = models.CharField(max_length=200, blank=True, null=True)
    adresse = models.CharField(max_length=200)
    boite_postale = models.CharField(max_length=30, blank=True, null=True)
    ville = models.CharField(max_length=60)
    telephone_1 = models.CharField(max_length=20)
    telephone_2 = models.CharField(max_length=20, blank=True, null=True)
    email = models.CharField(max_length=120)
    site_web = models.CharField(max_length=120, blank=True, null=True)
    niu = models.CharField(max_length=40)
    rccm = models.CharField(max_length=40)
    banque = models.CharField(max_length=80)
    rib = models.CharField(max_length=40)
    mobile_money = models.CharField(max_length=20, blank=True, null=True)
    conditions_generales = models.TextField()
    signataire_nom = models.CharField(max_length=100)
    signataire_qualite = models.CharField(max_length=60)
    # Images (MEDIUMBLOB) : vides pour l'instant
    logo = models.BinaryField(blank=True, null=True)
    cachet = models.BinaryField(blank=True, null=True)
    signature = models.BinaryField(blank=True, null=True)

    class Meta:
        managed = False
        db_table = "entreprise"


class Utilisateur(models.Model):
    # Table utilisateur, créée par 01_schema.sql (Django la lit seulement)
    id_utilisateur = models.AutoField(primary_key=True)
    login = models.CharField(max_length=40)
    nom_utilisateur = models.CharField(max_length=100)
    # Hash Argon2 du mot de passe : jamais le mot de passe en clair
    hash_mot_de_passe = models.CharField(max_length=255)
    # ADMIN, COMMERCIAL ou COMPTABLE (RG-19)
    role = models.CharField(max_length=12)
    actif = models.BooleanField()

    class Meta:
        managed = False
        db_table = "utilisateur"
class Adresse(models.Model):
    id_adresse = models.AutoField(primary_key=True)
    nature_adresse = models.CharField(max_length=12)
    rue = models.CharField(max_length=150)
    quartier = models.CharField(max_length=60, blank=True, null=True)
    ville = models.CharField(max_length=60)
    boite_postale = models.CharField(max_length=30, blank=True, null=True)
    code_client = models.ForeignKey(
        Client, db_column="code_client", on_delete=models.DO_NOTHING,
        related_name="adresses")
    class Meta:
        managed = False
        db_table = "adresse"
# Table "unite" : les unités de mesure (U, ml, kg...)
class Unite(models.Model):
    code_unite = models.CharField(primary_key=True, max_length=3)  # clé : "kg"
    libelle_unite = models.CharField(max_length=40)  # nom complet de l'unité

    class Meta:
        managed = False      # la table existe déjà, Django n'y touche pas
        db_table = "unite"   # nom de la table dans MySQL


# Table "famille" : les catégories d'articles (Câblage, Protection...)
class Famille(models.Model):
    code_famille = models.CharField(primary_key=True, max_length=10)  # clé : "CABL"
    libelle_famille = models.CharField(max_length=60)  # nom de la famille

    class Meta:
        managed = False
        db_table = "famille"


# Table "article" : le catalogue (fournitures et prestations)
class Article(models.Model):
    ref_article = models.CharField(primary_key=True, max_length=20)  # référence
    designation = models.CharField(max_length=150)  # nom de l'article
    nature_article = models.CharField(max_length=12)  # FOURNITURE ou PRESTATION
    # Prix hors taxes en FCFA, sans décimales
    prix_catalogue_ht = models.DecimalField(max_digits=14, decimal_places=0)
    # Liens vers les deux tables du dessus (db_column = nom de la colonne MySQL)
    unite = models.ForeignKey(Unite, models.DO_NOTHING, db_column="code_unite")
    famille = models.ForeignKey(Famille, models.DO_NOTHING, db_column="code_famille")

    class Meta:
        managed = False
        db_table = "article"