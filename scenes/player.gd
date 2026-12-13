extends CharacterBody2D
## Joueur provisoire. L'origine du noeud est aux PIEDS : c'est ce point
## que le Y-Sort utilise pour decider qui est devant / derriere.

@export var speed := 90.0


func _physics_process(_delta: float) -> void:
	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	velocity = direction * speed
	move_and_slide()
