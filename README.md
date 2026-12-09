# Factures & Devis – Groupe [N° du groupe]

Projet de Bases de Données (ENSPY, 2026-2027). Application de génération de devis et factures PDF. Données strictement fictives.

## Équipe
| Membre | Rôle |
|---|---|
| Idriss | Chef de projet |
| Zidane | Back-end |
| Hervé | Front / PDF |
| Anaïs | Conception BD / DBA |
| Imrahna | Qualité et documentation |
| Alima | Qualité et documentation |

## Pile logicielle
Python 3 / Flask, PyMySQL, Jinja2, WeasyPrint, **MySQL 8.4 LTS** (même version pour tous), Argon2, num2words. Voir `docs/decisions.md`.

## Installation
```bash
git clone <url-du-depot> && cd factures-devis
python -m venv .venv && source .venv/bin/activate   # Windows : .venv\Scripts\activate
pip install -r requirements.txt
cp .env.example .env                                 # puis éditer les mots de passe
docker compose up -d                                 # ou installer MySQL 8.4 sur le poste (pas MariaDB)
bash scripts/reset_db.sh                             # recrée la base et rejoue sql/01 à 04 (client mysql requis)
flask --app app/app run                              # ouvrir http://127.0.0.1:5000
```
La page doit afficher « Connexion à la base : OK ».

## Tests
`bash scripts/recette.sh` : affiche OK pour chaque test `tests/sql/rejet_*.sql` dont l'opération interdite est refusée par le SGBD.

## Règles Git
- `main` est toujours exécutable : on n'y pousse jamais directement (sauf l'initialisation du dépôt).
- Une branche par tâche (`feat/editeur-devis`, `sql/trigger-immuabilite`, `fix/arrondi-tva`).
- Toute fusion passe par une pull request relue par un autre membre, recette au vert.
- Commits à l'impératif, préfixés `feat:`, `fix:`, `sql:`, `docs:`, `test:`.
- Chacun commite son propre travail depuis son propre compte.
- Tags : `R3`, `R4`, `v1.0`.
- Secrets : le `.env` n'est jamais poussé (voir `.gitignore`).

## Notes MySQL
- Version obligatoire : MySQL 8.4 LTS. XAMPP et WAMP fournissent souvent MariaDB ou une autre version : utiliser MySQL Community 8.4 ou Docker.
- Le client `mysql` doit être dans le PATH (`mysql --version`). Avec Docker : `docker compose exec db mysql -uroot -p`.
- Déclencheurs et procédures : commencer le fichier par `DELIMITER //` et finir par `DELIMITER ;` (compatible avec le client `mysql`, pas avec un script Python).
