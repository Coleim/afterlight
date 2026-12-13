extends SceneTree
## Test headless : godot --headless --path . -s scripts/test_prototype.gd

var failures := 0


func check(cond: bool, msg: String) -> void:
	print(("OK   " if cond else "FAIL ") + msg)
	if not cond:
		failures += 1


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var player: CharacterBody2D = main.get_node("Player")
	var walls := main.get_node("Room/Walls")

	var w: Wall = walls.get_node("IsolatedHorizontal")
	player.global_position = Vector2(0, 120)
	await process_frame
	check(w.z_index > player.z_index, "horizontal : joueur derriere -> mur devant")
	player.global_position = Vector2(0, 155)
	await process_frame
	check(w.z_index < player.z_index, "horizontal : joueur devant -> mur derriere")

	var d: Wall = walls.get_node("PartitionDiagonal")
	var d2: Wall = walls.get_node("PartitionDiagonal2")
	player.global_position = Vector2(20, 70)
	await process_frame
	check(d.z_index > player.z_index, "diagonale A : joueur derriere -> mur devant")
	player.global_position = Vector2(20, 110)
	await process_frame
	check(d.z_index < player.z_index, "diagonale A : joueur devant -> mur derriere")
	player.global_position = Vector2(130, 110)
	await process_frame
	check(d2.z_index > player.z_index, "diagonale B : joueur derriere -> mur devant")
	player.global_position = Vector2(130, 150)
	await process_frame
	check(d2.z_index < player.z_index, "diagonale B : joueur devant -> mur derriere")

	var occ: LightOccluder2D = d2.get_node("LightOccluder2D")
	var col: CollisionPolygon2D = d2.get_node("CollisionPolygon2D")
	check(occ.occluder != null and occ.occluder.polygon.size() == 4, "occluder present")
	check(col.polygon.size() == 4, "collision presente")

	player.global_position = Vector2(0, 155)
	await physics_frame
	Input.action_press("move_up")
	for i in 120:
		await physics_frame
	Input.action_release("move_up")
	check(player.global_position.y > 135.0, "horizontal : joueur bloque (y=%.1f)" % player.global_position.y)

	player.global_position = Vector2(20, 100)
	await physics_frame
	Input.action_press("move_up")
	var crossed := false
	for i in 40:
		await physics_frame
		var p := player.global_position
		if p.x > -16.0 and p.x < 56.0 and p.y < 0.5 * p.x + 80.0:
			crossed = true
	Input.action_release("move_up")
	check(not crossed, "diagonale A : pas de traversee (%s)" % player.global_position)

	player.global_position = Vector2(130, 150)
	await physics_frame
	Input.action_press("move_up")
	crossed = false
	for i in 40:
		await physics_frame
		var p := player.global_position
		if p.x > 94.0 and p.x < 166.0 and p.y < -0.5 * p.x + 195.0:
			crossed = true
	Input.action_release("move_up")
	check(not crossed, "diagonale B : pas de traversee (%s)" % player.global_position)

	# Murs de la piece
	player.global_position = Vector2(30, 155)
	await physics_frame
	Input.action_press("move_up")
	Input.action_press("move_right")
	for i in 400:
		await physics_frame
	Input.action_release("move_up")
	Input.action_release("move_right")
	print("position finale ", player.global_position)
	check(player.global_position.x < 245.0 and player.global_position.y > -12.0, "reste dans la piece")

	print("ECHECS : ", failures)
	quit(failures)
