extends CharacterBody3D
## DRABLO first-person movement, no input map required.
const WALK_SPEED: float = 3.8
const RUN_SPEED: float = 6.0
const MOUSE_SENSITIVITY: float = 0.0023
const GRAVITY: float = 19.6
const JUMP_SPEED: float = 4.4
@onready var camera: Camera3D = $Camera3D
@onready var flashlight: SpotLight3D = $Camera3D/Flashlight

func _ready() -> void:
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
        camera.rotation.x = clampf(camera.rotation.x - event.relative.y * MOUSE_SENSITIVITY, -1.48, 1.48)
    elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    elif event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_ESCAPE:
            Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        elif event.physical_keycode == KEY_F:
            flashlight.visible = not flashlight.visible

func _physics_process(delta: float) -> void:
    if not is_on_floor():
        velocity.y -= GRAVITY * delta
    elif Input.is_physical_key_pressed(KEY_SPACE):
        velocity.y = JUMP_SPEED
    var move_input := Vector2.ZERO
    if Input.is_physical_key_pressed(KEY_A):
        move_input.x -= 1.0
    if Input.is_physical_key_pressed(KEY_D):
        move_input.x += 1.0
    if Input.is_physical_key_pressed(KEY_W):
        move_input.y -= 1.0
    if Input.is_physical_key_pressed(KEY_S):
        move_input.y += 1.0
    move_input = move_input.normalized()
    var horizontal := global_transform.basis * Vector3(move_input.x, 0.0, move_input.y)
    var speed: float = RUN_SPEED if Input.is_physical_key_pressed(KEY_SHIFT) else WALK_SPEED
    velocity.x = horizontal.x * speed
    velocity.z = horizontal.z * speed
    move_and_slide()
