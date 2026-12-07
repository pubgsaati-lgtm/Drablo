extends CharacterBody3D
## One grounded distance clock drives both camera sway and foot contacts.
signal step_contact(side: int, feet: Vector3)
const Fear = preload("fear_runtime.gd")
var fear_runtime: Node
const META := "studio_locomotion"
var settings: Dictionary
var camera_rest := Vector3.ZERO
var phase := 0.65 # First contact after 35% of a stride; subsequent contacts use full strides.
var step_index := 0
var gait_pitch := 0.0
var look_pitch := 0.0
@onready var camera: Camera3D = $Camera3D
@onready var flashlight: SpotLight3D = $Camera3D/Flashlight
static func defaults() -> Dictionary:
    return {"walk_speed":1.1,"run_speed":1.1,"acceleration":7.0,"braking":12.0,"walk_interval":0.56,"run_interval":0.34,"bob_enabled":true,"bob_height":0.012,"bob_side":0.006,"bob_roll":0.18,"bob_pitch":0.12,"fallback_steps":true,"step_volume":-18.0,"fear_enabled":true,"fear_decay":0.035,"rest_bpm":65.0,"panic_bpm":145.0,"heartbeat_volume":-24.0,"breath_volume":-22.0,"breath_file":"","breath_fast_file":"","beats_per_breath":4.0}
static func sanitize(value: Dictionary) -> Dictionary:
    var cfg:=defaults();cfg.merge(value,true)
    cfg.walk_speed=clampf(float(cfg.walk_speed),0.6,1.4)
    cfg.run_speed=cfg.walk_speed # Legacy sprint settings cannot re-enable running.
    cfg.acceleration=clampf(float(cfg.acceleration),3,20)
    cfg.braking=clampf(float(cfg.braking),6,30)
    cfg.walk_interval=clampf(float(cfg.walk_interval),0.3,0.9)
    cfg.run_interval=clampf(float(cfg.run_interval),0.2,0.6)
    cfg.bob_height=clampf(float(cfg.bob_height),0,0.065)
    cfg.bob_side=clampf(float(cfg.bob_side),0,0.055)
    cfg.bob_roll=clampf(float(cfg.bob_roll),0,2.5)
    cfg.bob_pitch=clampf(float(cfg.bob_pitch),0,1.8)
    cfg.step_volume=clampf(float(cfg.step_volume),-40,0)
    cfg.fear_decay=clampf(float(cfg.fear_decay),0.005,0.2)
    cfg.rest_bpm=clampf(float(cfg.rest_bpm),45,100)
    cfg.panic_bpm=clampf(float(cfg.panic_bpm),float(cfg.rest_bpm),190)
    cfg.heartbeat_volume=clampf(float(cfg.heartbeat_volume),-60,0)
    cfg.breath_volume=clampf(float(cfg.breath_volume),-50,0)
    cfg.beats_per_breath=clampf(float(cfg.beats_per_breath),2,6)
    return cfg
func _ready() -> void:
    var settings_node: Node=get_parent()
    while settings_node!=null and not settings_node.has_meta(META):settings_node=settings_node.get_parent()
    settings=sanitize(settings_node.get_meta(META,{}) if settings_node!=null else {})
    fear_runtime=Fear.new()
    fear_runtime.configure(settings)
    add_child(fear_runtime)
    camera_rest=camera.position
    look_pitch=camera.rotation.x
    Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
        rotate_y(-event.relative.x*0.0023)
        look_pitch=clampf(look_pitch-event.relative.y*0.0023,-1.48,1.48)
        camera.rotation.x=look_pitch+gait_pitch
    elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
        Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    elif event is InputEventKey and event.pressed and not event.echo:
        if event.keycode==KEY_ESCAPE:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
        elif event.physical_keycode==KEY_F:flashlight.visible=not flashlight.visible
func _physics_process(delta: float) -> void:
    var input:=Vector2.ZERO
    if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
        input=Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))).limit_length()
    move_player(input,false,Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and Input.is_physical_key_pressed(KEY_SPACE),delta)

func move_player(input: Vector2, _sprint: bool, jump: bool, delta: float) -> void:
    input=input.limit_length()
    if not is_on_floor():velocity.y-=19.6*delta
    elif jump:velocity.y=4.4
    var desired:=global_basis*Vector3(input.x,0,input.y)*float(settings.walk_speed)
    var horizontal:=Vector3(velocity.x,0,velocity.z).move_toward(desired,float(settings.braking if input.is_zero_approx() else settings.acceleration)*delta)
    velocity.x=horizontal.x;velocity.z=horizontal.z
    move_and_slide()
    # Intent velocity remains nonzero against walls; real velocity measures actual travel.
    advance_gait(get_real_velocity(),is_on_floor(),delta)
func advance_gait(actual: Vector3, grounded: bool, delta: float) -> void:
    var speed:=Vector2(actual.x,actual.z).length()
    var moving:=grounded and speed>0.001 # Count small real movements, not input intent.
    var offset:=Vector3.ZERO
    var roll:=0.0
    var pitch:=0.0
    if moving:
        var stride:float=float(settings.walk_speed)*float(settings.walk_interval)
        phase+=speed*minf(delta,0.1)/maxf(0.2,stride)
        if phase>=1.0:
            phase=fmod(phase,1.0)
            step_contact.emit(-1 if step_index%2==0 else 1,global_position-Vector3.UP*0.9)
            step_index+=1
        if settings.bob_enabled:
            var weight:=clampf(speed/float(settings.walk_speed),0,1)
            var swing:=sin((float(step_index%2)+phase)*PI)
            offset=Vector3(swing*float(settings.bob_side),-cos(phase*TAU)*float(settings.bob_height),0)*weight
            pitch=deg_to_rad(float(settings.bob_pitch))*sin(phase*TAU)*weight
            roll=deg_to_rad(float(settings.bob_roll))*swing*weight
    # Preserve travelled distance through stops; tapping movement cannot erase a step.
    # Camera still settles to its rest pose when stationary or airborne.
    var blend:=1.0-exp(-14.0*delta)
    camera.position=camera.position.lerp(camera_rest+offset,blend)
    gait_pitch=lerpf(gait_pitch,pitch,blend)
    camera.rotation.z=lerpf(camera.rotation.z,roll,blend)
    camera.rotation.x=look_pitch+gait_pitch

func add_fear(amount: float) -> void:
    if is_instance_valid(fear_runtime): fear_runtime.add_fear(amount)
