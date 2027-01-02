"""CT-06 : 20 émissions depuis 2 sessions SQL simultanées.
À placer dans tests/ ; base de test seulement (les factures émises sont définitives).
"""
import os, sys, threading
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "app"))
os.environ.setdefault("DJANGO_SETTINGS_MODULE", "config.settings")
import django
django.setup()

from django.db import connection
from clients.services_documents import emettre_document


def creer_brouillon():
    with connection.cursor() as c:
        c.execute("SELECT id_adresse FROM adresse WHERE code_client='CLI-0001' "
                  "AND nature_adresse='FACTURATION' LIMIT 1")
        adresse = c.fetchone()[0]
        c.execute("INSERT INTO document (type_document, id_utilisateur, code_taux, code_client, "
                  "id_adresse_facturation) VALUES ('FACTURE', 1, 'TVA1925', 'CLI-0001', %s)", [adresse])
        d = c.lastrowid
        c.execute("INSERT INTO facture (id_document) VALUES (%s)", [d])
        c.execute("INSERT INTO section (id_document, num_section, titre_section) VALUES (%s,1,'Test')", [d])
        c.execute("INSERT INTO ligne (id_document, num_section, num_ligne, libelle_ligne, quantite, "
                  "pu_applique_ht, ref_article) VALUES (%s,1,1,'Test CT-06',1,4500,'PROT-001')", [d])
    return d


numeros, erreurs = [], []
depart = threading.Barrier(2)


def session(nom, ids):
    try:
        depart.wait()
        for d in ids:
            n = emettre_document(d, 1)
            numeros.append(n)
            print(f"session {nom} (connexion {connection.connection.thread_id()}) : {n}")
    except Exception as e:
        erreurs.append(e)
    finally:
        connection.close()


ids = [creer_brouillon() for _ in range(20)]
threads = [threading.Thread(target=session, args=("A", ids[:10])),
           threading.Thread(target=session, args=("B", ids[10:]))]
for t in threads:
    t.start()
for t in threads:
    t.join()

suite = sorted(int(n.rsplit("-", 1)[1]) for n in numeros)
ok = (not erreurs and len(suite) == 20 and len(set(suite)) == 20
      and suite[-1] - suite[0] + 1 == 20)
print("Erreurs :", erreurs)
print(f"{len(suite)} numéros, {len(set(suite))} distincts")
if suite:
    print(f"de {suite[0]} à {suite[-1]}")
print("CT-06 :", "OK" if ok else "ÉCHEC")
