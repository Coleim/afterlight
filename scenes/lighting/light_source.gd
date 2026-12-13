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
