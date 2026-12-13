# AFTERLIGHT — bac à sable isométrique

Scène : `scenes/sandbox.tscn` (F5 pour lancer, flèches pour bouger).

```
Main (Node2D)            y_sort_enabled = true
├── Floor (TileMapLayer) z_index = -10, tileset: tilesets/floor_tileset.tres
├── Walls (TileMapLayer) y_sort_enabled = true, tileset: tilesets/walls_tileset.tres
└── Player (CharacterBody2D)
```

## Devant / derrière
- `Main` et `Walls` ont `y_sort_enabled`. Godot trie alors chaque **tuile de mur** et le **joueur** par leur Y.
- Le joueur a son origine aux pieds. Chaque tuile de mur a son pied sur le centre de sa cellule (`texture_origin`).
- Un mur long = plusieurs tuiles, donc chaque morceau est trié séparément : aucun script.
- Le sol est à `z_index = -10` pour toujours rester dessous.

## Murs
- Une tuile de mur fait 32 px de large = 2 cellules : peindre **une cellule sur deux** le long du mur.
- Colonne 0 du tileset : mur selon l'axe (2,1). Colonne 1 : axe (2,-1). Chaque ligne = un style.
- Collision : polygone dessiné dans le TileSet (couche physique 0), emprise au sol uniquement.

## Assets
`assets/walls_floors/` : pack « Modular walls & floors » de Kipperfalcon. Redistribution interdite, donc ignoré par git.
