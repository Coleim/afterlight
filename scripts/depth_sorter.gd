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
