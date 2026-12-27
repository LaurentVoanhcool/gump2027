# GUMP 2027

Application locale Windows orchestrée par voanh.bat.

## Étape 1 : fondations

Cette version initialise :
- l installateur voanh.bat ;
- le serveur FastAPI et Uvicorn ;
- la route de santé /health ;
- le manifest de mise à jour avec dates et empreintes SHA256 ;
- le script scripts/update.py.

## Lancer l installation

1. Télécharger uniquement voanh.bat.
2. Double-cliquer sur voanh.bat.
3. Accepter l installation de Python si winget est disponible.
4. Attendre l installation des dépendances et le démarrage du serveur.
5. Le navigateur s ouvre sur http://127.0.0.1:8000.

## Mises à jour

Le fichier manifest.json contient la version, updated_at et les empreintes SHA256 des fichiers. scripts/update.py télécharge uniquement les fichiers modifiés, vérifie leur empreinte et sauvegarde les anciens fichiers dans .gump-backup.

Les dossiers data, .venv, .git et .gump-backup ainsi que le fichier .env sont protégés.

## Structure

- voanh.bat : installateur Windows
- app/main.py : application FastAPI minimale
- app/static/index.html : page minimale
- scripts/update.py : mise à jour sécurisée
- manifest.json : version et empreintes
- docs/ : documentation à fournir pour les étapes suivantes
