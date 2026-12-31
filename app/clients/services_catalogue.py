from django.db.models import Q

from .models import Article


def rechercher_articles(texte=""):
    # Liste triée par référence ; filtre sur la désignation ou la référence
    articles = Article.objects.select_related("unite", "famille").order_by("ref_article")
    texte = (texte or "").strip()
    if texte:
        articles = articles.filter(
            Q(designation__icontains=texte) | Q(ref_article__icontains=texte))
    return articles


def prochaine_reference(code_famille):
    # Plus grand numéro de la famille + 1 (ex. PROT-008 -> PROT-009)
    prefixe = f"{code_famille}-"
    refs = Article.objects.filter(
        ref_article__startswith=prefixe).values_list("ref_article", flat=True)
    numeros = [int(r[len(prefixe):]) for r in refs if r[len(prefixe):].isdigit()]
    return f"{prefixe}{max(numeros, default=0) + 1:03d}"


def creer_article(donnees):
    return Article.objects.create(
        ref_article=prochaine_reference(donnees["famille"].code_famille), **donnees)


def modifier_article(article, donnees):
    for champ, valeur in donnees.items():
        setattr(article, champ, valeur)
    article.save()
    return article
