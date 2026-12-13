# AFTERLIGHT — Walkthrough : refaire le prototype isométrique pas à pas

Ce guide te fait reconstruire toute la scène dans l'éditeur Godot 4.7, puis t'explique comment la modifier seul.
Chaque étape donne les nœuds à créer, les propriétés à régler et le code à coller.

## Sommaire
0. Comprendre les 4 idées clés
1. Créer le projet et les réglages
2. Importer le tileset
3. Le sol (`floor.gd`)
4. Le mur (`wall.tscn` + `wall.gd`)
5. Le joueur
6. La lumière
7. Tri de profondeur et debug
8. Assembler la pièce (`room.tscn`)
9. La scène principale (`main.tscn`)
10. Tester
11. Devenir autonome : recettes
12. Dépannage
13. Limites connues

---

## 0. Les 4 idées clés

1. **Projection 2:1.** Le tileset a des losanges de 32×16 pixels. Les axes de la grille à l'écran sont donc `(2,1)` et `(2,-1)`. Un mur « diagonal » suit l'un de ces deux axes (pente 1/2), pas 45°.
2. **Mur = segment au sol + hauteur.** On définit un segment de base A→B, une épaisseur et une hauteur. Le script génère trois choses séparées :
   - le visuel (haut, `Polygon2D`) ;
   - la collision (emprise au sol seulement) ;
   - l'occluder de lumière (emprise au sol seulement).
3. **Profondeur par mur.** Un Y-Sort classique ne suffit pas pour un mur long : un seul point d'origine ne convient pas à toute sa longueur. Pour chaque mur, on compare le Y du joueur au Y du point le plus proche sur le segment de base. Selon le résultat, le mur passe devant ou derrière le joueur grâce au `z_index`. La collision n'est jamais touchée.
4. **Le point de référence du joueur est ses pieds.** L'origine du nœud `Player` est donc aux pieds.

---

## 1. Créer le projet et les réglages

1. Godot → **Nouveau projet**, nom `afterlight`, renderer **Compatibility**.
2. Crée les dossiers dans le dock FileSystem :
   ```
   res://scenes/environment
   res://scenes/player
   res://scenes/lighting
   res://scripts
   res://assets
   ```
3. **Projet → Paramètres du projet** (active « Réglages avancés » en haut à droite) :

| Chemin | Valeur |
|---|---|
| Display → Window → Size → Viewport Width | `640` |
| Display → Window → Size → Viewport Height | `360` |
| Display → Window → Size → Window Width Override | `1280` |
| Display → Window → Size → Window Height Override | `720` |
| Display → Window → Stretch → Mode | `viewport` |
| Display → Window → Stretch → Scale Mode | `integer` |
| Rendering → Textures → Canvas Textures → Default Texture Filter | `Nearest` |
| Rendering → 2D → Snap → Snap 2D Transforms to Pixel | activé |
| Rendering → Environment → Defaults → Default Clear Color | `#050508` |
| Application → Run → Main Scene | `res://scenes/main.tscn` (à régler à l'étape 9) |

Le mode `viewport` rend le jeu en 640×360 puis l'agrandit : c'est le vrai rendu pixel art.

---

## 2. Importer le tileset

1. Dézippe `isometric tileset.zip`.
2. Copie `spritesheet.png` dans `res://assets/iso_tileset/spritesheet.png`.
3. Le spritesheet fait 352×352 : 11×11 tuiles de 32×32.
   - Le losange du dessus occupe environ les lignes 8 à 24 de chaque tuile.
   - Le dessous est l'épaisseur du bloc.
   - Le centre du losange tombe au centre de la tuile, donc il n'y a pas de décalage à régler.
4. On utilise les 4 premières tuiles de la ligne 0 (les blocs de terre).

---

## 3. Le sol

On utilise un `TileMapLayer`. Son TileSet est construit par script, ce qui évite de configurer l'éditeur de TileSet à la main (voir le point 11.6 pour le faire à la main).

1. Crée un script `res://scenes/environment/floor.gd` :

```gdscript
@tool
extends TileMapLayer
## Sol isometrique : TileMapLayer en projection isometrique 2:1 (cellule 32x16).
## Les tuiles viennent de res://assets/iso_tileset/spritesheet.png (11x11 tuiles de 32x32).

const SHEET := preload("res://assets/iso_tileset/spritesheet.png")
## Tuiles de la ligne 0 du spritesheet utilisees pour le sol.
const FLOOR_TILES := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)]

@export var width := 15:
	set(v):
		width = v
		_refresh()
@export var depth := 12:
	set(v):
		depth = v
		_refresh()
@export var variation_seed := 1:
	set(v):
		variation_seed = v
		_refresh()


func _ready() -> void:
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	tile_set = _make_tileset()
	clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = variation_seed
	for x in width:
		for y in depth:
			set_cell(Vector2i(x, y), 0, FLOOR_TILES[rng.randi() % FLOOR_TILES.size()])


func _make_tileset() -> TileSet:
	var src := TileSetAtlasSource.new()
	src.texture = SHEET
	src.texture_region_size = Vector2i(32, 32)
	var ts := TileSet.new()
	ts.tile_shape = TileSet.TILE_SHAPE_ISOMETRIC
	ts.tile_layout = TileSet.TILE_LAYOUT_DIAMOND_DOWN
	ts.tile_size = Vector2i(32, 16)
	ts.add_source(src, 0)
	for t in FLOOR_TILES:
		src.create_tile(t)
	return ts
```

Points importants :
- `tile_size = (32, 16)` correspond au losange du dessus, pas à l'image de 32×32.
- `TILE_LAYOUT_DIAMOND_DOWN` donne : x +1 → (+16, +8) et y +1 → (−16, +8). La cellule (0,0) est centrée sur l'origine.
- `@tool` fait que le sol s'affiche dans l'éditeur.

Ce script sera attaché au nœud `Floor` à l'étape 8.

Ces coordonnées servent ensuite à placer les murs. Pour 15×12 cellules, les 4 sommets de la pièce (bords des cases) sont :

| Sommet | Coordonnées |
|---|---|
| Haut T | `(0, -8)` |
| Droite R | `(240, 112)` |
| Bas B | `(48, 208)` |
| Gauche L | `(-192, 88)` |

Formule d'une cellule `(cx, cy)` : `centre = ((cx − cy) × 16, (cx + cy) × 8)`.

---

## 4. Le mur

### 4.1 La scène

Crée `res://scenes/environment/wall.tscn` avec cette structure :

```
Wall (StaticBody2D)         <- script wall.gd, groupe "walls"
├── Visual (Polygon2D)
├── CollisionPolygon2D
└── LightOccluder2D
```

Le groupe se règle dans Node → Groups → Add : `walls`. Il est indispensable, car le tri de profondeur et le debug s'en servent.

### 4.2 Le script

Crée `res://scenes/environment/wall.gd` et attache-le au nœud `Wall` :

```gdscript
@tool
class_name Wall
extends StaticBody2D
## Mur defini par un segment de base A->B au sol, une epaisseur et une hauteur.
## Trois representations INDEPENDANTES sont generees a partir de ces valeurs :
##  - Visual (Polygon2D)         : prisme haut, purement graphique
##  - CollisionPolygon2D         : emprise au sol uniquement
##  - LightOccluder2D            : emprise au sol uniquement
## Decocher auto_* pour editer a la main le noeud correspondant.

@export var point_a := Vector2.ZERO:
	set(v):
		point_a = v
		_refresh()
@export var point_b := Vector2(64, 0):
	set(v):
		point_b = v
		_refresh()
@export var thickness := 8.0:
	set(v):
		thickness = maxf(v, 1.0)
		_refresh()
@export var height := 64.0:
	set(v):
		height = v
		_refresh()
@export var color := Color(0.7, 0.7, 0.72):
	set(v):
		color = v
		_refresh()
@export_group("Generation automatique")
@export var auto_visual := true
@export var auto_collision := true
@export var auto_occluder := true
@export_tool_button("Reconstruire") var rebuild_button = rebuild


func _ready() -> void:
	rebuild()


func _refresh() -> void:
	if is_node_ready():
		rebuild()


## Rectangle d'emprise au sol (coordonnees locales).
func get_footprint() -> PackedVector2Array:
	var dir := point_b - point_a
	if dir.length() < 0.001:
		dir = Vector2.RIGHT
	var n := dir.orthogonal().normalized() * thickness * 0.5
	return PackedVector2Array([point_a + n, point_b + n, point_b - n, point_a - n])


## Profondeur : retourne true si le mur doit etre dessine DEVANT le point
## (global) donne, c'est-a-dire si le point est derriere le mur.
## On compare le Y du point a celui du point le plus proche du segment de base :
## valable sur toute la longueur d'un mur droit, quelle que soit son orientation.
func is_in_front_of(point: Vector2) -> bool:
	var a := to_global(point_a)
	var b := to_global(point_b)
	var closest := Geometry2D.get_closest_point_to_segment(point, a, b)
	return point.y < closest.y


func rebuild() -> void:
	var footprint := get_footprint()
	if auto_visual:
		_build_visual(footprint)
	if auto_collision:
		var col := get_node_or_null("CollisionPolygon2D") as CollisionPolygon2D
		if col:
			col.polygon = footprint
	if auto_occluder:
		var occ := get_node_or_null("LightOccluder2D") as LightOccluder2D
		if occ:
			var poly := OccluderPolygon2D.new()
			poly.polygon = footprint
			occ.occluder = poly


func _build_visual(footprint: PackedVector2Array) -> void:
	var visual := get_node_or_null("Visual") as Polygon2D
	if visual == null:
		return
	for child in visual.get_children():
		if child.name.begins_with("Gen"):
			visual.remove_child(child)
			child.queue_free()
	var up := Vector2(0, -height)
	# Silhouette = enveloppe convexe de l'emprise et de l'emprise surelevee.
	var pts := PackedVector2Array()
	for p in footprint:
		pts.append(p)
		pts.append(p + up)
	var hull := Geometry2D.convex_hull(pts)
	if hull.size() > 1 and hull[0] == hull[hull.size() - 1]:
		hull.remove_at(hull.size() - 1)
	visual.polygon = hull
	visual.color = color * 0.6
	visual.color.a = 1.0
	# Faces verticales visibles (normale tournee vers le bas de l'ecran).
	var centroid := (footprint[0] + footprint[2]) * 0.5
	for i in footprint.size():
		var e0 := footprint[i]
		var e1 := footprint[(i + 1) % footprint.size()]
		var normal := (e1 - e0).orthogonal().normalized()
		if normal.dot((e0 + e1) * 0.5 - centroid) < 0.0:
			normal = -normal
		if normal.y <= 0.001:
			continue
		var face := Polygon2D.new()
		face.name = "GenFace%d" % i
		face.polygon = PackedVector2Array([e0, e1, e1 + up, e0 + up])
		var shade := lerpf(0.55, 0.9, (normal.x + 1.0) * 0.5)
		face.color = Color(color.r * shade, color.g * shade, color.b * shade, 1.0)
		visual.add_child(face)
	# Dessus du mur.
	var top := Polygon2D.new()
	top.name = "GenTop"
	var top_pts := PackedVector2Array()
	for p in footprint:
		top_pts.append(p + up)
	top.polygon = top_pts
	top.color = Color(minf(color.r * 1.15, 1.0), minf(color.g * 1.15, 1.0), minf(color.b * 1.15, 1.0), 1.0)
	visual.add_child(top)
```

### 4.3 Comment ça marche

- **Emprise.** On prend le segment A→B et on l'épaissit de `thickness / 2` de chaque côté, ce qui donne un rectangle (`get_footprint`). La collision et l'occluder utilisent ce rectangle tel quel.
- **Visuel.** Le visuel est le même rectangle, déplacé de `height` pixels vers le haut. On dessine :
  - la silhouette (enveloppe convexe) ;
  - les faces verticales visibles, c'est-à-dire celles dont la normale regarde vers le bas de l'écran ;
  - le dessus, un peu plus clair.
- **Enfants générés.** Les nœuds `Gen*` sont recréés à chaque reconstruction. Ils n'ont pas de `owner`, donc ils ne sont pas sauvegardés dans le `.tscn`. C'est voulu.
- **Dans l'éditeur.** Grâce à `@tool` et aux setters, changer `point_a`, `point_b`, `height`, etc. dans l'inspecteur met à jour le mur immédiatement.
- **Bouton.** « Reconstruire » force la régénération.

### 4.4 Indépendance visuel / collision / occluder

Pour éditer un des trois à la main, décoche la case `auto_*` correspondante dans l'inspecteur. Le script cesse alors de l'écraser. Tu peux ensuite dessiner ton propre polygone avec les outils de l'éditeur 2D.

---

## 5. Le joueur

### 5.1 La scène

Crée `res://scenes/player/player.tscn` :

```
Player (CharacterBody2D)     <- script player.gd, groupe "player"
├── Body (Polygon2D)
├── CollisionShape2D
└── Camera2D
```

Réglages :
- **Body** :
  - `color` = `#FFE64D` (jaune) ;
  - `polygon` = `(-5,0) (-6,-10) (-4,-22) (0,-26) (4,-22) (6,-10) (5,0)`.
  - Le polygone s'élève au-dessus de l'origine : les pieds sont en (0,0).
- **CollisionShape2D** : un `CircleShape2D` de rayon `5`, centré sur l'origine, donc aux pieds.
- **Camera2D** : valeurs par défaut. Elle suit le joueur, car la pièce fait environ 430 px alors que l'écran n'en montre que 640×360.
- **Groupe** : `player`.

### 5.2 Le script

`res://scenes/player/player.gd` :

```gdscript
extends CharacterBody2D
## Personnage provisoire. L'origine du noeud est situee aux PIEDS :
## c'est le point de reference pour le tri de profondeur.

@export var speed := 90.0

const KEYS := {
	"move_left": [KEY_LEFT, KEY_Q, KEY_A],
	"move_right": [KEY_RIGHT, KEY_D],
	"move_up": [KEY_UP, KEY_Z, KEY_W],
	"move_down": [KEY_DOWN, KEY_S],
}


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	for action in KEYS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			for key in KEYS[action]:
				var ev := InputEventKey.new()
				ev.keycode = key
				InputMap.action_add_event(action, ev)


func _physics_process(_delta: float) -> void:
	# Deplacement relatif a l'ecran, libre (sans snapping sur la grille).
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * speed
	move_and_slide()
```

À retenir :
- `MOTION_MODE_FLOATING` est obligatoire pour une vue de dessus. Sinon, Godot applique une logique de plateforme (sol, gravité).
- Les actions sont créées en code pour éviter de les déclarer dans les Paramètres du projet. Tu peux aussi les créer dans **Projet → Paramètres → Map des entrées**, puis supprimer le bloc `_ready`.
- `Input.get_vector` renvoie un vecteur normalisé, donc la diagonale n'est pas plus rapide.
- `speed` est exportée : change-la dans l'inspecteur.

---

## 6. La lumière

Crée `res://scenes/lighting/light_source.tscn` : un seul nœud `PointLight2D` nommé `LightSource`, avec `shadow_enabled` activé et ce script `light_source.gd` :

```gdscript
@tool
extends PointLight2D
## Lumiere ponctuelle avec ombres. La texture radiale est generee en code.

@export var radius := 160.0:
	set(v):
		radius = v
		_refresh()


func _ready() -> void:
	shadow_enabled = true
	shadow_filter = Light2D.SHADOW_FILTER_PCF5
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color.WHITE, Color.BLACK])
	grad.offsets = PackedFloat32Array([0.0, 1.0])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256
	texture = tex
	texture_scale = radius / 128.0
```

Le principe :
- Une `PointLight2D` a besoin d'une texture : on en génère une, un dégradé radial blanc au centre et noir au bord, sans asset externe.
- La texture fait 256 px, donc son rayon est de 128 px. `texture_scale = radius / 128` donne le rayon voulu en pixels.
- Les ombres viennent des `LightOccluder2D` des murs.
- Chaque instance règle sa `color`, son `energy` et son `radius` dans l'inspecteur.

---

## 7. Tri de profondeur et debug

### 7.1 `res://scripts/depth_sorter.gd`

```gdscript
extends Node
## Tri de profondeur mur <-> joueur.
## Pour chaque mur, on regle son z_index relativement au joueur :
##  - joueur derriere le mur -> mur au-dessus (z + 1)
##  - joueur devant le mur   -> mur en dessous (z - 1)
## Seul le rendu est modifie, jamais la collision.

func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	for wall in get_tree().get_nodes_in_group("walls"):
		var z := player.z_index + (1 if wall.is_in_front_of(player.global_position) else -1)
		if wall.z_index != z:
			wall.z_index = z
```

Chaque image :
- le joueur reste à `z_index = 0` ;
- un mur dont le joueur est derrière passe à `z = +1`, donc il est dessiné devant lui ;
- un mur dont le joueur est devant passe à `z = -1`, donc il est dessiné derrière lui ;
- le sol est à `z = -100`, donc toujours en dessous.

### 7.2 `res://scripts/debug_overlay.gd`

```gdscript
extends Node2D
## Affichage debug (F1) : collisions (vert), occluders (magenta),
## segments de base des murs (jaune), pieds et collision du joueur.

func _ready() -> void:
	z_index = 200


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F1:
		visible = not visible


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	for wall in get_tree().get_nodes_in_group("walls"):
		var xf: Transform2D = wall.get_global_transform()
		var col := wall.get_node_or_null("CollisionPolygon2D") as CollisionPolygon2D
		if col:
			_outline(xf, col.polygon, Color(0, 1, 0), 2.0)
		var occ := wall.get_node_or_null("LightOccluder2D") as LightOccluder2D
		if occ and occ.occluder:
			_outline(xf, occ.occluder.polygon, Color(1, 0, 1), 1.0)
		draw_line(to_local(xf * wall.point_a), to_local(xf * wall.point_b), Color(1, 1, 0), 1.0)
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player:
		var p := to_local(player.global_position)
		draw_arc(p, 5.0, 0.0, TAU, 16, Color(0, 1, 0), 1.0)
		draw_circle(p, 1.5, Color(1, 0, 0))


func _outline(xf: Transform2D, poly: PackedVector2Array, color: Color, width: float) -> void:
	if poly.size() < 2:
		return
	var pts := PackedVector2Array()
	for p in poly:
		pts.append(to_local(xf * p))
	pts.append(pts[0])
	draw_polyline(pts, color, width)
```

Utilité : on dessine à la main les formes physiques, parce que le debug natif de Godot (« Visible Collision Shapes ») ne montre pas les occluders ni les segments de base.

### 7.3 `res://scripts/iso.gd` (optionnel)

```gdscript
class_name Iso
## Constantes de la grille isometrique 2:1 (losange 32x16, tuiles de 32x32 avec epaisseur).
## Les axes de la grille a l'ecran sont (2, 1) et (2, -1) (environ 26,57 degres).

const CELL := Vector2(32, 16)
const AXIS_X := Vector2(2, 1)
const AXIS_Y := Vector2(-2, 1)


## Centre ecran d'une cellule (cx, cy), cellule (0,0) centree sur l'origine.
static func cell_to_screen(cell: Vector2i) -> Vector2:
	return Vector2((cell.x - cell.y) * CELL.x * 0.5, (cell.x + cell.y) * CELL.y * 0.5)
```

Ce fichier ne sert que d'aide-mémoire pour tes calculs de coordonnées.

---

## 8. Assembler la pièce

Crée `res://scenes/environment/room.tscn` avec un `Node2D` racine nommé `Room`.

### 8.1 Arborescence

```
Room (Node2D)
├── CanvasModulate
├── Floor (TileMapLayer)          <- floor.gd
├── Walls (Node2D)
│   ├── WallBackRight             (instance de wall.tscn)
│   ├── WallBackLeft              (instance de wall.tscn)
│   │   └── Screen (Polygon2D)
│   ├── WallFrontLeft
│   ├── WallFrontRight
│   ├── PartitionDiagonal
│   ├── PartitionDiagonal2
│   ├── IsolatedHorizontal
│   ├── IsolatedVertical
│   └── Crate
├── Lights (Node2D)
│   ├── EmergencyRed              (instance de light_source.tscn)
│   └── ScreenCyan                (instance de light_source.tscn)
├── DepthSorter (Node)            <- depth_sorter.gd
└── DebugOverlay (Node2D)         <- debug_overlay.gd
```

Pour instancier une scène : clic droit sur `Walls` → **Instancier une scène enfant**, puis choisis `wall.tscn`.

### 8.2 Ambiance et sol

- **CanvasModulate** : `color` = `(0.22, 0.24, 0.30)`. C'est la lumière ambiante sombre. Plus tu l'assombris, plus l'ambiance est noire.
- **Floor** : `z_index` = `-100`. Attache `floor.gd` (largeur 15, profondeur 12).

### 8.3 Les murs : valeurs à saisir

Pour chaque instance de `wall.tscn`, règle ces propriétés dans l'inspecteur. Toutes les coordonnées sont en pixels écran, avec `position = (0,0)` pour chaque mur.

| Nom | point_a | point_b | thickness | height | color |
|---|---|---|---|---|---|
| WallBackRight | `(-4, -10)` | `(244, 114)` | 8 | 96 | `#B3B3B8` (défaut) |
| WallBackLeft | `(4, -10)` | `(-196, 90)` | 8 | 96 | défaut |
| WallFrontLeft | `(-196, 86)` | `(52, 210)` | 8 | 32 | défaut |
| WallFrontRight | `(244, 110)` | `(44, 210)` | 8 | 32 | défaut |
| PartitionDiagonal | `(-20, 70)` | `(60, 110)` | 8 | 72 | `#C7C7CC` |
| PartitionDiagonal2 | `(90, 150)` | `(170, 110)` | 8 | 72 | `#C7C7CC` |
| IsolatedHorizontal | `(-30, 135)` | `(30, 135)` | 8 | 64 | défaut |
| IsolatedVertical | `(-90, 95)` | `(-90, 135)` | 8 | 64 | défaut |
| Crate | `(102, 60)` | `(118, 60)` | 16 | 16 | `#8C6640` |

Explications :
- Les 4 murs de la pièce suivent les 4 bords du losange du sol. Leurs extrémités dépassent de ~4 px pour fermer les coins.
- `PartitionDiagonal` suit l'axe `(2,1)`. `PartitionDiagonal2` suit l'axe `(2,-1)`.
- `IsolatedHorizontal` est horizontal à l'écran. `IsolatedVertical` est vertical à l'écran.
- La caisse est simplement un mur très court (16 px) et épais (16 px), donc un carré de 16×16.
- Les deux murs avant sont bas (32 px) pour ne pas cacher toute la pièce à la caméra.

### 8.4 L'écran cyan

Un écran lumineux est collé sur la face intérieure de `WallBackLeft`.

1. Clic droit sur `WallBackLeft` → **Ajouter un nœud enfant** → `Polygon2D` nommé `Screen`.
   - Si l'éditeur demande de rendre les enfants éditables, accepte : c'est nécessaire pour ajouter un nœud sous une instance.
2. `color` = `(0.3, 0.9, 1.0)`.
3. `polygon` = `(-74, -22) (-114, -2) (-114, 22) (-74, 2)`.
4. `material` : nouveau `CanvasItemMaterial`, avec `Light Mode` = `Unshaded`. L'écran brille alors même dans le noir.

Il faut que le `Screen` soit **après** `Visual` dans l'arbre, ce qui est le cas pour un enfant ajouté sur le nœud mur, sinon le mur le recouvrirait.

### 8.5 Les lumières

Instancie `light_source.tscn` deux fois sous `Lights` :

| Nom | position | color | energy | radius |
|---|---|---|---|---|
| EmergencyRed | `(125, 95)` | `(1, 0.1, 0.1)` | 1.4 | 170 |
| ScreenCyan | `(-83, 66)` | `(0.2, 0.9, 1.0)` | 1.2 | 140 |

`ScreenCyan` est placée juste devant l'écran, à environ 25 px, pas dedans. Une lumière trop près d'un occluder voit ses ombres se déformer.

### 8.6 Scripts utilitaires

- `DepthSorter` : nœud `Node` avec `depth_sorter.gd`.
- `DebugOverlay` : nœud `Node2D` avec `debug_overlay.gd`.

---

## 9. La scène principale

Crée `res://scenes/main.tscn` :

```
Main (Node2D)
├── Room                (instance de room.tscn)
├── Player              (instance de player.tscn)  position (30, 155)
└── HUD (CanvasLayer)
    └── Label
```

- **Player** : `position = (30, 155)`. C'est vers le centre de la pièce, à distance des murs.
- **Label** : texte d'aide, taille de police `8` (Theme Overrides → Font Sizes).

Puis **Projet → Paramètres → Application → Run → Main Scene** = `res://scenes/main.tscn`.

---

## 10. Tester

1. **F5** pour lancer.
2. Contrôles : ZQSD ou flèches. **F1** affiche ou masque le debug.
3. Check-list :
   - [ ] Le joueur ne traverse aucun mur.
   - [ ] Au-dessus d'un mur (à l'écran), le mur le cache en partie. En dessous, le joueur est devant.
   - [ ] Pareil autour des deux cloisons diagonales.
   - [ ] Les murs et la caisse projettent des ombres.
   - [ ] Zones rouge et cyan visibles, avec des zones sombres entre.
   - [ ] F1 : les contours verts (collision) et magenta (occluders) sont sous les murs, pas à leur hauteur visuelle.

---

## 11. Devenir autonome : recettes

### 11.1 Ajouter un mur
1. Clic droit sur `Walls` → instancier `wall.tscn`.
2. Règle `point_a`, `point_b`, `thickness`, `height`, `color` dans l'inspecteur.
3. C'est tout : collision, occluder et tri de profondeur sont automatiques (groupe `walls`).

### 11.2 Orienter un mur
Pour un segment `A→B` :

| Direction | Écart B − A |
|---|---|
| Horizontal | `(L, 0)` |
| Vertical | `(0, L)` |
| Axe iso `(2,1)` | `(2k, k)` |
| Axe iso `(2,-1)` | `(2k, -k)` |

Exemple : avec `k = 40`, une cloison sur l'axe `(2,1)` va de `(0, 0)` à `(80, 40)`.

### 11.3 Déplacer ou faire pivoter un mur
- Déplacer : change `position` du nœud `Wall`, tout suit. La profondeur utilise des coordonnées globales.
- Pivoter : change plutôt `point_a` et `point_b`, pour garder des axes isométriques propres. Je n'ai pas testé la rotation du nœud lui-même.

### 11.4 Mur au visuel plus petit ou plus grand que sa collision
Décoche `auto_visual`, `auto_collision` ou `auto_occluder`, puis édite le polygone du nœud concerné à la main.

### 11.5 Ajouter une lumière
Instancie `light_source.tscn` et règle `position`, `color`, `energy`, `radius`. Pour des ombres plus nettes, passe `shadow_filter` à `None` dans le script.

### 11.6 Changer de tuiles de sol
Dans `floor.gd`, modifie `FLOOR_TILES`. Chaque `Vector2i(col, ligne)` désigne une tuile du spritesheet (colonnes et lignes de 0 à 10).

Pour construire le TileSet à la main dans l'éditeur :
1. Sélectionne `Floor` → propriété `Tile Set` → nouveau `TileSet`.
2. `Tile Shape` = `Isometric`, `Tile Layout` = `Diamond Down`, `Tile Size` = `32×16`.
3. Onglet TileSet en bas → ajoute le spritesheet comme source Atlas, avec une taille de région de `32×32`.
4. Peins ensuite avec l'onglet TileMap, et supprime le script `floor.gd`.

### 11.7 Changer la taille de la pièce
Change `width` et `depth` sur `Floor`, puis recalcule les 4 sommets : `centre(cx, cy) = ((cx − cy) × 16, (cx + cy) × 8)`.
- T = haut de la cellule (0,0) : `(0, -8)`.
- R = sommet droit de la cellule `(width−1, 0)`.
- L = sommet gauche de la cellule `(0, depth−1)`.
- B = bas de la cellule `(width−1, depth−1)`.

Puis replace les 4 murs de bord le long de T→R, T→L, L→B, R→B.

### 11.8 Changer l'ambiance
- Plus sombre : baisse la couleur de `CanvasModulate`.
- Lumière plus forte : monte `energy`.
- Couleur d'une lumière : `color`.

### 11.9 Changer le comportement de profondeur
Tout est dans `Wall.is_in_front_of(point)` : c'est une seule règle, facile à modifier.

---

## 12. Dépannage

| Symptôme | Cause probable |
|---|---|
| Le mur n'apparaît pas | `height` = 0, ou `point_a == point_b` |
| Le joueur passe à travers un mur | `auto_collision` décoché sans polygone manuel, ou le joueur n'est pas en `MOTION_MODE_FLOATING` |
| Le joueur est toujours devant ou toujours derrière | `DepthSorter` absent de la scène, ou le mur n'est pas dans le groupe `walls`, ou le joueur n'est pas dans le groupe `player` |
| Pas d'ombres | `shadow_enabled` désactivé, ou l'occluder est vide |
| Tout est noir | `CanvasModulate` trop sombre et aucune lumière à proximité |
| Le sol est flou | Le filtre par défaut n'est pas sur `Nearest` |
| Le sol est décalé ou mal placé | `tile_size` n'est pas `32×16`, ou le layout n'est pas `Diamond Down` |
| Les touches ne marchent pas | Les actions `move_*` n'existent pas : vérifie le script du joueur |
| Un nœud `Gen*` apparaît en double | Rebuild interrompu : utilise le bouton « Reconstruire » |

Validation en ligne de commande (pour attraper les erreurs de parsing) :
```
Godot --headless --path . --import
Godot --headless --path . -s scripts/test_prototype.gd
```
Le script de test place le joueur de chaque côté des murs, vérifie les `z_index`, et le pousse contre les murs pour vérifier les collisions.

---

## 13. Limites connues

- **Tri par paire (mur, joueur).** Si deux murs se chevauchent à l'écran, leur ordre mutuel dépend de l'ordre dans l'arbre. Il faudra alors découper le visuel d'un des deux (jamais la collision).
- Murs droits uniquement, hauteur constante, caméra fixe.
- Un seul joueur trié : d'autres entités mobiles (PNJ, objets poussables) demanderaient de réutiliser `is_in_front_of` avec leur propre point de pied.
- Les ombres partent de l'emprise au sol, pas de la hauteur du mur.
- Le tileset fourni est naturel (terre, herbe, eau) : il n'a pas l'aspect industriel d'un bunker. Il sert de support pour le prototype.
- La rotation d'un nœud `Wall` n'a pas été testée.
