from django.db import DatabaseError
from django.shortcuts import get_object_or_404, redirect, render

from .auth import role_requis
from .erreurs import traduire_erreur
from .forms import ArticleForm
from .models import Article
from .services_catalogue import creer_article, modifier_article, rechercher_articles

# Administrateur et commercial gèrent le catalogue (écran E05)
ROLES = ("ADMIN", "COMMERCIAL")


@role_requis(*ROLES)
def liste(request):
    q = request.GET.get("q", "")
    return render(request, "clients/catalogue.html",
                  {"articles": rechercher_articles(q), "q": q})


@role_requis(*ROLES)
def nouveau(request):
    form = ArticleForm(request.POST or None)
    return _enregistrer(request, form, "Nouvel article", creer_article)


@role_requis(*ROLES)
def modifier(request, ref):
    article = get_object_or_404(Article, pk=ref)
    initial = {c: getattr(article, c) for c in ArticleForm.base_fields}
    form = ArticleForm(request.POST or None, initial=initial)
    return _enregistrer(request, form, f"Modifier {ref}",
                        lambda donnees: modifier_article(article, donnees))


def _enregistrer(request, form, titre, action):
    erreur = ""
    if request.method == "POST" and form.is_valid():
        try:
            action(form.cleaned_data)
            return redirect("/catalogue/")
        except DatabaseError as exc:
            # Refus de la base, traduit en français
            erreur = traduire_erreur(exc)
    return render(request, "clients/formulaire_article.html",
                  {"form": form, "titre": titre, "erreur": erreur})
