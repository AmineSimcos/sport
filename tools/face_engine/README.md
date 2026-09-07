# Service de vision (webcam + reconnaissance faciale)

Ce petit service local rend deux services a IronCore :

1. **La webcam.** Le greffon Flutter `camera_windows` n'arrive pas a ouvrir
   certaines webcams de portable — il repond « l'objet specifie n'existe pas »
   quelle que soit la resolution demandee. OpenCV, lui, les ouvre sans peine.
   Quand ce service tourne, IronCore lui delegue l'apercu et les captures.
2. **Les empreintes de visage**, calculees par InsightFace. Sans lui,
   l'application se rabat sur un moteur integre de demonstration, suffisant
   pour tester le flux mais **pas assez precis pour une salle en exploitation**.

Les deux modules sont independants : le service demarre meme si l'un des deux
n'est pas installe, et l'application s'adapte.

## Installation (une fois)

```bat
cd toolsace_engine
python -m venv .venv
.venv\Scriptsctivate
pip install -r requirements.txt
```

Pour n'installer que la webcam (rapide, sans les 300 Mo de modele) :

```bat
pip install opencv-python pygrabber Pillow numpy
```

## Lancement quotidien

```bat
cd toolsace_engine
.venv\Scriptsctivate
python server.py
```

Laissez la fenetre ouverte. Options utiles :

| Option              | Effet                                            |
|---------------------|--------------------------------------------------|
| `--no-recognition`  | webcam seule, demarrage immediat                  |
| `--no-camera`       | reconnaissance seule                              |
| `--port 8899`       | change le port (a reporter dans les reglages)     |

Dans IronCore, `Reglages > Face ID` doit afficher « Moteur de reconnaissance :
Connecte » (bouton **Tester la connexion**), et la liste des webcams doit
contenir des entrees « ... · service local ».

Le premier demarrage de la reconnaissance telecharge le modele InsightFace
(~300 Mo) dans `~/.insightface`. Ensuite tout fonctionne hors ligne.

## Ce que le service expose

| Route                       | Methode | Reponse                                            |
|-----------------------------|---------|----------------------------------------------------|
| `/health`                   | GET     | `{"ok":true,"camera":true,"recognition":true}`      |
| `/cameras`                  | GET     | webcams detectees, avec leur nom                    |
| `/camera/frame?index=0`     | GET     | une image JPEG                                      |
| `/camera/close`             | POST    | libere la webcam                                    |
| `/embed`                    | POST    | `{"ok":true,"embedding":[...512 flottants]}`        |

Il ecoute sur `127.0.0.1` uniquement : aucune image ne quitte le poste, et
rien n'est ecrit sur le disque. Seul le vecteur numerique est renvoye, puis
conserve par IronCore dans sa base locale.

## Notes de mise en oeuvre

- **La detection des webcams passe par un sous-processus.** DirectShow exige
  l'appartement COM du thread principal, qu'OpenCV a deja initialise
  autrement : un processus neuf evite ce conflit, pour environ une seconde.
- **Un thread lit la camera en continu** et garde une image JPEG prete. Lire
  depuis la requete HTTP faisait tomber l'apercu a une image par seconde ;
  ainsi il tient largement au-dela de 60.
- **La webcam se libere seule** apres huit secondes sans demande : la led ne
  reste pas allumee quand personne n'est devant la borne.

## Demarrage automatique (optionnel)

Placez un raccourci de `start_face_engine.bat` dans `shell:startup` pour que
le service se lance avec Windows.
