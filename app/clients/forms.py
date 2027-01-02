from django import forms

from .models import Famille, Unite


class ClientForm(forms.Form):
    # Champs du formulaire client (E04). Le code est généré, jamais saisi.
    type_client = forms.ChoiceField(
        choices=[("PHYSIQUE", "Personne physique"), ("MORALE", "Personne morale")])
    nom_client = forms.CharField(max_length=120)
    niu_client = forms.CharField(max_length=40, required=False)
    telephone = forms.CharField(max_length=20, required=False)
    email = forms.CharField(max_length=120, required=False)

    def clean(self):
        # Même règle que ck_client_niu_morale : une personne morale doit avoir un NIU.
        # On la contrôle ici pour afficher le message AVANT d'interroger la base ;
        # la base reste le vrai garde-fou.
        donnees = super().clean()
        if donnees.get("type_client") == "MORALE" and not donnees.get("niu_client"):
            self.add_error("niu_client", "Le NIU est obligatoire pour une personne morale.")
        return donnees


class ClientCreationForm(ClientForm):
    # À la création, on demande aussi l'adresse de facturation (obligatoire)
    rue = forms.CharField(max_length=150)
    quartier = forms.CharField(max_length=60, required=False)
    ville = forms.CharField(max_length=60)


class ArticleForm(forms.Form):
    # La référence est générée à la création et ne change jamais
    designation = forms.CharField(label="Désignation", max_length=150)
    nature_article = forms.ChoiceField(
        label="Nature",
        choices=[("FOURNITURE", "Fourniture"), ("PRESTATION", "Prestation")])
    famille = forms.ModelChoiceField(
        label="Famille", queryset=Famille.objects.order_by("libelle_famille"))
    unite = forms.ModelChoiceField(
        label="Unité", queryset=Unite.objects.order_by("code_unite"))
    prix_catalogue_ht = forms.DecimalField(
        label="Prix HT (FCFA)", max_digits=14, decimal_places=0, min_value=1,
        error_messages={"min_value": "Le prix unitaire doit être strictement positif."})

    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        # Texte affiché dans les listes déroulantes
        self.fields["famille"].label_from_instance = lambda f: f.libelle_famille
        self.fields["unite"].label_from_instance = lambda u: f"{u.code_unite} - {u.libelle_unite}"
