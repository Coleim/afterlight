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
