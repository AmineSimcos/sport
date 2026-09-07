# IronCore — Gestion de salle de sport & arts martiaux

Application **Flutter desktop** (Windows / macOS / Linux) pour piloter une salle
de musculation ou un club d'arts martiaux : adherents, abonnements, pointage
d'entree par reconnaissance faciale ou carte QR, boutique de complements et
statistiques detaillees.

Tout est local : une base SQLite dans le dossier de donnees de l'utilisateur,
aucune connexion sortante.

---

## Lancer l'application

```bat
flutter pub get
flutter run -d windows
```

Identifiants a la premiere ouverture : **admin / admin** (a changer dans
`Reglages > Comptes`).

Au premier demarrage, la base est creee, le catalogue par defaut est installe
(8 formules, 27 articles) et **une annee d'activite fictive** est generee pour
que les ecrans de statistiques soient exploitables tout de suite. Effacez-la
avant la mise en exploitation : `Reglages > Donnees > Effacer toutes les donnees`.

---

## Ce que fait le logiciel

### Pointage d'entree (onglet *Pointage*, ou **Mode borne** plein ecran)

Trois methodes, interchangeables selon l'equipement du poste :

| Methode | Materiel | Fonctionnement |
|---|---|---|
| **Face ID** | webcam | Balayage automatique toutes les 1,5 s ; le membre est reconnu et entre sans rien faire. |
| **Carte QR** | douchette USB (ou saisie clavier) | La carte adherent porte un QR `IRONCORE:IC-000123`. La douchette se comporte comme un clavier : **aucune webcam necessaire**. |
| **Recherche** | rien | L'accueil cherche le membre par nom, telephone ou code. |

Quel que soit le mode, l'ecran affiche en grand le verdict, le nom, la formule
et **ce qu'il reste** : jours restants pour un abonnement a duree, seances
restantes pour un carnet. Un refus explique pourquoi (expire, carnet epuise,
gele, aucune formule) et propose de renouveler ou de forcer l'entree.

Les carnets et les tickets a la journee sont decrementes automatiquement au
pointage. Un delai anti-doublon (reglable) evite de compter deux fois un membre
qui repasse devant la camera.

### Adherents

Fiche complete (contact, discipline, contact d'urgence, notes), photo,
historique des visites et des formules, solde restant du. Chaque fiche porte un
**QR imprimable au format carte bancaire** (PDF, avec photo).

L'enrolement Face ID se fait depuis la fiche : une capture webcam sert a la fois
de photo de profil et de gabarit biometrique.

### Abonnements

- **Formules a duree** : mensuel, trimestriel, annuel, par discipline...
- **Carnets de seances** : 10, 20 seances, sans limite de date.
- **Seance unique** : acces a la journee.

Vente avec prix modifiable (remise), encaissement partiel et suivi du solde.
Onglets *A relancer* (echeances proches et deja expirees), *Impayes*,
*Historique* et *Formules*. Gel / reactivation d'un abonnement avec report de la
date de fin.

### Caisse et boutique

Vente au comptoir : eau, boissons energetiques, whey (pot ou **dose**),
creatine, BCAA, gainer, barres proteinees, oeufs, snacks, textile et
accessoires. Panier, remise, rendu de monnaie, association a un adherent,
**ticket imprimable** au format rouleau 80 mm.

Stock suivi article par article avec seuil d'alerte, mouvements journalises
(reassort, casse, vente, annulation), valorisation du stock et marge.

### Finances

Toutes les recettes — abonnements, boutique, encaissements libres — passent par
un journal unique. Depenses par categorie, resultat net, marge, impayes en
cours, sur la periode de votre choix.

### Statistiques

Frequentation quotidienne, affluence par heure et par jour de semaine, recettes
et depenses, origine du chiffre d'affaires, meilleures ventes, formules les plus
vendues, adherents les plus assidus, repartition par discipline, age et sexe.
Export CSV.

Les couleurs des graphiques utilisent une palette validee pour le contraste et
la lisibilite en vision daltonienne, dans les deux themes.

---

## Reconnaissance faciale : comment ca marche

L'application **ne calcule pas elle-meme** les empreintes de visage. Elle les
demande a un petit service local, fourni dans [`tools/face_engine/`](tools/face_engine/)
(Python + OpenCV + InsightFace), qui ecoute sur `127.0.0.1:8777`. Ce meme
service sert aussi de webcam de secours (voir plus bas).

- **Service lance** → reconnaissance fiable, adaptee a une exploitation reelle.
- **Service absent** → IronCore bascule automatiquement sur un moteur integre
  en pur Dart (signature de gradients). Il permet de demontrer et tester tout le
  flux d'enrolement et de pointage, **mais sa precision ne convient pas a une
  salle en production**. L'ecran de pointage et les reglages indiquent
  clairement lequel des deux est actif.

Voir [`tools/face_engine/README.md`](tools/face_engine/README.md) pour
l'installation (une commande) et le lancement.

Le seuil de similarite est reglable dans `Reglages > Face ID` : plus il est
eleve, moins il y a de faux positifs, mais plus il faut se placer correctement
devant la camera.

### Choix de la webcam

Un poste expose souvent plusieurs cameras : la webcam reelle, une camera
**infrarouge** reservee a Windows Hello, et des webcams **virtuelles**
(telephone utilise comme camera, OBS...) qui echouent tant que leur logiciel
n'est pas lance. IronCore les essaie dans cet ordre — reelles, service local,
virtuelles, infrarouge — et retient celle qui repond.

Le choix est modifiable sur l'ecran de pointage et dans
`Reglages > Face ID > Webcam du poste` ; il est retenu pour les demarrages
suivants.

La webcam n'est ouverte **qu'une fois** pour toute l'application : la borne de
pointage et la fenetre d'enrolement se la partagent, car Windows refuse deux
ouvertures simultanees du meme peripherique.

### Quand Windows refuse la webcam a l'application

Sur certains portables, le greffon Flutter `camera_windows` ne parvient a
ouvrir **aucune** camera : il repond « l'objet specifie n'existe pas », quelle
que soit la resolution. Le materiel n'est pas en cause — OpenCV ouvre les
memes cameras sans difficulte.

Dans ce cas, lancez le service local : IronCore detecte l'echec du greffon,
bascule sur le service pour l'apercu et les captures, et le retient pour les
prochains demarrages. Les sources concernees apparaissent dans le menu avec
la mention « · service local ».

Sans webcam du tout, le pointage reste entierement utilisable par **carte QR**
(douchette USB) et par **recherche manuelle**, et l'enrolement accepte une
photo importee depuis le disque.

---

## Fenetre

Au demarrage, la fenetre est dimensionnee pour **tenir dans la zone utilisable
de l'ecran** (barre des taches exclue), puis centree. Sur un ecran de portable,
une taille fixe depasserait la hauteur disponible et la barre de titre — donc
les boutons reduire / agrandir / fermer — sortirait du cadre.

Par securite, ces trois commandes sont aussi presentes **dans la barre de
l'application**, en haut a droite, ainsi qu'en mode borne.

---

## Architecture — GetX MVC

```
lib/
├─ main.dart                     initialisation base > reglages > Face ID > session
└─ app/
   ├─ bindings/                  depots partages (InitialBinding)
   ├─ core/
   │  ├─ theme/                  palette, ThemeData clair et sombre
   │  ├─ utils/                  formats, validateurs, extensions, series
   │  ├─ values/                 constantes et enumerations metier
   │  └─ widgets/                cartes, tuiles, graphiques, dialogues partages
   ├─ data/
   │  ├─ models/                 Member, Plan, Subscription, Sale, Payment...
   │  ├─ providers/              DatabaseProvider (SQLite / sqflite_ffi)
   │  ├─ repositories/           tout le SQL, une classe par domaine
   │  └─ services/               reglages, session, Face ID, webcam partagee,
   │                             impression, jeu de demonstration
   ├─ modules/                   un dossier par ecran
   │  └─ <module>/
   │     ├─ bindings/            injection des controleurs
   │     ├─ controllers/         etat reactif + regles d'orchestration
   │     ├─ views/               composition de l'ecran
   │     └─ widgets/             morceaux propres au module
   └─ routes/                    app_routes.dart, app_pages.dart
```

Les vues ne parlent jamais a la base : elles passent par le controleur, qui
passe par un repository. Les modules sont : `dashboard`, `checkin`, `members`,
`subscriptions`, `pos`, `products`, `finance`, `analytics`, `settings`, `auth`,
`home` (la coquille avec la navigation laterale).

Les onglets vivent dans un `IndexedStack` et ne sont construits qu'a leur
premiere ouverture, pour ne pas interroger la base inutilement au demarrage.

### Modele de donnees

`members`, `plans`, `subscriptions`, `attendances`, `products`, `stock_moves`,
`sales`, `sale_items`, `payments`, `expenses`, `staff`, `settings`.

Les abonnements figent le nom, le type et le prix de la formule au moment de la
vente : modifier un tarif plus tard ne reecrit pas l'historique.

---

## Roles et acces

| Role | Adherents, pointage, caisse | Finances, statistiques, reglages |
|---|---|---|
| Administrateur | oui | oui |
| Gerant | oui | oui |
| Accueil | oui | non |
| Coach | oui | non |

Les onglets sensibles disparaissent simplement de la navigation pour les
comptes qui n'y ont pas droit.

---

## Donnees et sauvegarde

Tout vit dans `%APPDATA%\com.ironcore\ironcore_gym\IronCore\` :
`ironcore.db`, le dossier `photos/` et le dossier `backups/`.

`Reglages > Donnees` permet d'ouvrir ce dossier, de copier la base vers un
emplacement de votre choix, de regenerer le jeu de demonstration ou de tout
effacer.

---

## Tests

```bat
flutter test
```

Deux niveaux :

- **Tests unitaires** : regles de duree et de solde des abonnements, recherche
  sans accents, relecture des enumerations metier.
- **Test de rendu** : ouvre les 9 onglets, l'ecran de connexion et le mode
  borne en 1600x1000 puis en 1120x720, et echoue a la moindre exception ou au
  moindre debordement de mise en page.
- **Test de la webcam de secours** : ouvre une camera par le service local et
  verifie qu'elle rend bien une image. Ignore automatiquement si le service
  n'est pas lance.
