# AFTERLIGHT — prototype isométrique 2D (Godot 4.7)

Lancer : ouvrir le dossier dans Godot 4.7 et appuyer sur F5 (scène `scenes/main.tscn`).
Contrôles : ZQSD / flèches. F1 : affiche collisions (vert), occluders (magenta), segments de base (jaune).
Test headless : `godot --headless --path . -s scripts/test_prototype.gd`

## Structure
- `scenes/main.tscn` : Room + Player + HUD
- `scenes/environment/` : `room.tscn`, `wall.tscn/.gd`, `floor.gd` (TileMapLayer iso généré en code)
- `scenes/player/` : joueur (origine = pieds)
- `scenes/lighting/` : `light_source` (PointLight2D + texture radiale générée)
- `scripts/` : `depth_sorter.gd`, `debug_overlay.gd`, `iso.gd`, test

## Choix techniques
- Grille : tileset `assets/iso_tileset` en projection 2:1 (cellule 32x16, axes (2,1) et (2,-1)). Les murs diagonaux suivent ces axes.
- Mur = segment de base A→B + épaisseur + hauteur. `wall.gd` (@tool) génère visuel, collision et occluder séparément (cases `auto_*` pour éditer à la main).
- Profondeur : pour chaque mur, comparaison du Y du joueur avec celui du point le plus proche du segment de base. Le mur prend `z_index` joueur ±1. Pas de découpage, la collision n'est jamais touchée.
- Un Y-Sort seul échoue sur les murs longs/diagonaux : un seul point d'origine ne convient pas.
- Caisse = mur court épais.

## Limites
- Tri par paire (mur, joueur) : deux murs visuellement qui se chevauchent sont départagés par l'ordre de l'arbre. Il faudrait alors découper le visuel.
- Murs droits, hauteur constante, caméra fixe.
- Un seul joueur trié ; d'autres entités mobiles demanderaient d'étendre `depth_sorter.gd`.
- Les ombres viennent de l'emprise au sol, pas de la hauteur du mur.
- Actions `move_*` créées en code (`player.gd`), pas `ui_*`.
- Le joueur est teinté par les lumières (rouge dans la zone rouge).
