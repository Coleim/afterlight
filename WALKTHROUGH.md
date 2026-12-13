# AFTERLIGHT — Walkthrough : refaire le bac à sable isométrique

Ce guide reconstruit dans l'éditeur Godot 4.7 la scène `scenes/sandbox.tscn` : un sol, des murs et un joueur. Le tri devant/derrière est fait par le Y-Sort natif de Godot, sans script de tri.

Les valeurs et le code viennent du projet qui fonctionne. Je n'ai pas refait les clics d'interface un par un : si un menu a un nom légèrement différent dans ton éditeur, cherche la propriété citée dans l'inspecteur.

## Sommaire
1. Comment le devant/derrière fonctionne
2. Réglages du projet
3. Importer le pack
4. TileSet du sol
5. TileSet des murs
6. Le joueur
7. Assembler la scène
8. Peindre
9. Tester
10. Recettes
11. Dépannage
12. Limites

---

## 1. Comment le devant/derrière fonctionne

Le Y-Sort de Godot dessine les éléments d'un même parent du plus haut à l'écran au plus bas. Celui dont le Y est le plus grand est dessiné en dernier, donc devant.

- **Un mur d'une seule pièce** n'a qu'une origine, donc un seul Y. Un long mur diagonal est mal trié près d'une de ses extrémités.
- **Un mur peint avec des tuiles** a une origine par tuile. Godot trie chaque tuile avec le joueur, donc chaque morceau du mur est correct.

Les trois ingrédients :
1. `y_sort_enabled` sur le parent (`Main`) et sur le calque des murs.
2. L'origine du joueur est à ses pieds.
3. L'origine de chaque tuile de mur est au milieu de sa base, au sol.

---

## 2. Réglages du projet

Projet → Paramètres du projet (active « Réglages avancés ») :

| Chemin | Valeur |
|---|---|
| Display → Window → Size → Viewport Width / Height | `640` / `360` |
| Display → Window → Size → Window Width / Height Override | `1280` / `720` |
| Display → Window → Stretch → Mode | `viewport` |
| Display → Window → Stretch → Scale Mode | `integer` |
| Rendering → Textures → Canvas Textures → Default Texture Filter | `Nearest` |
| Rendering → 2D → Snap → Snap 2D Transforms to Pixel | activé |
| Application → Run → Main Scene | `res://scenes/sandbox.tscn` (une fois la scène créée) |

Crée les dossiers `res://assets/walls_floors`, `res://scenes` et `res://tilesets`.

---

## 3. Importer le pack

Le pack est « Modular walls & floors » de Kipperfalcon (itch.io, gratuit).

1. Dézippe-le et copie les deux fichiers dans `res://assets/walls_floors/` :
   - `floor.png` : 96×96, soit 3 colonnes × 6 lignes de losanges de **32×16** ;
   - `Walls.png` : 704×520, des tuiles de **32×80**.
2. Dans `Walls.png`, seules les deux premières colonnes servent ici, sur les 6 lignes :
   - **colonne 0** : un mur le long de l'axe `(2,1)` (il descend vers la droite) ;
   - **colonne 1** : un mur le long de l'axe `(2,-1)` (il monte vers la droite) ;
   - chaque **ligne** est un style (ligne 0 = brique grise).

La licence interdit de redistribuer les fichiers. Ne les mets pas dans un dépôt public.

---

## 4. TileSet du sol

1. Crée une scène temporaire avec un `TileMapLayer`, ou ajoute-en un à `Main` plus tard.
2. Dans l'inspecteur, `Tile Set` → Nouveau `TileSet`, puis clique dessus pour l'éditer.
3. Règle :
   - `Tile Shape` = `Isometric`
   - `Tile Layout` = `Diamond Down`
   - `Tile Size` = `32 × 16`
4. Ouvre le panneau **TileSet** en bas de l'éditeur. Ajoute une source **Atlas** (le « + »), avec la texture `floor.png`.
5. Règle la `Texture Region Size` de cette source à `32 × 16`. Accepte la création automatique des tuiles si Godot la propose, sinon clique sur les losanges de l'aperçu.
6. Enregistre le TileSet : dans l'inspecteur, clique sur la ressource → **Enregistrer sous** → `res://tilesets/floor_tileset.tres`.

Pourquoi ces valeurs :
- `Tile Size 32×16` est la taille du losange, pas celle de l'image.
- `Diamond Down` donne x +1 → `(+16, +8)` et y +1 → `(−16, +8)`.
- Les tuiles du sol sont centrées, donc tu n'as aucun décalage à régler.

---

## 5. TileSet des murs

1. Nouveau `TileSet` (un autre que celui du sol), avec les mêmes réglages : `Isometric`, `Diamond Down`, `Tile Size 32 × 16`.
2. **Couche physique.** Dans l'inspecteur du TileSet, section `Physics Layers` → **Add Element**. Garde `Collision Layer = 1` et `Collision Mask = 1`.
3. **Source atlas.** Panneau TileSet → ajoute une source **Atlas** avec `Walls.png`, et règle `Texture Region Size` à `32 × 80`.
4. **Tuiles.** Crée les tuiles des colonnes 0 et 1 (12 tuiles). Évite les autres colonnes : ce sont des angles de 64 px.
5. **Réglages par tuile.** Passe en mode **Select** dans le panneau TileSet, sélectionne les tuiles (tu peux en sélectionner plusieurs d'un coup) et règle :
   - `Rendering → Texture Origin` = `(0, 35)`.
   - `Rendering → Y Sort Origin` = `0` (valeur par défaut).
6. **Collision.** Dans la section `Physics → Physics Layer 0`, ajoute un polygone de collision. Les coordonnées sont relatives au centre de la cellule :

| Colonne | Axe du mur | Points du polygone |
|---|---|---|
| 0 | `(2,1)` | `(-18,-4) (14,12) (18,4) (-14,-12)` |
| 1 | `(2,-1)` | `(-14,12) (18,-4) (14,-12) (-18,4)` |

   Tu peux aussi les dessiner à la souris en mode **Paint → Physics Layer 0**. Utilise la grille magnétique et dessine un parallélogramme mince le long du pied du mur.
7. Enregistre sous `res://tilesets/walls_tileset.tres`.

Pourquoi `Texture Origin = (0, 35)` :
- Une tuile fait 32×80, donc son centre est en `(16, 40)`.
- Le milieu de la base du mur, là où il touche le sol, est en `(16, 75)`.
- On décale donc l'image de 35 px vers le haut, pour que ce point tombe sur le centre de la cellule. C'est ce point que le Y-Sort utilise.

Pourquoi un polygone fin : la collision est l'emprise au sol, pas la hauteur visuelle du mur. C'est le contraire de l'image.

---

## 6. Le joueur

Crée `res://scenes/player.tscn` :

```
Player (CharacterBody2D)
├── Body (Polygon2D)
├── CollisionShape2D
└── Camera2D
```

Réglages :
- **Player** : `Motion Mode` = `Floating` (vue de dessus, sans gravité).
- **Body** : `color` = `#FFE64D`, `polygon` = `(-5,0) (-6,-10) (-4,-22) (0,-26) (4,-22) (6,-10) (5,0)`. L'origine du nœud est aux pieds, donc le polygone monte au-dessus de `(0,0)`.
- **CollisionShape2D** : un `CircleShape2D` de rayon `5`, centré sur l'origine, soit aux pieds.
- **Camera2D** : valeurs par défaut.

Script `res://scenes/player.gd`, attaché à `Player` :

```gdscript
extends CharacterBody2D
## Joueur provisoire. L'origine du noeud est aux PIEDS : c'est ce point
## que le Y-Sort utilise pour decider qui est devant / derriere.

@export var speed := 90.0


func _physics_process(_delta: float) -> void:
	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	velocity = direction * speed
	move_and_slide()
```

Pour jouer aussi avec ZQSD, ajoute ces touches aux actions `ui_*` dans Projet → Paramètres → Map des entrées.

---

## 7. Assembler la scène

Crée `res://scenes/sandbox.tscn` :

```
Main (Node2D)            Y Sort Enabled = activé
├── Floor (TileMapLayer) Z Index = -10, Tile Set = floor_tileset.tres
├── Walls (TileMapLayer) Y Sort Enabled = activé, Tile Set = walls_tileset.tres
└── Player               (instance de player.tscn)
```

Les trois réglages importants :
- `Main` → `Ordering → Y Sort Enabled` : activé.
- `Walls` → `Ordering → Y Sort Enabled` : activé.
- `Floor` → `Z Index` : `-10`, pour qu'il reste toujours sous tout le reste.

Puis règle `Project → Application → Run → Main Scene` sur cette scène.

---

## 8. Peindre

Sélectionne un calque, puis utilise le panneau **TileMap** en bas.

- **Sol.** Sélectionne `Floor` et peins avec la tuile de ton choix. Dans le projet, c'est la tuile `(2,2)`, un gris à rayures, sur une zone de 12×12 cellules, de `(0,0)` à `(11,11)`.
- **Murs.** Sélectionne `Walls` et peins avec les tuiles de mur.
  - Une tuile de mur fait 32 px de large, soit **deux cellules** le long de son axe : peins **une cellule sur deux**.
  - Colonne 0 : un mur le long de l'axe `(2,1)`. Cellules du projet : `(2,3) (4,3) (6,3) (8,3)`.
  - Colonne 1 : un mur le long de l'axe `(2,-1)`. Cellules du projet : `(5,2) (5,4) (5,6)`.
- **Joueur.** Place `Player` où tu veux. Dans le projet : `(-48, 104)`.

Position d'une cellule `(cx, cy)` à l'écran : `((cx − cy) × 16, (cx + cy) × 8)`.

---

## 9. Tester

F5, puis marche autour des murs.

- [ ] Tu passes **derrière** un mur : le mur te cache.
- [ ] Tu passes **devant** un mur : tu es dessiné devant.
- [ ] Ça marche pour les murs des deux axes, y compris en longeant un mur long.
- [ ] Tu ne traverses aucun mur.
- [ ] Le mur ne te bloque pas par sa hauteur visuelle, seulement à son pied.

Pour voir les collisions : menu **Debug → Visible Collision Shapes**.

---

## 10. Recettes

- **Ajouter un mur.** Sélectionne `Walls` et peins : collision et tri sont automatiques.
- **Autre style de mur.** Choisis une autre ligne de `Walls.png` dans le panneau TileMap.
- **Autre sol.** Choisis une autre tuile de `floor.png`. Tu peux mélanger plusieurs tuiles.
- **Un objet isolé (caisse, pilier).** Ajoute un `Node2D` ou `StaticBody2D` avec un sprite sous `Main`, avec son origine à son pied. Il est trié automatiquement avec le joueur et les murs.
- **Un autre personnage.** Place-le sous `Main`, avec son origine à ses pieds.
- **Ajuster le tri d'un type de tuile.** Si le joueur est mal trié près de cette tuile, modifie son `Y Sort Origin` dans le TileSet, de quelques pixels.

---

## 11. Dépannage

| Symptôme | Cause probable |
|---|---|
| Le joueur est toujours devant, ou toujours derrière les murs | `Y Sort Enabled` manquant sur `Main` ou sur `Walls` |
| Le sol recouvre le joueur | `Floor` n'a pas `Z Index = -10` |
| Les murs sont décalés par rapport au sol | `Texture Origin` n'est pas `(0, 35)`, ou `Tile Size` n'est pas `32×16` |
| Les murs se chevauchent bizarrement | Tuiles peintes sur toutes les cellules : peins une cellule sur deux |
| Le joueur traverse un mur | Pas de couche physique dans le TileSet, ou pas de polygone de collision sur la tuile |
| Le joueur est bloqué trop loin du mur | Polygone de collision trop grand : réduis-le |
| Le joueur « glisse » comme sur une plateforme | `Motion Mode` n'est pas `Floating` |
| Tout est flou | `Default Texture Filter` n'est pas sur `Nearest` |

---

## 12. Limites

- Le tri se fait au centre de chaque tuile (`Y Sort Origin = 0`). Comme une tuile couvre 2 cellules, il peut y avoir un petit défaut de quelques pixels près de ses extrémités.
- Les pièces d'angle du pack (64 px de large) ne sont pas utilisées ici. Les utiliser demande des tuiles plus grandes dans le TileSet.
- Cette version n'a ni lumières ni occluders. Ils pourront être ajoutés ensuite avec des `PointLight2D` et des `LightOccluder2D` dans le TileSet.
- La licence du pack interdit de redistribuer les images.
