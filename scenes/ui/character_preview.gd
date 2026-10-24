extends Node2D
## Isolated appearance preview: no world, actor physics, collision or combat state.
var state = preload("res://systems/character/game_state.gd").new()
var facing := Vector2.DOWN
var velocity := Vector2.ZERO
var walk_phase := 0.0
var is_player := true
var dead := false
var hurt_flash := 0.0
var attack_time := 0.0
var windup := 0.0
var empowered := false
var skill_runtime: Node = null
var animation=preload('res://systems/animation/animation_state.gd').new()
var rotating:=true
var clock:=0.0
func _ready() -> void:
	state.new_character("Önizleme")
func is_hidden() -> bool: return false
func configure(class_id: String, appearance: Dictionary) -> void:
	state.new_character("Önizleme", class_id)
	state.appearance = appearance.duplicate()
	queue_redraw()
func _draw() -> void:
	preload("res://systems/animation/character_visual.gd").draw_body(self)
func _process(delta: float) -> void:
	clock+=delta
	if rotating: facing=Vector2.RIGHT.rotated(floor(clock/1.2)*PI/4)
	animation.tick(delta,facing,false,false)
	queue_redraw()
