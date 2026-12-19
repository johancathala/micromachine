# CLAUDE.md — Micro Racer

Jeu de course vue de dessus, Godot 4.7, GDScript. Code, commentaires et
textes du jeu en français (avec les accents).

Skill de référence pour les patrons Godot : `.claude/skills/godot-gdscript-patterns`.

## Organisation

| Dossier | Contenu |
|---|---|
| `level/map/` | **Cartes** : décor et physique d'un lieu (tuiles, obstacles, eau). Aucune logique de course. Aujourd'hui : Brissac. |
| `level/track/` | **Circuits** : intègrent une carte (nœud nommé d'après le lieu, ex. « Brissac ») et portent leur logique : `Sections`, `SpawnPoints`, `PitStop` (zones d'arrêt), `PitLane` (vitesse limitée), `RaceStartLightsMap`, `RacingLine` (facultatif). Catalogue : `TrackCatalog.gd`. |
| `level/script/` | Course : `RaceController`, `TrackProgress` (parcours A*), stand (`PitStopManager`, `PitStop`, `PitLane`), élimination, fantômes. |
| `level/script/ai/` | IA : `AIDriver` (pilote, garde-fou anti-collision, erreurs selon le niveau), `AIDriverRoster` (24 pilotes nommés : 8 par niveau, un par style), `AIStyle` (styles de pilotage), `RacingLine` (trajectoire), `AIPitStrategy` (pneus), `AILearning` + `ai_learning.json` (virages appris et allure calibrée par circuit/voiture ; `GENERATION` à incrémenter quand le comportement de l'IA change). |
| `perso/car/` | Voiture (`Car.gd`) et définitions (`definition/*.tres`) : groupe de performance (D à S) et déblocage en carrière (`unlocked_by_default`, `SaveManager.unlock_car`). |
| `ui/` | Menus. Parcours de course : Mode (`RaceModeSelect`) → Joueurs (`CarSelection`) → IA (`AISetup`, classique et élimination) → Circuit (`RaceSetup`) → Course. Le programme peut répéter un circuit; en classique, chaque épreuve conserve son propre nombre de tours. Un programme vide bloque le départ. Plusieurs épreuves forment un championnat avec classement cumulé. |
| `ui/script/career/` | Carrière : `CareerCatalog` porte l'ordre et les paramètres des épreuves; `CareerHome`, `CareerCreate` et `CareerEvents` gèrent plusieurs carrières sauvegardées et leur carrousel. Les courses réutilisent `RaceConfig`, `CarSelection`, `RaceSetup` et les récapitulatifs existants. |
| `tools/track/` | Générateurs lancés sans fenêtre (variantes de Brissac, élargissement des portes, séparation carte / circuit, aperçus). |

## Règles

- **Une carte = un lieu, un circuit = un tracé.** Plusieurs circuits
  partagent une carte ; ne jamais intégrer un circuit dans un autre (les
  sections et le stand seraient en double). Nouveau circuit : nouvelle
  scène dans `level/track/` qui instancie la carte, plus sa logique.
- Portes (`Sections`) : elles se franchissent dans le sens de la course,
  donné par le `RespawnPoint` de chaque section. Une porte posée dans
  une trouée de mur impose de passer par cette trouée.
- Passages hors piste : le parcours de l'IA peut traverser l'herbe ou le
  gravier quand le tracé l'impose (coût élevé), jamais l'eau. Le
  balisage posé à la racine d'un circuit (couche `Pneu_sac`...) est
  épaissi pour former des barrières continues ; la voie `PitLane` est
  évitée par le tracé de course.
- Le code trouve les nœuds de logique à la racine du circuit
  (`get_node("Sections")`, `"PitStop"`, `"PitLane"`, `"SpawnPoints"`) et la
  carte par `find_child("Map")`.
- Typage statique partout ; une variable statique se règle par une
  fonction statique.
- Réutiliser l'existant (`TrackProgress`, `RaceConfig`, `MenuFocusManager`,
  `NavigationManager`) plutôt que dupliquer.
- La progression et les déblocages de chaque carrière sont séparés dans
  `profile.cfg`; les récompenses gagnées sont aussi débloquées globalement
  pour les autres modes, sans être partagées entre carrières. Au départ,
  seule la Saxo Bic et Brissac Classique sont disponibles. Le championnat
  élimination de carrière utilise le seuil de 20 points déjà proposé par
  le jeu; modifier ses épreuves et l'ordre du championnat dans
  `CareerCatalog.gd`.

## Lancer et tester

```bash
godot --headless --path . --import          # après l'ajout d'un class_name (registre des classes)
godot --headless --fixed-fps 60 --path . -s <script.gd> -- <args>   # essais sans fenêtre
```

- Un script d'essai charge les classes du projet par `load()` (pas par
  `class_name`, inconnu à la compilation du script).
- Sans fenêtre, les sons d'explosion ne finissent jamais : appeler
  `car._on_audio_finished()` pour que la réapparition ait lieu.
- Un essai d'IA règle `AILearning.save_path = ""` : il ne doit jamais
  écrire dans les données du joueur.
- L'import peut réécrire des `.tscn` (uid ajoutés) : ne committer que ce
  qui a été modifié volontairement.

## Faire apprendre un circuit aux IA (à améliorer avec la prise en compte RacingLine contenu dans les circuits)

Pour relancer un entraînement complet en une seule commande (pour le circuit Track03 dans cet exemple):
	```bash
godot --headless --fixed-fps 60 --path . -s tools/ai/train_ai.gd -- \
  --track=res://level/track/Track03.tscn \
  --cars=dacia,f1,ferrari,laguna,police,clio \
  --laps=16 --difficulty=2
```

Pour calibrer l'allure Expert d'une voiture à partir d'un chrono cible,
préciser une seule voiture et un seul style (par exemple `metronome`) :
	```bash
godot --headless --fixed-fps 60 --path . -s tools/ai/train_ai.gd -- \
  --track=res://level/track/Track03.tscn \
  --cars=saxo_bic --styles=metronome \
  --laps=3 --difficulty=2 --target-lap-time=33.212
```

## Données du joueur

`user://` = `~/.local/share/godot/app_userdata/Micro Racer/` :
`best_times.json` (chronos), `ghosts/` (fantômes), `profile.cfg`
(profil, commandes, réglages, déblocages globaux et carrières), `ai_learning.json`
(virages appris en jeu).
Ne jamais les supprimer ni les modifier sans demande explicite.

## Git

- `develop` : branche d'intégration. Une sous-branche par sujet, partie
  de `develop` (`feature/*`, `fix/*`, `refacto/*`), fusionnée au fur et
  à mesure puis supprimée.
- Ne jamais pousser sans demande.
- Ne jamais committer les fichiers d'export locaux : `export_presets.cfg`,
  `Micro Racer.pck`, `Micro Racer.sh`, `Micro Racer.x86_64`.
