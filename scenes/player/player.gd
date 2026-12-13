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
