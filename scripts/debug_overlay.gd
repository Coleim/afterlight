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
